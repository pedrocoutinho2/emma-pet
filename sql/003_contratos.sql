-- EmmaPet · 003 · Contratos com link para o cliente preencher e dar o aceite
--
-- Fluxo:
--   1. A loja mantém modelos (texto com {{campos}} + lista de campos, dizendo
--      quem preenche cada um: loja ou cliente, e de onde vem: tutor.x / pet.x).
--   2. A equipe cria um contrato a partir do modelo, ligado a tutor e pet
--      (ou sem cadastro, para cliente novo). O texto do modelo é congelado.
--   3. contrato_gerar_link() devolve um token aleatório (só o hash fica no banco).
--      O link vai pelo WhatsApp: painel.emmapet.app/contrato#<token>
--   4. O cliente abre sem login, preenche só os campos dele, marca "li e concordo",
--      digita nome e CPF. contrato_publico_assinar() grava o texto final, o hash,
--      data, IP e navegador. Depois disso o contrato não muda mais.
--   5. Os dados que o cliente digitou NÃO sobrescrevem o cadastro sozinhos: a
--      equipe confere e usa contrato_aplicar_no_cadastro().

-- ---------------------------------------------------------------- modelos
create table public.contrato_modelos (
  id         uuid primary key default gen_random_uuid(),
  loja_id    uuid not null references public.lojas(id) on delete cascade,
  nome       text not null,
  servico    text,                           -- hospedagem, creche, banho e tosa...
  corpo      text not null,                  -- texto com {{chave}} e {{loja.campo}}
  campos     jsonb not null default '[]'::jsonb,
  -- cada campo: {"chave","rotulo","tipo","quem":"cliente|loja","obrigatorio",
  --              "origem":"tutor.cpf|pet.nome|...","opcoes":[...],"secao"}
  ativo      boolean not null default true,
  criado_em  timestamptz not null default now(),
  unique (loja_id, id),
  check (jsonb_typeof(campos) = 'array')
);
create index contrato_modelos_loja_idx on public.contrato_modelos(loja_id);

-- ---------------------------------------------------------------- contratos
create table public.contratos (
  id                  uuid primary key default gen_random_uuid(),
  loja_id             uuid not null references public.lojas(id) on delete cascade,
  modelo_id           uuid not null,
  tutor_id            uuid,
  pet_id              uuid,
  status              text not null default 'rascunho'
                      check (status in ('rascunho','enviado','assinado','cancelado')),
  dados               jsonb not null default '{}'::jsonb,
  corpo_modelo        text,                  -- cópia congelada do modelo
  campos              jsonb,                 -- cópia congelada dos campos
  token_hash          bytea unique,
  link_expira_em      timestamptz,
  enviado_em          timestamptz,
  enviado_por         uuid,
  corpo_assinado      text,
  hash_sha256         text,
  aceite_em           timestamptz,
  aceite_nome         text,
  aceite_cpf          text,
  aceite_ip           text,
  aceite_user_agent   text,
  aplicado_no_cadastro_em timestamptz,
  criado_por          uuid default auth.uid(),
  criado_em           timestamptz not null default now(),
  foreign key (loja_id, modelo_id) references public.contrato_modelos(loja_id, id),
  foreign key (loja_id, tutor_id)  references public.tutores(loja_id, id) on delete set null (tutor_id),
  foreign key (loja_id, pet_id)    references public.pets(loja_id, id)    on delete set null (pet_id),
  check (jsonb_typeof(dados) = 'object')
);
create index contratos_loja_idx  on public.contratos(loja_id);
create index contratos_tutor_idx on public.contratos(tutor_id);
create index contratos_pet_idx   on public.contratos(pet_id);

-- ---------------------------------------------------------------- RLS e permissões
alter table public.contrato_modelos enable row level security;
alter table public.contratos        enable row level security;
revoke all on public.contrato_modelos, public.contratos from anon;

create policy modelos_ver    on public.contrato_modelos for select to authenticated using (privado.sou_membro(loja_id));
create policy modelos_criar  on public.contrato_modelos for insert to authenticated with check (privado.sou_admin(loja_id));
create policy modelos_editar on public.contrato_modelos for update to authenticated
  using (privado.sou_admin(loja_id)) with check (privado.sou_admin(loja_id));
create policy modelos_apagar on public.contrato_modelos for delete to authenticated using (privado.sou_admin(loja_id));

create policy contratos_ver    on public.contratos for select to authenticated using (privado.sou_membro(loja_id));
create policy contratos_criar  on public.contratos for insert to authenticated with check (privado.sou_membro(loja_id));
create policy contratos_editar on public.contratos for update to authenticated
  using (privado.sou_membro(loja_id)) with check (privado.sou_membro(loja_id));
create policy contratos_apagar on public.contratos for delete to authenticated
  using (privado.sou_admin(loja_id) and status <> 'assinado');

-- A equipe só mexe nestas colunas. Status, token e todos os campos de aceite
-- só mudam pelas funções abaixo: ninguém da loja consegue "assinar" pelo cliente.
revoke insert, update on public.contratos from authenticated;
grant insert (loja_id, modelo_id, tutor_id, pet_id, dados) on public.contratos to authenticated;
grant update (tutor_id, pet_id, dados) on public.contratos to authenticated;

-- ---------------------------------------------------------------- utilitários
create or replace function privado.so_digitos(t text) returns text
language sql immutable set search_path = '' as $$ select regexp_replace(coalesce(t,''), '\D', '', 'g') $$;

create or replace function privado.cpf_valido(t text) returns boolean
language plpgsql immutable set search_path = '' as $$
declare d text := privado.so_digitos(t); s int; dv int; i int;
begin
  if length(d) <> 11 or d ~ '^(\d)\1{10}$' then return false; end if;
  for k in 9..10 loop
    s := 0;
    for i in 1..k loop s := s + substr(d,i,1)::int * (k + 2 - i); end loop;
    dv := (s * 10) % 11; if dv = 10 then dv := 0; end if;
    if dv <> substr(d,k+1,1)::int then return false; end if;
  end loop;
  return true;
end $$;

-- Troca {{loja.x}}, {{chave}} e {{data_assinatura}} pelo valor.
create or replace function privado.renderizar(p_corpo text, p_dados jsonb, p_loja uuid, p_data timestamptz,
                                              p_final boolean default true)
returns text language plpgsql stable security definer set search_path = '' as $$
declare r text := p_corpo; k text; v text; l jsonb;
begin
  select to_jsonb(x) into l from public.lojas x where x.id = p_loja;
  for k, v in select key, value from jsonb_each_text(l) loop
    r := replace(r, '{{loja.' || k || '}}', coalesce(v, ''));
  end loop;
  for k, v in select key, value from jsonb_each_text(p_dados) loop
    r := replace(r, '{{' || k || '}}', coalesce(v, ''));
  end loop;
  if p_data is not null then
    r := replace(r, '{{data_assinatura}}', to_char(p_data at time zone 'America/Sao_Paulo', 'DD/MM/YYYY HH24:MI'));
  end if;
  if not p_final then return r; end if;   -- página do cliente troca os {{campos}} ao vivo
  return regexp_replace(r, '\{\{[a-z0-9_.]+\}\}', '______', 'g');
end $$;

-- ---------------------------------------------------------------- gatilhos
-- Ao criar: congela modelo e preenche o que já existe no cadastro.
create or replace function privado.contrato_ao_criar() returns trigger
language plpgsql security definer set search_path = '' as $$
declare m record; t jsonb; p jsonb; c jsonb; o text; v text;
begin
  select corpo, campos into m from public.contrato_modelos
   where id = new.modelo_id and loja_id = new.loja_id and ativo;
  if not found then raise exception 'Modelo de contrato não encontrado nesta loja.'; end if;
  new.corpo_modelo := m.corpo;
  new.campos := m.campos;
  new.status := 'rascunho';
  select to_jsonb(x) into t from public.tutores x where x.id = new.tutor_id and x.loja_id = new.loja_id;
  select to_jsonb(x) into p from public.pets    x where x.id = new.pet_id   and x.loja_id = new.loja_id;
  for c in select * from jsonb_array_elements(m.campos) loop
    o := c->>'origem';
    if o is null or new.dados ? (c->>'chave') then continue; end if;
    v := case when o like 'tutor.%' then t->>substr(o,7)
              when o like 'pet.%'   then p->>substr(o,5) end;
    if v is not null then new.dados := new.dados || jsonb_build_object(c->>'chave', v); end if;
  end loop;
  return new;
end $$;
create trigger contratos_ao_criar before insert on public.contratos
  for each row execute function privado.contrato_ao_criar();

-- Assinado ou cancelado: congelado. Só pode ligar tutor/pet que estavam vazios
-- (cliente novo virando cadastro) e marcar "aplicado no cadastro".
create or replace function privado.contrato_congelado() returns trigger
language plpgsql set search_path = '' as $$
begin
  if old.status in ('assinado','cancelado') and (
       new.dados is distinct from old.dados or new.corpo_assinado is distinct from old.corpo_assinado
    or new.status is distinct from old.status
    or (old.tutor_id is not null and new.tutor_id is distinct from old.tutor_id)
    or (old.pet_id   is not null and new.pet_id   is distinct from old.pet_id)
    or new.hash_sha256 is distinct from old.hash_sha256
    or new.aceite_em is distinct from old.aceite_em or new.aceite_cpf is distinct from old.aceite_cpf
    or new.aceite_nome is distinct from old.aceite_nome) then
    raise exception 'Contrato % não pode ser alterado.', old.status;
  end if;
  return new;
end $$;
create trigger contratos_congelado before update on public.contratos
  for each row execute function privado.contrato_congelado();

-- ---------------------------------------------------------------- funções da equipe
create or replace function public.contrato_gerar_link(p_contrato uuid, p_dias int default 7)
returns text language plpgsql security definer set search_path = '' as $$
declare c record; v_token text;
begin
  select id, loja_id, status into c from public.contratos where id = p_contrato;
  if not found or not privado.sou_membro(c.loja_id) then raise exception 'Contrato não encontrado.'; end if;
  if c.status not in ('rascunho','enviado') then raise exception 'Contrato já %.', c.status; end if;
  v_token := encode(extensions.gen_random_bytes(24), 'hex');
  update public.contratos set
    token_hash = sha256(convert_to(v_token, 'UTF8')),
    link_expira_em = now() + make_interval(days => greatest(1, least(coalesce(p_dias,7), 30))),
    status = 'enviado', enviado_em = now(), enviado_por = auth.uid()
  where id = p_contrato;
  return v_token;   -- aparece uma vez; o link anterior deixa de valer
end $$;

create or replace function public.contrato_cancelar(p_contrato uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare c record;
begin
  select loja_id, status into c from public.contratos where id = p_contrato;
  if not found or not privado.sou_membro(c.loja_id) then raise exception 'Contrato não encontrado.'; end if;
  if c.status = 'assinado' then raise exception 'Contrato assinado não pode ser cancelado aqui.'; end if;
  update public.contratos set status = 'cancelado', token_hash = null where id = p_contrato;
end $$;

-- Leva ao cadastro o que o cliente preencheu (campos com origem tutor.x / pet.x).
-- Cria tutor e pet se o contrato foi feito sem cadastro.
create or replace function public.contrato_aplicar_no_cadastro(p_contrato uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare c record; f jsonb; o text; v text; tu jsonb := '{}'; pe jsonb := '{}';
  col_t text[] := array['nome','cpf','telefone','email','endereco'];
  col_p text[] := array['nome','especie','raca','sexo','peso_kg','doencas','medicacoes','racao'];
begin
  select * into c from public.contratos where id = p_contrato;
  if not found or not privado.sou_membro(c.loja_id) then raise exception 'Contrato não encontrado.'; end if;
  if c.status <> 'assinado' then raise exception 'Só contrato assinado vai para o cadastro.'; end if;
  for f in select * from jsonb_array_elements(c.campos) loop
    o := f->>'origem'; v := nullif(trim(c.dados->>(f->>'chave')), '');
    if o is null or v is null then continue; end if;
    if o like 'tutor.%' and substr(o,7) = any(col_t) then tu := tu || jsonb_build_object(substr(o,7), v); end if;
    if o like 'pet.%'   and substr(o,5) = any(col_p) then pe := pe || jsonb_build_object(substr(o,5), v); end if;
  end loop;
  if pe ? 'sexo' then
    pe := pe || jsonb_build_object('sexo', case lower(pe->>'sexo') when 'macho' then 'macho' when 'fêmea' then 'femea' when 'femea' then 'femea' end);
  end if;
  if pe ? 'peso_kg' then
    pe := pe || jsonb_build_object('peso_kg', nullif(regexp_replace(replace(pe->>'peso_kg', ',', '.'), '[^0-9.]', '', 'g'), ''));
  end if;

  if c.tutor_id is null then
    if not tu ? 'nome' then raise exception 'Contrato sem nome do tutor.'; end if;
    insert into public.tutores (loja_id, nome, cpf, telefone, email, endereco)
    values (c.loja_id, tu->>'nome', tu->>'cpf', tu->>'telefone', tu->>'email', tu->>'endereco')
    returning id into c.tutor_id;
  else
    update public.tutores set
      nome = coalesce(tu->>'nome', nome), cpf = coalesce(tu->>'cpf', cpf),
      telefone = coalesce(tu->>'telefone', telefone), email = coalesce(tu->>'email', email),
      endereco = coalesce(tu->>'endereco', endereco)
    where id = c.tutor_id and loja_id = c.loja_id;
  end if;

  if c.pet_id is null and pe ? 'nome' then
    insert into public.pets (loja_id, tutor_id, nome, especie, raca, sexo, peso_kg, doencas, medicacoes, racao)
    values (c.loja_id, c.tutor_id, pe->>'nome', pe->>'especie', pe->>'raca', pe->>'sexo',
            (pe->>'peso_kg')::numeric, pe->>'doencas', pe->>'medicacoes', pe->>'racao')
    returning id into c.pet_id;
  elsif c.pet_id is not null then
    update public.pets set
      nome = coalesce(pe->>'nome', nome), especie = coalesce(pe->>'especie', especie),
      raca = coalesce(pe->>'raca', raca), sexo = coalesce(pe->>'sexo', sexo),
      peso_kg = coalesce((pe->>'peso_kg')::numeric, peso_kg), doencas = coalesce(pe->>'doencas', doencas),
      medicacoes = coalesce(pe->>'medicacoes', medicacoes), racao = coalesce(pe->>'racao', racao)
    where id = c.pet_id and loja_id = c.loja_id;
  end if;

  update public.contratos set tutor_id = c.tutor_id, pet_id = c.pet_id, aplicado_no_cadastro_em = now()
   where id = p_contrato;
end $$;

-- ---------------------------------------------------------------- funções públicas (sem login)
-- Única porta de entrada do cliente. Só devolve o contrato daquele token.
create or replace function public.contrato_publico_ler(p_token text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare c record; l record;
begin
  if p_token is null or length(p_token) <> 48 then return null; end if;
  select * into c from public.contratos
   where token_hash = sha256(convert_to(p_token, 'UTF8'))
     and status = 'enviado' and link_expira_em > now();
  if not found then return null; end if;
  select nome, nome_fantasia, telefone, instagram, logo_path into l from public.lojas where id = c.loja_id and ativo;
  if not found then return null; end if;
  return jsonb_build_object(
    'loja',   jsonb_build_object('nome', l.nome, 'nome_fantasia', l.nome_fantasia, 'telefone', l.telefone,
                                 'instagram', l.instagram, 'logo_path', l.logo_path),
    'corpo',  privado.renderizar(c.corpo_modelo, '{}'::jsonb, c.loja_id, null, false),  -- só dados da loja
    'campos', c.campos,
    'dados',  c.dados,
    'expira_em', c.link_expira_em);
end $$;

create or replace function public.contrato_publico_assinar(
  p_token text, p_respostas jsonb, p_nome text, p_cpf text, p_concordo boolean)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare c record; f jsonb; k text; v text; d jsonb; h json; agora timestamptz := now(); faltando text[] := '{}';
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

  -- aceita só as chaves que são do cliente; ignora o resto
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

  begin h := nullif(current_setting('request.headers', true), '')::json; exception when others then h := null; end;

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
    aceite_ip = nullif(trim(split_part(coalesce(h->>'cf-connecting-ip', h->>'x-forwarded-for', ''), ',', 1)), ''),
    aceite_user_agent = left(h->>'user-agent', 400),
    status = 'assinado',
    token_hash = null
  where id = c.id;

  return jsonb_build_object('ok', true, 'assinado_em', agora,
    'comprovante', left(encode(sha256(convert_to(v_corpo || '|' || v_nome || '|' || v_cpf || '|' ||
      to_char(agora at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), 'UTF8')), 'hex'), 12));
end $$;

revoke all on function public.contrato_publico_ler(text) from public;
revoke all on function public.contrato_publico_assinar(text, jsonb, text, text, boolean) from public;
grant execute on function public.contrato_publico_ler(text) to anon, authenticated;
grant execute on function public.contrato_publico_assinar(text, jsonb, text, text, boolean) to anon, authenticated;

revoke all on function public.contrato_gerar_link(uuid, int) from public, anon;
revoke all on function public.contrato_cancelar(uuid) from public, anon;
revoke all on function public.contrato_aplicar_no_cadastro(uuid) from public, anon;
grant execute on function public.contrato_gerar_link(uuid, int) to authenticated;
grant execute on function public.contrato_cancelar(uuid) to authenticated;
grant execute on function public.contrato_aplicar_no_cadastro(uuid) to authenticated;
