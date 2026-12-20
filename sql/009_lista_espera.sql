-- 009_lista_espera.sql
-- EmmaPet · lista de espera do site emmapet.app (20/12/2026)
-- Formulário público grava aqui. Visitante só insere: não lê, não altera, não apaga.
-- Leitura só pelo painel do Supabase (service role) até existir tela no sistema.

create table if not exists public.lista_espera (
  id            uuid primary key default gen_random_uuid(),
  criado_em     timestamptz not null default now(),
  nome          text not null check (char_length(btrim(nome)) between 2 and 120),
  loja          text not null check (char_length(btrim(loja)) between 2 and 120),
  whatsapp      text not null check (whatsapp ~ '^[0-9]{10,13}$'),
  email         text check (email is null or (char_length(email) <= 160 and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')),
  cidade        text check (cidade is null or char_length(cidade) <= 120),
  servicos      text[] not null default '{}' check (cardinality(servicos) <= 10),
  consentimento boolean not null check (consentimento),
  origem        text not null default 'site' check (char_length(origem) <= 40)
);

comment on table public.lista_espera is 'Interessados no EmmaPet vindos do site emmapet.app. Dado pessoal (LGPD): usar só para contato sobre o lançamento.';

alter table public.lista_espera enable row level security;

revoke all on public.lista_espera from anon, authenticated;
grant insert (nome, loja, whatsapp, email, cidade, servicos, consentimento, origem) on public.lista_espera to anon;

drop policy if exists lista_espera_inserir_publico on public.lista_espera;
create policy lista_espera_inserir_publico on public.lista_espera
  for insert to anon
  with check (consentimento and origem = 'site');

create index if not exists lista_espera_criado_em_idx on public.lista_espera (criado_em desc);
