-- EmmaPet · 001 · Base multi-tenant (lojas, membros, funções de acesso)
-- Regra: nenhuma loja enxerga ou altera dado de outra. Toda tabela de negócio
-- tem loja_id e RLS. Visitante sem login (anon) não lê nenhuma tabela;
-- só chama as funções públicas do contrato (003).

create schema if not exists privado;  -- fora da API: não aparece no PostgREST

-- ---------------------------------------------------------------- lojas
create table public.lojas (
  id             uuid primary key default gen_random_uuid(),
  nome           text not null,                 -- nome exibido no sistema
  nome_fantasia  text,
  razao_social   text,                          -- nome da pessoa ou empresa no contrato
  documento      text,                          -- CPF ou CNPJ da contratada
  telefone       text,
  email          text,
  endereco       text,
  instagram      text,
  logo_path      text,                          -- caminho no bucket "logos": <loja_id>/logo.png
  ativo          boolean not null default true,
  criado_em      timestamptz not null default now()
);

-- ---------------------------------------------------------------- membros
create table public.membros (
  loja_id    uuid not null references public.lojas(id) on delete cascade,
  user_id    uuid not null references auth.users(id) on delete cascade,
  perfil     text not null check (perfil in ('admin','recepcao','monitor')),
  nome       text,
  cargo      text,
  ativo      boolean not null default true,
  criado_em  timestamptz not null default now(),
  primary key (loja_id, user_id)
);
create index membros_user_idx on public.membros(user_id);

-- ---------------------------------------------------------------- funções de acesso
-- security definer: leem membros sem passar pela RLS (evita recursão).
create or replace function privado.minhas_lojas()
returns setof uuid language sql stable security definer set search_path = '' as $$
  select m.loja_id from public.membros m
  join public.lojas l on l.id = m.loja_id
  where m.user_id = auth.uid() and m.ativo and l.ativo
$$;

create or replace function privado.sou_membro(p_loja uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from privado.minhas_lojas() x where x = p_loja)
$$;

create or replace function privado.sou_admin(p_loja uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.membros m join public.lojas l on l.id = m.loja_id
    where m.loja_id = p_loja and m.user_id = auth.uid()
      and m.ativo and l.ativo and m.perfil = 'admin')
$$;

revoke all on schema privado from public;
grant usage on schema privado to authenticated;
revoke all on all functions in schema privado from public;
grant execute on all functions in schema privado to authenticated;

-- ---------------------------------------------------------------- RLS
alter table public.lojas   enable row level security;
alter table public.membros enable row level security;
revoke all on public.lojas, public.membros from anon;

-- lojas: membro vê a própria; admin edita a própria. Criar e apagar loja é só
-- pelo SQL Editor / service role (sem política de insert/delete).
create policy lojas_ver    on public.lojas for select to authenticated using (privado.sou_membro(id));
create policy lojas_editar on public.lojas for update to authenticated
  using (privado.sou_admin(id)) with check (privado.sou_admin(id));

-- membros: equipe vê a equipe da própria loja; só admin gerencia.
create policy membros_ver    on public.membros for select to authenticated using (privado.sou_membro(loja_id));
create policy membros_criar  on public.membros for insert to authenticated with check (privado.sou_admin(loja_id));
create policy membros_editar on public.membros for update to authenticated
  using (privado.sou_admin(loja_id)) with check (privado.sou_admin(loja_id));
create policy membros_apagar on public.membros for delete to authenticated using (privado.sou_admin(loja_id));

-- Sempre pelo menos um admin ativo por loja.
create or replace function privado.garante_admin() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_loja uuid := coalesce(old.loja_id, new.loja_id);
begin
  if exists (select 1 from public.lojas where id = v_loja) and not exists (
    select 1 from public.membros where loja_id = v_loja and perfil = 'admin' and ativo
  ) then
    raise exception 'A loja precisa de pelo menos um administrador ativo.';
  end if;
  return null;
end $$;
create constraint trigger membros_garante_admin
  after update or delete on public.membros
  deferrable initially deferred
  for each row execute function privado.garante_admin();

-- ---------------------------------------------------------------- logos (storage)
-- Leitura pública (a logo aparece na página do contrato). Escrita só pelo admin,
-- e só na pasta da própria loja: logos/<loja_id>/...
insert into storage.buckets (id, name, public) values ('logos', 'logos', true)
on conflict (id) do nothing;

create policy logos_admin_escreve on storage.objects for insert to authenticated
  with check (bucket_id = 'logos' and privado.sou_admin(((storage.foldername(name))[1])::uuid));
create policy logos_admin_atualiza on storage.objects for update to authenticated
  using (bucket_id = 'logos' and privado.sou_admin(((storage.foldername(name))[1])::uuid));
create policy logos_admin_apaga on storage.objects for delete to authenticated
  using (bucket_id = 'logos' and privado.sou_admin(((storage.foldername(name))[1])::uuid));
