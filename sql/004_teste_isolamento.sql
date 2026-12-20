-- EmmaPet · 004 · Teste de isolamento entre lojas
-- Rodar no SQL Editor depois de 001, 002, 003, 005, 006 e 007 (e sempre que mudar alguma política).
-- Cria duas lojas de teste, testa o que cada lado consegue ver/fazer e desfaz
-- tudo no fim (rollback). Se algo vazar, para com "FALHA: ...".
-- Resultado esperado: NOTICE "ISOLAMENTO OK" e nenhum erro.

begin;

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-4000-8000-0000000000a1', 'teste-a@emmapet.invalid', 'authenticated', 'authenticated'),
  ('00000000-0000-4000-8000-0000000000b1', 'teste-b@emmapet.invalid', 'authenticated', 'authenticated'),
  ('00000000-0000-4000-8000-0000000000a2', 'teste-a2@emmapet.invalid', 'authenticated', 'authenticated');

insert into public.lojas (id, nome) values
  ('00000000-0000-4000-8000-00000000aaaa', 'TESTE Loja A'),
  ('00000000-0000-4000-8000-00000000bbbb', 'TESTE Loja B');
insert into public.membros (loja_id, user_id, perfil) values
  ('00000000-0000-4000-8000-00000000aaaa', '00000000-0000-4000-8000-0000000000a1', 'admin'),
  ('00000000-0000-4000-8000-00000000aaaa', '00000000-0000-4000-8000-0000000000a2', 'recepcao'),
  ('00000000-0000-4000-8000-00000000bbbb', '00000000-0000-4000-8000-0000000000b1', 'admin');
insert into public.tutores (id, loja_id, nome) values
  ('00000000-0000-4000-8000-0000000001a0', '00000000-0000-4000-8000-00000000aaaa', 'TESTE Tutor A'),
  ('00000000-0000-4000-8000-0000000001b0', '00000000-0000-4000-8000-00000000bbbb', 'TESTE Tutor B');
insert into public.pets (id, loja_id, tutor_id, nome) values
  ('00000000-0000-4000-8000-0000000002b0', '00000000-0000-4000-8000-00000000bbbb', '00000000-0000-4000-8000-0000000001b0', 'TESTE Pet B');
insert into public.contrato_modelos (id, loja_id, nome, corpo, campos) values
  ('00000000-0000-4000-8000-0000000003b0', '00000000-0000-4000-8000-00000000bbbb', 'Modelo B',
   'Contratante {{tutor_nome}} CPF {{tutor_cpf}} pet {{pet_nome}} em {{data_assinatura}}',
   '[{"chave":"tutor_nome","rotulo":"Nome","quem":"cliente","obrigatorio":true,"origem":"tutor.nome"},
     {"chave":"tutor_cpf","rotulo":"CPF","quem":"cliente","obrigatorio":true,"origem":"tutor.cpf"},
     {"chave":"pet_nome","rotulo":"Pet","quem":"cliente","obrigatorio":true,"origem":"pet.nome"},
     {"chave":"valor","rotulo":"Valor","quem":"loja","obrigatorio":false}]');
insert into public.contratos (id, loja_id, modelo_id, tutor_id, pet_id, dados) values
  ('00000000-0000-4000-8000-0000000004b0', '00000000-0000-4000-8000-00000000bbbb',
   '00000000-0000-4000-8000-0000000003b0', '00000000-0000-4000-8000-0000000001b0',
   '00000000-0000-4000-8000-0000000002b0', '{"valor":"100"}');
update public.contratos set cpf_esperado = '52998224725' where id = '00000000-0000-4000-8000-0000000004b0';

-- ===================== como usuário da Loja A =====================
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-0000000000a1","role":"authenticated"}';

do $$
declare n int; t text;
begin
  -- leitura
  if exists (select 1 from public.lojas    where nome = 'TESTE Loja B')  then raise exception 'FALHA: A vê a loja B'; end if;
  if exists (select 1 from public.membros  where loja_id = '00000000-0000-4000-8000-00000000bbbb') then raise exception 'FALHA: A vê membros de B'; end if;
  if exists (select 1 from public.tutores  where nome = 'TESTE Tutor B') then raise exception 'FALHA: A vê tutor de B'; end if;
  if exists (select 1 from public.pets     where nome = 'TESTE Pet B')   then raise exception 'FALHA: A vê pet de B'; end if;
  if exists (select 1 from public.contrato_modelos where nome = 'Modelo B') then raise exception 'FALHA: A vê modelo de B'; end if;
  if exists (select 1 from public.contratos where loja_id = '00000000-0000-4000-8000-00000000bbbb') then raise exception 'FALHA: A vê contrato de B'; end if;
  if not exists (select 1 from public.tutores where nome = 'TESTE Tutor A') then raise exception 'FALHA: A não vê o próprio tutor'; end if;

  -- escrita na loja B
  begin insert into public.tutores (loja_id, nome) values ('00000000-0000-4000-8000-00000000bbbb', 'invasor');
        raise exception 'FALHA: A inseriu tutor em B'; exception when insufficient_privilege then null; end;
  begin insert into public.membros (loja_id, user_id, perfil) values ('00000000-0000-4000-8000-00000000bbbb', '00000000-0000-4000-8000-0000000000a1', 'admin');
        raise exception 'FALHA: A se colocou como admin de B'; exception when insufficient_privilege then null; end;
  update public.tutores set nome = 'hackeado' where loja_id = '00000000-0000-4000-8000-00000000bbbb';
  get diagnostics n = row_count; if n > 0 then raise exception 'FALHA: A alterou tutor de B'; end if;
  delete from public.pets where loja_id = '00000000-0000-4000-8000-00000000bbbb';
  get diagnostics n = row_count; if n > 0 then raise exception 'FALHA: A apagou pet de B'; end if;
  update public.lojas set nome = 'hackeado' where id = '00000000-0000-4000-8000-00000000bbbb';
  get diagnostics n = row_count; if n > 0 then raise exception 'FALHA: A alterou a loja B'; end if;

  -- pet da loja A apontando para tutor da loja B (FK composta tem que barrar)
  begin insert into public.pets (loja_id, tutor_id, nome) values ('00000000-0000-4000-8000-00000000aaaa', '00000000-0000-4000-8000-0000000001b0', 'cruzado');
        raise exception 'FALHA: pet de A ligado a tutor de B'; exception when foreign_key_violation then null; end;

  -- gerar link de contrato de B
  begin t := public.contrato_gerar_link('00000000-0000-4000-8000-0000000004b0');
        raise exception 'FALHA: A gerou link de contrato de B'; exception when raise_exception then
          if sqlerrm like 'FALHA%' then raise; end if; end;

  -- criar loja nova pela API
  begin insert into public.lojas (nome) values ('loja pirata');
        raise exception 'FALHA: usuário criou loja'; exception when insufficient_privilege then null; end;
end $$;

-- recepção da loja A não gerencia equipe
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-0000000000a2","role":"authenticated"}';
do $$ begin
  begin insert into public.membros (loja_id, user_id, perfil) values ('00000000-0000-4000-8000-00000000aaaa', '00000000-0000-4000-8000-0000000000b1', 'admin');
        raise exception 'FALHA: recepção adicionou membro'; exception when insufficient_privilege then null; end;
end $$;

-- ===================== como usuário da Loja B =====================
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-0000000000b1","role":"authenticated"}';
create temp table _tk(t text) on commit drop;
grant all on _tk to authenticated, anon, service_role;
insert into _tk select public.contrato_gerar_link('00000000-0000-4000-8000-0000000004b0');

do $$ begin
  -- a própria loja não consegue forjar a assinatura
  begin update public.contratos set status = 'assinado', aceite_nome = 'forjado' where id = '00000000-0000-4000-8000-0000000004b0';
        raise exception 'FALHA: loja marcou contrato como assinado'; exception when insufficient_privilege then null; end;
end $$;

-- ===================== visitante sem login (anon) =====================
reset request.jwt.claims;
set local role anon;
do $$
declare j jsonb; tk text;
begin
  begin perform 1 from public.tutores limit 1; raise exception 'FALHA: anon leu tutores'; exception when insufficient_privilege then null; end;
  begin perform 1 from public.contratos limit 1; raise exception 'FALHA: anon leu contratos'; exception when insufficient_privilege then null; end;
  begin perform 1 from public.lojas limit 1; raise exception 'FALHA: anon leu lojas'; exception when insufficient_privilege then null; end;

  if public.contrato_publico_ler(repeat('0', 48)) is not null then raise exception 'FALHA: token falso abriu contrato'; end if;

  select t into tk from pg_temp._tk;
  -- sem CPF o link só mostra a tela de entrada
  j := public.contrato_publico_ler(tk);
  if j is null or j ? 'dados' or j ? 'corpo' then raise exception 'FALHA: link sem CPF devolveu dados: %', j; end if;
  -- CPF errado não abre
  j := public.contrato_publico_abrir(tk, '111.444.777-35');
  if j ? 'dados' or j->>'erro' is null then raise exception 'FALHA: CPF errado abriu o contrato'; end if;
  -- CPF certo abre
  j := public.contrato_publico_abrir(tk, '529.982.247-25');
  if j->'dados'->>'tutor_nome' <> 'TESTE Tutor B' then raise exception 'FALHA: CPF certo não abriu: %', j; end if;

  -- anon não assina direto: só a Edge Function (service_role)
  begin perform public.contrato_assinar_servidor(tk, '{}', 'Fulano de Tal', '529.982.247-25', true, null, null);
        raise exception 'FALHA: anon assinou sem passar pela Edge Function'; exception when insufficient_privilege then null; end;
end $$;

-- ===================== Edge Function (service_role) assina =====================
reset role;
set local role service_role;
do $$
declare tk text; id uuid;
begin
  select t into tk from pg_temp._tk;
  begin perform public.contrato_assinar_servidor(tk, '{}', 'Fulano de Tal', '111.444.777-35', true, '1.2.3.4', 'teste');
        raise exception 'FALHA: assinou com CPF de outra pessoa'; exception when raise_exception then if sqlerrm like 'FALHA%' then raise; end if; end;
  -- cliente tenta mexer em campo da loja (valor): tem que ser ignorado
  id := public.contrato_assinar_servidor(tk, '{"tutor_cpf":"000.000.000-00","valor":"1"}', 'Fulano de Tal', '529.982.247-25', true, '1.2.3.4', 'teste');
  if id is null then raise exception 'FALHA: assinatura não gravou'; end if;
  begin perform public.contrato_assinar_servidor(tk, '{}', 'Fulano de Tal', '529.982.247-25', true, '1.2.3.4', 'teste');
        raise exception 'FALHA: assinou duas vezes'; exception when raise_exception then if sqlerrm like 'FALHA%' then raise; end if; end;
end $$;

-- depois de assinado, o link só mostra o status (para baixar o PDF), não o contrato
reset role;
set local role anon;
do $$ declare j jsonb; tk text; begin
  select t into tk from pg_temp._tk;
  j := public.contrato_publico_ler(tk);
  if j->>'status' <> 'assinado' or j ? 'corpo' or j ? 'dados' then raise exception 'FALHA: link assinado devolve conteúdo: %', j; end if;
end $$;

-- baixar o PDF pede CPF; 5 erros bloqueiam o link por 30 minutos
reset role;
set local role service_role;
do $$ declare j jsonb; tk text; i int; begin
  select t into tk from pg_temp._tk;
  for i in 1..5 loop
    j := public.contrato_baixar_servidor(tk, '111.444.777-35');
    if j->>'contrato_id' is not null then raise exception 'FALHA: CPF errado liberou o PDF'; end if;
  end loop;
  j := public.contrato_baixar_servidor(tk, '529.982.247-25');
  if j->>'contrato_id' is not null then raise exception 'FALHA: bloqueio por tentativas não funcionou'; end if;
end $$;

reset role;
do $$ declare c record; begin
  select * into c from public.contratos where id = '00000000-0000-4000-8000-0000000004b0';
  if c.status <> 'assinado' or c.dados->>'valor' <> '100' or c.hash_sha256 is null
     or c.corpo_assinado not like 'Contratante TESTE Tutor B CPF 529.982.247-25 pet TESTE Pet B em %' then
    raise exception 'FALHA: contrato assinado inconsistente: % / %', c.dados, c.corpo_assinado;
  end if;
  begin update public.contratos set dados = '{}' where id = c.id;
        raise exception 'FALHA: contrato assinado foi alterado'; exception when raise_exception then if sqlerrm like 'FALHA%' then raise; end if; end;
  raise notice 'ISOLAMENTO OK';
end $$;

rollback;
