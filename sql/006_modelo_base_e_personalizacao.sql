-- EmmaPet · 006 · Modelo base de contrato + personalização por loja
--
-- Cada loja nova recebe uma cópia dos modelos base. Em Configurações > Contratos
-- o admin edita o texto e os campos do jeito que quiser (RLS de 003 já permite).
-- Editar o modelo não muda contrato já gerado (o texto é congelado no contrato).
-- "Restaurar padrão" volta a cópia da loja para o modelo base.

alter table public.lojas add column if not exists cidade text;

create table public.contrato_modelos_base (
  id        uuid primary key default gen_random_uuid(),
  nome      text not null,
  servico   text not null unique,
  corpo     text not null,
  campos    jsonb not null default '[]'::jsonb,
  ativo     boolean not null default true,
  atualizado_em timestamptz not null default now(),
  check (jsonb_typeof(campos) = 'array')
);
alter table public.contrato_modelos_base enable row level security;
revoke all on public.contrato_modelos_base from anon;
revoke insert, update, delete on public.contrato_modelos_base from authenticated;
create policy base_ler on public.contrato_modelos_base for select to authenticated using (ativo);

alter table public.contrato_modelos add column if not exists base_id uuid references public.contrato_modelos_base(id) on delete set null;
alter table public.contrato_modelos add column if not exists atualizado_em timestamptz not null default now();

-- loja nova: copia os modelos base
create or replace function privado.loja_copiar_modelos() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.contrato_modelos (loja_id, nome, servico, corpo, campos, base_id)
  select new.id, b.nome, b.servico, b.corpo, b.campos, b.id
  from public.contrato_modelos_base b where b.ativo;
  return new;
end $$;
create trigger lojas_copiar_modelos after insert on public.lojas
  for each row execute function privado.loja_copiar_modelos();

-- admin: volta o modelo da loja para o padrão (ou cria, se a loja não tiver)
create or replace function public.contrato_modelo_restaurar_padrao(p_loja uuid, p_servico text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare b record; v_id uuid;
begin
  if not privado.sou_admin(p_loja) then raise exception 'Só o administrador da loja pode fazer isso.'; end if;
  select * into b from public.contrato_modelos_base where lower(servico) = lower(p_servico) and ativo;
  if not found then raise exception 'Não existe modelo padrão para "%".', p_servico; end if;
  select id into v_id from public.contrato_modelos
   where loja_id = p_loja and lower(servico) = lower(p_servico) order by criado_em desc limit 1;
  if v_id is null then
    insert into public.contrato_modelos (loja_id, nome, servico, corpo, campos, base_id)
    values (p_loja, b.nome, b.servico, b.corpo, b.campos, b.id) returning id into v_id;
  else
    update public.contrato_modelos set nome = b.nome, corpo = b.corpo, campos = b.campos,
           base_id = b.id, ativo = true, atualizado_em = now()
     where id = v_id;
  end if;
  return v_id;
end $$;
revoke all on function public.contrato_modelo_restaurar_padrao(uuid, text) from public, anon;
grant execute on function public.contrato_modelo_restaurar_padrao(uuid, text) to authenticated;

-- ------------------------------------------------ modelo base EmmaPet: hospedagem
-- Texto próprio do EmmaPet, feito a partir do contrato da Gi Estética como referência.
-- [CONFIRMAR] revisão de advogado antes de vender para outras lojas.
-- Campos "quem: loja" com origem venda.* vêm da venda fechada.
-- Campos "quem: cliente" o tutor preenche no link.
insert into public.contrato_modelos_base (nome, servico, corpo, campos) values (
'Contrato de Hospedagem Pet', 'hospedagem',
$corpo$CONTRATO DE HOSPEDAGEM PET

CONTRATADA
Nome: {{loja.razao_social}}
Nome fantasia: {{loja.nome_fantasia}}
CPF/CNPJ: {{loja.documento}}
Endereço: {{loja.endereco}}
Telefone: {{loja.telefone}}

CONTRATANTE (TUTOR)
Nome: {{tutor_nome}}
CPF: {{tutor_cpf}}
Endereço: {{tutor_endereco}}
Telefone: {{tutor_telefone}}
E-mail: {{tutor_email}}
Contato de emergência: {{contato_emergencia}}

1. OBJETO
Este contrato trata da hospedagem do pet identificado abaixo, no período e nas condições aqui descritas, incluindo acomodação, alimentação, higiene e cuidados básicos durante a estadia.

2. DADOS DO PET
Nome: {{pet_nome}}
Espécie e raça: {{pet_raca}}
Idade: {{pet_idade}}
Peso: {{pet_peso}} kg
Sexo: {{pet_sexo}}
Castrado: {{pet_castrado}}
Vacinas em dia: {{pet_vacinas}}
Antipulgas e vermífugo em dia: {{pet_antiparasitario}}
Doenças ou condições de saúde: {{pet_doencas}}
Medicações, doses e horários: {{pet_medicacoes}}
Alimentação (ração e quantidade): {{pet_alimentacao}}
Comportamento e cuidados especiais: {{pet_comportamento}}
Veterinário de confiança: {{veterinario}}

3. PERÍODO
Entrada: {{entrada_data}} às {{entrada_hora}}
Saída: {{saida_data}} às {{saida_hora}}
A retirada depois do dia e horário combinados poderá ser cobrada como diária adicional, no valor da diária deste contrato.

4. VALORES E PAGAMENTO
Valor da diária: R$ {{valor_diaria}}
Quantidade de diárias: {{qtd_dias}}
Valor total: R$ {{valor_total}}
Forma de pagamento: {{forma_pagamento}}

5. OBRIGAÇÕES DA CONTRATADA
• Oferecer acomodação limpa, segura e adequada ao porte do pet
• Alimentar o pet conforme as orientações do CONTRATANTE
• Administrar as medicações informadas, nas doses e horários indicados
• Acompanhar o bem-estar do pet e avisar o CONTRATANTE sobre qualquer alteração de saúde ou comportamento
• Devolver o pet e seus pertences ao fim da estadia

6. OBRIGAÇÕES DO CONTRATANTE
• Prestar informações verdadeiras e completas sobre a saúde e o comportamento do pet
• Entregar o pet com vacinas, antipulgas e vermífugo em dia, apresentando a carteira de vacinação quando solicitado
• Fornecer a ração, as medicações e as orientações necessárias para a estadia
• Manter o telefone e o contato de emergência disponíveis durante todo o período
• Retirar o pet na data e no horário combinados

7. SAÚDE E EMERGÊNCIAS
Em caso de mal-estar ou emergência, a CONTRATADA tentará falar primeiro com o CONTRATANTE e, em seguida, com o contato de emergência. Se ninguém for localizado e houver urgência, o CONTRATANTE autoriza a CONTRATADA a levar o pet ao veterinário de confiança informado ou, na falta dele, ao atendimento veterinário mais próximo. As despesas veterinárias, de transporte e de medicação ficam a cargo do CONTRATANTE.

8. LIMITES DE RESPONSABILIDADE
A CONTRATADA não responde por:
• Doenças pré-existentes ou condições de saúde não informadas pelo CONTRATANTE
• Intercorrências decorrentes de idade avançada, causas naturais ou condições não informadas
• Reações a medicações ou alimentos fornecidos pelo CONTRATANTE
• Objetos deixados com o pet e não retirados ao fim da estadia

9. ALTERAÇÃO E CANCELAMENTO
Mudanças de datas ou cancelamento devem ser comunicados à CONTRATADA o quanto antes. Valores já pagos seguem as condições combinadas no fechamento da venda.

10. FOTOS E VÍDEOS
Autorização para a CONTRATADA publicar fotos e vídeos do pet em suas redes sociais: {{autoriza_imagem}}

11. DADOS PESSOAIS
Os dados informados neste contrato serão usados apenas para prestar o serviço, entrar em contato com o CONTRATANTE e cumprir obrigações legais, nos termos da Lei Geral de Proteção de Dados (Lei nº 13.709/2018). Eles só serão compartilhados quando necessário para o próprio serviço, como em um atendimento veterinário de emergência.

12. DISPOSIÇÕES GERAIS
Este contrato passa a valer a partir do aceite eletrônico do CONTRATANTE, registrado no termo de aceite anexo, que as partes reconhecem como forma válida de assinatura. Fica eleito o foro da comarca de {{loja.cidade}} para resolver qualquer questão sobre este contrato.

Local e data: {{loja.cidade}}, {{data_assinatura}}$corpo$,
$campos$[
 {"secao":"Seus dados","chave":"tutor_nome","rotulo":"Nome completo","tipo":"texto","quem":"cliente","obrigatorio":true,"origem":"tutor.nome"},
 {"secao":"Seus dados","chave":"tutor_cpf","rotulo":"CPF","tipo":"cpf","quem":"loja","obrigatorio":true,"origem":"tutor.cpf"},
 {"secao":"Seus dados","chave":"tutor_endereco","rotulo":"Endereço completo","tipo":"texto","quem":"cliente","obrigatorio":true,"origem":"tutor.endereco"},
 {"secao":"Seus dados","chave":"tutor_telefone","rotulo":"Telefone (WhatsApp)","tipo":"telefone","quem":"cliente","obrigatorio":true,"origem":"tutor.telefone"},
 {"secao":"Seus dados","chave":"tutor_email","rotulo":"E-mail","tipo":"email","quem":"cliente","obrigatorio":false,"origem":"tutor.email"},
 {"secao":"Seus dados","chave":"contato_emergencia","rotulo":"Contato de emergência (nome e telefone)","tipo":"texto","quem":"cliente","obrigatorio":true},
 {"secao":"Dados do pet","chave":"pet_nome","rotulo":"Nome do pet","tipo":"texto","quem":"cliente","obrigatorio":true,"origem":"pet.nome"},
 {"secao":"Dados do pet","chave":"pet_raca","rotulo":"Espécie e raça","tipo":"texto","quem":"cliente","obrigatorio":true,"origem":"pet.raca"},
 {"secao":"Dados do pet","chave":"pet_idade","rotulo":"Idade","tipo":"texto","quem":"cliente","obrigatorio":true},
 {"secao":"Dados do pet","chave":"pet_peso","rotulo":"Peso (kg)","tipo":"numero","quem":"cliente","obrigatorio":false,"origem":"pet.peso_kg"},
 {"secao":"Dados do pet","chave":"pet_sexo","rotulo":"Sexo","tipo":"opcao","quem":"cliente","obrigatorio":true,"origem":"pet.sexo","opcoes":["Macho","Fêmea"]},
 {"secao":"Dados do pet","chave":"pet_castrado","rotulo":"Castrado?","tipo":"opcao","quem":"cliente","obrigatorio":true,"opcoes":["Sim","Não"]},
 {"secao":"Saúde","chave":"pet_vacinas","rotulo":"Vacinas em dia?","tipo":"opcao","quem":"cliente","obrigatorio":true,"opcoes":["Sim","Não"]},
 {"secao":"Saúde","chave":"pet_antiparasitario","rotulo":"Antipulgas e vermífugo em dia?","tipo":"opcao","quem":"cliente","obrigatorio":true,"opcoes":["Sim","Não"]},
 {"secao":"Saúde","chave":"pet_doencas","rotulo":"Tem alguma doença ou condição de saúde? Qual?","tipo":"texto_longo","quem":"cliente","obrigatorio":true,"origem":"pet.doencas"},
 {"secao":"Saúde","chave":"pet_medicacoes","rotulo":"Toma alguma medicação? Qual, dose e horários","tipo":"texto_longo","quem":"cliente","obrigatorio":true,"origem":"pet.medicacoes"},
 {"secao":"Saúde","chave":"pet_alimentacao","rotulo":"Ração e quantidade por refeição","tipo":"texto_longo","quem":"cliente","obrigatorio":true,"origem":"pet.racao"},
 {"secao":"Saúde","chave":"pet_comportamento","rotulo":"Comportamento e cuidados especiais","tipo":"texto_longo","quem":"cliente","obrigatorio":false},
 {"secao":"Saúde","chave":"veterinario","rotulo":"Veterinário de confiança (nome e telefone)","tipo":"texto","quem":"cliente","obrigatorio":false},
 {"secao":"Autorização","chave":"autoriza_imagem","rotulo":"Autoriza fotos e vídeos do pet nas redes sociais da loja?","tipo":"opcao","quem":"cliente","obrigatorio":true,"opcoes":["Sim","Não"]},
 {"secao":"Hospedagem","chave":"entrada_data","rotulo":"Data de entrada","tipo":"data","quem":"loja","obrigatorio":true,"origem":"venda.entrada_data"},
 {"secao":"Hospedagem","chave":"entrada_hora","rotulo":"Hora de entrada","tipo":"hora","quem":"loja","obrigatorio":true,"origem":"venda.entrada_hora"},
 {"secao":"Hospedagem","chave":"saida_data","rotulo":"Data de saída","tipo":"data","quem":"loja","obrigatorio":true,"origem":"venda.saida_data"},
 {"secao":"Hospedagem","chave":"saida_hora","rotulo":"Hora de saída","tipo":"hora","quem":"loja","obrigatorio":true,"origem":"venda.saida_hora"},
 {"secao":"Valores","chave":"valor_diaria","rotulo":"Valor da diária","tipo":"moeda","quem":"loja","obrigatorio":true,"origem":"venda.valor_diaria"},
 {"secao":"Valores","chave":"qtd_dias","rotulo":"Quantidade de diárias","tipo":"numero","quem":"loja","obrigatorio":true,"origem":"venda.qtd_dias"},
 {"secao":"Valores","chave":"valor_total","rotulo":"Valor total","tipo":"moeda","quem":"loja","obrigatorio":true,"origem":"venda.valor_total"},
 {"secao":"Valores","chave":"forma_pagamento","rotulo":"Forma de pagamento","tipo":"opcao","quem":"loja","obrigatorio":true,"origem":"venda.forma_pagamento","opcoes":["PIX","Dinheiro","Débito","Crédito"]}
]$campos$::jsonb);
