-- EmmaPet · 007 · Cliente final sem login, validado pelo CPF
--
-- O cliente final nunca tem conta. Para abrir, assinar e baixar o contrato ele
-- precisa de duas coisas: o link (token) E o CPF certo.
--   - Ao gerar o contrato a loja informa o CPF do cliente (vem do cadastro do
--     tutor ou é digitado na venda). Sem CPF válido, não gera.
--   - A página pública pede o CPF antes de mostrar qualquer dado.
--   - 5 CPFs errados bloqueiam o link por 30 minutos.
--   - Na assinatura o CPF digitado tem que ser o mesmo. O CPF no contrato é
--     sempre o validado (o cliente não consegue trocar).

alter table public.contratos
  add column cpf_esperado   text,
  add column tentativas_cpf int not null default 0,
  add column bloqueado_ate  timestamptz;

create or replace function privado.fmt_cpf(t text) returns text
language sql immutable set search_path = '' as $$
  select regexp_replace(privado.so_digitos(t), '^(\d{3})(\d{3})(\d{3})(\d{2})$', '\1.\2.\3-\4')
$$;

-- Confere token + CPF. Não levanta erro: devolve (id, erro), para o contador de
-- tentativas erradas ficar gravado.
create or replace function privado.conferir_cpf(p_token text, p_cpf text, p_status text[])
returns table (contrato_id uuid, erro text)
language plpgsql security definer set search_path = '' as $$
declare c record;
begin
  if p_token is null or p_token !~ '^[0-9a-f]{48}$' then
    return query select null::uuid, 'Link inválido ou expirado.'; return;
  end if;
  select id, cpf_esperado, tentativas_cpf, bloqueado_ate into c from public.contratos
   where token_hash = sha256(convert_to(p_token, 'UTF8'))
     and status = any(p_status) and link_expira_em > now()
   for update;
  if not found then return query select null::uuid, 'Link inválido ou expirado.'; return; end if;
  if c.bloqueado_ate is not null and c.bloqueado_ate > now() then
    return query select null::uuid, 'Muitas tentativas. Tente de novo em 30 minutos ou fale com a loja.'; return;
  end if;
  if c.cpf_esperado is null or privado.so_digitos(p_cpf) <> c.cpf_esperado then
    update public.contratos set
      tentativas_cpf = case when c.tentativas_cpf + 1 >= 5 then 0 else c.tentativas_cpf + 1 end,
      bloqueado_ate  = case when c.tentativas_cpf + 1 >= 5 then now() + interval '30 minutes' else bloqueado_ate end
    where id = c.id;
    return query select null::uuid, 'O CPF não confere com o deste contrato.'; return;
  end if;
  update public.contratos set tentativas_cpf = 0, bloqueado_ate = null where id = c.id;
  return query select c.id, null::text;
end $$;

-- ---------------------------------------------------------------- gerar (agora exige CPF)
drop function public.contrato_gerar(uuid, text, uuid, uuid, uuid, jsonb, int);

create or replace function public.contrato_gerar(
  p_loja uuid, p_servico text, p_tutor uuid, p_pet uuid, p_cpf_cliente text default null,
  p_orcamento uuid default null, p_venda jsonb default '{}'::jsonb, p_dias int default 7)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_modelo uuid; v_campos jsonb; f jsonb; o text; d jsonb := '{}'; v_id uuid; v_token text; v_cpf text;
begin
  if not privado.sou_membro(p_loja) then raise exception 'Sem acesso a esta loja.'; end if;

  v_cpf := privado.so_digitos(coalesce(nullif(p_cpf_cliente, ''),
            (select cpf from public.tutores where id = p_tutor and loja_id = p_loja)));
  if not privado.cpf_valido(v_cpf) then
    raise exception 'Informe o CPF do cliente para gerar o contrato. É com ele que o cliente abre e assina.';
  end if;

  select id, campos into v_modelo, v_campos from public.contrato_modelos
   where loja_id = p_loja and ativo and lower(servico) = lower(p_servico)
   order by criado_em desc limit 1;
  if v_modelo is null then
    raise exception 'Esta loja não tem modelo de contrato para o serviço "%".', p_servico;
  end if;

  if p_venda is not null and jsonb_typeof(p_venda) = 'object' then
    for f in select * from jsonb_array_elements(v_campos) loop
      o := f->>'origem';
      if o like 'venda.%' and p_venda ? substr(o,7) then
        d := d || jsonb_build_object(f->>'chave', p_venda->>substr(o,7));
      end if;
    end loop;
  end if;
  d := d || jsonb_build_object('tutor_cpf', privado.fmt_cpf(v_cpf));

  if p_orcamento is not null then
    select id into v_id from public.contratos
     where loja_id = p_loja and orcamento_id = p_orcamento and status in ('rascunho','enviado')
     order by criado_em desc limit 1;
  end if;
  if v_id is null then
    insert into public.contratos (loja_id, modelo_id, tutor_id, pet_id, dados, orcamento_id, servico)
    values (p_loja, v_modelo, p_tutor, p_pet, d, p_orcamento, p_servico)
    returning id into v_id;
  else
    update public.contratos set dados = dados || d where id = v_id;
  end if;
  update public.contratos set cpf_esperado = v_cpf, tentativas_cpf = 0, bloqueado_ate = null where id = v_id;

  v_token := public.contrato_gerar_link(v_id, p_dias);
  return jsonb_build_object('contrato_id', v_id, 'token', v_token);
end $$;
revoke all on function public.contrato_gerar(uuid, text, uuid, uuid, text, uuid, jsonb, int) from public, anon;
grant execute on function public.contrato_gerar(uuid, text, uuid, uuid, text, uuid, jsonb, int) to authenticated;

-- Link gerado fora de contrato_gerar (ex.: reenvio) também precisa de CPF definido.
create or replace function public.contrato_gerar_link(p_contrato uuid, p_dias int default 7)
returns text language plpgsql security definer set search_path = '' as $$
declare c record; v_token text;
begin
  select id, loja_id, status, cpf_esperado into c from public.contratos where id = p_contrato;
  if not found or not privado.sou_membro(c.loja_id) then raise exception 'Contrato não encontrado.'; end if;
  if c.status not in ('rascunho','enviado') then raise exception 'Contrato já %.', c.status; end if;
  if c.cpf_esperado is null then raise exception 'Contrato sem CPF do cliente. Gere pela venda informando o CPF.'; end if;
  v_token := encode(extensions.gen_random_bytes(24), 'hex');
  update public.contratos set
    token_hash = sha256(convert_to(v_token, 'UTF8')),
    link_expira_em = now() + make_interval(days => greatest(1, least(coalesce(p_dias,7), 30))),
    status = 'enviado', enviado_em = now(), enviado_por = auth.uid()
  where id = p_contrato;
  return v_token;
end $$;

-- ---------------------------------------------------------------- página pública
-- 1º passo (sem CPF): só o necessário para a tela de entrada (logo e nome da loja).
create or replace function public.contrato_publico_ler(p_token text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare c record; l record;
begin
  if p_token is null or p_token !~ '^[0-9a-f]{48}$' then return null; end if;
  select loja_id, status, aceite_em into c from public.contratos
   where token_hash = sha256(convert_to(p_token, 'UTF8'))
     and status in ('enviado','assinado') and link_expira_em > now();
  if not found then return null; end if;
  select nome, nome_fantasia, logo_path into l from public.lojas where id = c.loja_id and ativo;
  if not found then return null; end if;
  return jsonb_build_object('status', c.status, 'pede_cpf', true,
    'loja', jsonb_build_object('nome', l.nome, 'nome_fantasia', l.nome_fantasia, 'logo_path', l.logo_path));
end $$;

-- 2º passo: com o CPF certo, devolve o contrato para preencher.
create or replace function public.contrato_publico_abrir(p_token text, p_cpf text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare r record; c record; l record;
begin
  select * into r from privado.conferir_cpf(p_token, p_cpf, array['enviado']);
  if r.contrato_id is null then return jsonb_build_object('erro', r.erro); end if;
  select * into c from public.contratos where id = r.contrato_id;
  select nome, nome_fantasia, telefone, instagram, logo_path into l from public.lojas where id = c.loja_id;
  return jsonb_build_object(
    'status', 'enviado',
    'loja',   jsonb_build_object('nome', l.nome, 'nome_fantasia', l.nome_fantasia, 'telefone', l.telefone,
                                 'instagram', l.instagram, 'logo_path', l.logo_path),
    'corpo',  privado.renderizar(c.corpo_modelo, '{}'::jsonb, c.loja_id, null, false),
    'campos', c.campos,
    'dados',  c.dados,
    'expira_em', c.link_expira_em);
end $$;
revoke all on function public.contrato_publico_abrir(text, text) from public;
grant execute on function public.contrato_publico_abrir(text, text) to anon, authenticated;

-- ---------------------------------------------------------------- assinatura (Edge Function)
create or replace function public.contrato_assinar_servidor(
  p_token text, p_respostas jsonb, p_nome text, p_cpf text, p_concordo boolean,
  p_ip text, p_user_agent text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare r record; c record; f jsonb; k text; v text; d jsonb; agora timestamptz := now(); faltando text[] := '{}';
  v_corpo text; v_nome text;
begin
  select * into r from privado.conferir_cpf(p_token, p_cpf, array['enviado']);
  if r.contrato_id is null then raise exception '%', r.erro; end if;
  select * into c from public.contratos where id = r.contrato_id for update;
  if p_concordo is not true then raise exception 'É preciso marcar que leu e concorda.'; end if;
  if length(trim(coalesce(p_nome,''))) < 5 then raise exception 'Digite seu nome completo.'; end if;
  if p_respostas is null or jsonb_typeof(p_respostas) <> 'object' then p_respostas := '{}'; end if;

  d := c.dados;
  for f in select * from jsonb_array_elements(c.campos) loop
    k := f->>'chave';
    if f->>'quem' = 'cliente' and k <> 'tutor_cpf' and p_respostas ? k then
      v := left(trim(p_respostas->>k), 2000);
      d := d || jsonb_build_object(k, v);
    end if;
  end loop;
  d := d || jsonb_build_object('tutor_cpf', privado.fmt_cpf(c.cpf_esperado));   -- sempre o CPF validado
  for f in select * from jsonb_array_elements(c.campos) loop
    k := f->>'chave';
    if coalesce((f->>'obrigatorio')::boolean, false) and nullif(trim(coalesce(d->>k,'')), '') is null then
      faltando := faltando || coalesce(f->>'rotulo', k);
    end if;
  end loop;
  if cardinality(faltando) > 0 then
    raise exception 'Faltou preencher: %', array_to_string(faltando, ', ');
  end if;

  v_corpo := privado.renderizar(c.corpo_modelo, d, c.loja_id, agora);
  v_nome  := trim(p_nome);
  update public.contratos set
    dados = d,
    corpo_assinado = v_corpo,
    hash_sha256 = encode(sha256(convert_to(
      v_corpo || '|' || v_nome || '|' || c.cpf_esperado || '|' || to_char(agora at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), 'UTF8')), 'hex'),
    aceite_em = agora,
    aceite_nome = v_nome,
    aceite_cpf = c.cpf_esperado,
    aceite_ip = nullif(left(trim(p_ip), 64), ''),
    aceite_user_agent = left(p_user_agent, 400),
    status = 'assinado',
    link_expira_em = agora + interval '90 days'
  where id = c.id;
  return c.id;
end $$;

-- Baixar o PDF depois de assinado também pede o CPF (o PDF tem dados pessoais).
create or replace function public.contrato_baixar_servidor(p_token text, p_cpf text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  select * into r from privado.conferir_cpf(p_token, p_cpf, array['assinado']);
  return jsonb_build_object('contrato_id', r.contrato_id, 'erro', r.erro);
end $$;
revoke all on function public.contrato_baixar_servidor(text, text) from public, anon, authenticated;
grant execute on function public.contrato_baixar_servidor(text, text) to service_role;

-- a Edge Function confere o CPF antes de assinar
grant execute on function public.contrato_publico_abrir(text, text) to service_role;
