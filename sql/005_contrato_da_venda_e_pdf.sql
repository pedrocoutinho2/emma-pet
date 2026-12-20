-- EmmaPet · 005 · Contrato nasce da venda fechada + PDF final com termo de aceite
--
-- Fluxo (definido pelo Pedro em 19/12/2026):
--   1. A loja monta o serviço e fecha a venda.
--   2. Na venda fechada, botão "Gerar contrato": contrato_gerar() escolhe o modelo
--      do serviço, preenche dados da loja + tutor/pet + venda e já devolve o link.
--   3. O cliente abre o link, preenche os dados dele e dá o aceite.
--   4. A Edge Function "contrato" grava o aceite e gera o PDF final
--      (contrato + termo de aceite), salvo no bucket privado "contratos".
--   5. O cliente baixa o PDF na hora (e pelo mesmo link por 90 dias);
--      a loja vê e baixa na ficha do tutor, do pet e na venda.

-- ---------------------------------------------------------------- colunas novas
alter table public.contratos
  add column orcamento_id   uuid,          -- venda/orçamento de origem. FK entra quando a tabela existir
  add column servico        text,
  add column pdf_path       text,          -- contratos/<loja_id>/<contrato_id>.pdf
  add column pdf_sha256     text,
  add column pdf_gerado_em  timestamptz;
create index contratos_orcamento_idx on public.contratos(orcamento_id);

-- ---------------------------------------------------------------- gerar a partir da venda
-- p_venda: valores da venda, chave = nome depois de "venda." na origem do campo
-- ex.: {"entrada_data":"20/12/2026","valor_diaria":"80,00","valor_total":"240,00","forma_pagamento":"PIX"}
create or replace function public.contrato_gerar(
  p_loja uuid, p_servico text, p_tutor uuid, p_pet uuid,
  p_orcamento uuid default null, p_venda jsonb default '{}'::jsonb, p_dias int default 7)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_modelo uuid; v_campos jsonb; f jsonb; o text; d jsonb := '{}'; v_id uuid; v_token text;
begin
  if not privado.sou_membro(p_loja) then raise exception 'Sem acesso a esta loja.'; end if;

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

  -- um contrato aberto por venda: se já existe e não foi assinado, reaproveita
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

  v_token := public.contrato_gerar_link(v_id, p_dias);
  return jsonb_build_object('contrato_id', v_id, 'token', v_token);
end $$;

revoke all on function public.contrato_gerar(uuid, text, uuid, uuid, uuid, jsonb, int) from public, anon;
grant execute on function public.contrato_gerar(uuid, text, uuid, uuid, uuid, jsonb, int) to authenticated;

-- ---------------------------------------------------------------- leitura pública
-- Agora também responde contrato assinado (para a tela de "baixar meu contrato").
create or replace function public.contrato_publico_ler(p_token text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare c record; l record;
begin
  if p_token is null or length(p_token) <> 48 then return null; end if;
  select * into c from public.contratos
   where token_hash = sha256(convert_to(p_token, 'UTF8'))
     and status in ('enviado','assinado') and link_expira_em > now();
  if not found then return null; end if;
  select nome, nome_fantasia, telefone, instagram, logo_path into l from public.lojas where id = c.loja_id and ativo;
  if not found then return null; end if;
  if c.status = 'assinado' then
    return jsonb_build_object('status', 'assinado', 'assinado_em', c.aceite_em,
      'loja', jsonb_build_object('nome', l.nome, 'nome_fantasia', l.nome_fantasia, 'logo_path', l.logo_path));
  end if;
  return jsonb_build_object(
    'status', 'enviado',
    'loja',   jsonb_build_object('nome', l.nome, 'nome_fantasia', l.nome_fantasia, 'telefone', l.telefone,
                                 'instagram', l.instagram, 'logo_path', l.logo_path),
    'corpo',  privado.renderizar(c.corpo_modelo, '{}'::jsonb, c.loja_id, null, false),
    'campos', c.campos,
    'dados',  c.dados,
    'expira_em', c.link_expira_em);
end $$;

-- ---------------------------------------------------------------- assinatura (só pela Edge Function)
-- Sai a versão de 003 (aberta para anon). A assinatura agora passa sempre pela
-- Edge Function, que registra IP e navegador do cliente e gera o PDF na sequência.
drop function public.contrato_publico_assinar(text, jsonb, text, text, boolean);

create or replace function public.contrato_assinar_servidor(
  p_token text, p_respostas jsonb, p_nome text, p_cpf text, p_concordo boolean,
  p_ip text, p_user_agent text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare c record; f jsonb; k text; v text; d jsonb; agora timestamptz := now(); faltando text[] := '{}';
  v_corpo text; v_nome text; v_cpf text;
begin
  if p_token is null or length(p_token) <> 48 then raise exception 'Link inválido ou expirado.'; end if;
  select * into c from public.contratos
   where token_hash = sha256(convert_to(p_token, 'UTF8'))
     and status = 'enviado' and link_expira_em > now()
   for update;
  if not found then raise exception 'Link inválido ou expirado.'; end if;
  if p_concordo is not true then raise exception 'É preciso marcar que leu e concorda.'; end if;
  if length(trim(coalesce(p_nome,''))) < 5 then raise exception 'Digite seu nome completo.'; end if;
  if not privado.cpf_valido(p_cpf) then raise exception 'CPF inválido.'; end if;
  if p_respostas is null or jsonb_typeof(p_respostas) <> 'object' then p_respostas := '{}'; end if;

  d := c.dados;
  for f in select * from jsonb_array_elements(c.campos) loop
    k := f->>'chave';
    if f->>'quem' = 'cliente' and p_respostas ? k then
      v := left(trim(p_respostas->>k), 2000);
      d := d || jsonb_build_object(k, v);
    end if;
    if coalesce((f->>'obrigatorio')::boolean, false) and nullif(trim(coalesce(d->>k,'')), '') is null then
      faltando := faltando || coalesce(f->>'rotulo', k);
    end if;
  end loop;
  if cardinality(faltando) > 0 then
    raise exception 'Faltou preencher: %', array_to_string(faltando, ', ');
  end if;

  v_corpo := privado.renderizar(c.corpo_modelo, d, c.loja_id, agora);
  v_nome  := trim(p_nome);
  v_cpf   := privado.so_digitos(p_cpf);
  update public.contratos set
    dados = d,
    corpo_assinado = v_corpo,
    hash_sha256 = encode(sha256(convert_to(
      v_corpo || '|' || v_nome || '|' || v_cpf || '|' || to_char(agora at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), 'UTF8')), 'hex'),
    aceite_em = agora,
    aceite_nome = v_nome,
    aceite_cpf = v_cpf,
    aceite_ip = nullif(left(trim(p_ip), 64), ''),
    aceite_user_agent = left(p_user_agent, 400),
    status = 'assinado',
    link_expira_em = agora + interval '90 days'   -- mesmo link serve para baixar o PDF
  where id = c.id;
  return c.id;
end $$;

revoke all on function public.contrato_assinar_servidor(text, jsonb, text, text, boolean, text, text) from public, anon, authenticated;
grant execute on function public.contrato_assinar_servidor(text, jsonb, text, text, boolean, text, text) to service_role;

-- Cancelar continua igual; gerar link novo depois de assinado continua barrado (003).

-- ---------------------------------------------------------------- PDFs (storage privado)
-- Só a Edge Function (service role) grava. Equipe da loja lê os da própria loja.
insert into storage.buckets (id, name, public) values ('contratos', 'contratos', false)
on conflict (id) do nothing;

create policy contratos_pdf_loja_le on storage.objects for select to authenticated
  using (bucket_id = 'contratos' and privado.sou_membro(((storage.foldername(name))[1])::uuid));
