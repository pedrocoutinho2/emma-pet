-- EmmaPet · 002 · Tutores e pets
-- Padrão de toda tabela de negócio: loja_id + RLS por loja + FK composta
-- (loja_id, id), para um pet nunca apontar para tutor de outra loja.

create table public.tutores (
  id         uuid primary key default gen_random_uuid(),
  loja_id    uuid not null references public.lojas(id) on delete cascade,
  nome       text not null,
  cpf        text,
  telefone   text,
  email      text,
  endereco   text,
  obs        text,
  criado_em  timestamptz not null default now(),
  unique (loja_id, id)
);
create index tutores_loja_idx on public.tutores(loja_id);

create table public.pets (
  id          uuid primary key default gen_random_uuid(),
  loja_id     uuid not null references public.lojas(id) on delete cascade,
  tutor_id    uuid not null,
  nome        text not null,
  especie     text,
  raca        text,
  sexo        text check (sexo in ('macho','femea')),
  nascimento  date,
  peso_kg     numeric(5,2),
  doencas     text,
  medicacoes  text,
  racao       text,
  obs         text,
  foto_path   text,
  criado_em   timestamptz not null default now(),
  unique (loja_id, id),
  foreign key (loja_id, tutor_id) references public.tutores(loja_id, id) on delete cascade
);
create index pets_loja_idx  on public.pets(loja_id);
create index pets_tutor_idx on public.pets(tutor_id);

alter table public.tutores enable row level security;
alter table public.pets    enable row level security;
revoke all on public.tutores, public.pets from anon;

-- Equipe da loja (qualquer perfil) lê e grava; só admin apaga.
-- [CONFIRMAR] refinar por perfil quando fechar a matriz de acesso com a cliente.
create policy tutores_ver    on public.tutores for select to authenticated using (privado.sou_membro(loja_id));
create policy tutores_criar  on public.tutores for insert to authenticated with check (privado.sou_membro(loja_id));
create policy tutores_editar on public.tutores for update to authenticated
  using (privado.sou_membro(loja_id)) with check (privado.sou_membro(loja_id));
create policy tutores_apagar on public.tutores for delete to authenticated using (privado.sou_admin(loja_id));

create policy pets_ver    on public.pets for select to authenticated using (privado.sou_membro(loja_id));
create policy pets_criar  on public.pets for insert to authenticated with check (privado.sou_membro(loja_id));
create policy pets_editar on public.pets for update to authenticated
  using (privado.sou_membro(loja_id)) with check (privado.sou_membro(loja_id));
create policy pets_apagar on public.pets for delete to authenticated using (privado.sou_admin(loja_id));
