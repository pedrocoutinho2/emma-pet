---
chapeu: crista-labs
projeto: emmapet
tipo: decisao
data: 2026-12-19
---
# Decisão: banco único multi-tenant + módulo de Contratos

## Decisão
- Um projeto Supabase só para o EmmaPet. Cada loja é um tenant (`lojas`), equipe em `membros` (admin, recepcao, monitor).
- Toda tabela de negócio tem `loja_id` + RLS. FK composta `(loja_id, id)` impede ligar registro de uma loja a outro de outra.
- Visitante sem login (anon) não lê nenhuma tabela. A única porta pública são duas funções do contrato, que só respondem a um token válido.
- Banco separado por cliente fica como exceção paga (contrato exigir ou volume muito alto).
- Motivo: custo por projeto no Supabase, migrations em N bancos, regra "1 sistema = 1 projeto Supabase".

## Contratos
- Modelos por loja: texto com `{{campos}}` + lista de campos (quem preenche: loja ou cliente; origem: `tutor.x` / `pet.x`).
- Contrato criado a partir do modelo, ligado a tutor e pet (ou sem cadastro, para cliente novo). Texto do modelo fica congelado no contrato.
- Link: `painel.emmapet.app/contrato#<token>` (token no `#` não vai para log de servidor). Só o hash do token fica no banco. Vale 7 dias (máx. 30). Gerar de novo invalida o anterior.
- Cliente preenche só os campos dele, marca "li e concordo", digita nome e CPF (validado). Grava: texto final, SHA-256, data, IP, navegador. Depois de assinado não muda e o link morre.
- A loja não consegue marcar contrato como assinado (permissão por coluna; só a função pública assina).
- Dados digitados pelo cliente não sobrescrevem o cadastro sozinhos: a equipe confere e clica em "aplicar no cadastro" (cria tutor e pet se for cliente novo).
- Aceite da contratada = envio do link pela loja (registrado em `enviado_por` / `enviado_em`).
- Validade: aceite eletrônico com registro é assinatura eletrônica simples, aceita entre particulares (MP 2.200-2/2001, art. 10, §2º). Não é parecer jurídico.

## Fluxo definido pelo Pedro (19/12/2026, 17h54)
1. A loja monta o serviço e fecha a venda.
2. Na venda fechada, botão **Gerar contrato**: `contrato_gerar()` pega o modelo do serviço, preenche dados da loja, do tutor/pet e da venda (período, valores, pagamento) e devolve o link. Gerar de novo para a mesma venda reaproveita o contrato e invalida o link anterior.
3. O cliente abre o link, preenche os dados dele e dá o aceite.
4. A Edge Function `contrato` grava o aceite (com IP e navegador reais do cliente) e gera o **PDF final: contrato + termo de aceite eletrônico**, com a logo da loja no topo. PDF salvo no bucket privado `contratos/<loja_id>/`.
5. O cliente baixa o PDF na hora e pelo mesmo link por 90 dias. A loja baixa no sistema (ficha do tutor, do pet e venda).
- Assinatura só passa pela Edge Function (anon não assina direto), para garantir PDF e registro do IP.

## Cliente final sem login, validado por CPF (19/12/2026, 18h09)
- O cliente final nunca tem conta nem senha. Abre o link e confirma o CPF.
- Ao gerar o contrato a loja informa o CPF do cliente (do cadastro do tutor ou digitado na venda). Sem CPF válido, não gera.
- Sem o CPF certo o link mostra só a logo e o nome da loja. 5 CPFs errados bloqueiam o link por 30 min. Vale para abrir, assinar e baixar o PDF.
- O CPF do contrato é sempre o validado; o cliente não consegue trocar.
- `sql/007_validacao_por_cpf.sql`.

## Modelo base EmmaPet (19/12/2026, 18h09)
- Texto próprio do EmmaPet feito a partir do contrato da Gisele: 12 cláusulas (objeto, pet, período com diária extra por atraso, valores, obrigações das partes, saúde e emergência com contato de emergência, limites de responsabilidade, alteração e cancelamento, fotos e vídeos, LGPD, foro).
- A loja da Gisele fica com o contrato original dela (seed troca a cópia); ela pode voltar ao modelo EmmaPet em Configurações.
- [CONFIRMAR] revisão de advogado antes de vender para outras lojas.

## Contrato só quando a loja pede (19/12/2026, 18h13)
- Nada gera contrato sozinho. Fechar venda NÃO cria contrato. Só o botão "Gerar contrato" na venda fechada chama `contrato_gerar()`. Venda sem contrato é normal.

## Modelos por serviço (19/12/2026, 18h13)
- Modelos base EmmaPet: hospedagem (006), creche, banho e tosa (`estetica`), adestramento, transporte (táxi dog), passeio e pet sitter (`sql/008_modelos_por_servico.sql`). Chaves batem com as categorias do sistema.
- Saúde/veterinário ficou de fora: [CONFIRMAR] termo próprio do veterinário responsável.
- Revisão em `contratos/modelos-contrato-emmapet-revisao.md`.

## Supabase (19/12/2026, 18h15)
- 19/12: criação pelo conector barrada (limite de 2 projetos gratuitos).
- 20/12: Pedro criou o projeto Emma Pet (`dstllxpysyxotrbvnyly`) e o conector Supabase_EmmaPet. Aplicados 001 a 008, teste de isolamento OK no banco real, função `contrato` publicada (sem JWT) e testada ponta a ponta.

## Personalização (19/12/2026, 17h57)
- Nome da loja no sistema: o do contrato, "Gisele Pires Estética Canina e Hospedagem".
- Modelo base padrão (`contrato_modelos_base`) copiado para cada loja nova. Em Configurações > Contratos o admin edita texto e campos livremente; "Restaurar padrão" volta ao base. Editar não altera contrato já gerado.
- Contrato e PDF levam a logo da loja (bucket `logos`). Marca EmmaPet só no rodapé.

## Arquivos
- `sql/001_multitenant_base.sql`, `sql/002_tutores_pets.sql`, `sql/003_contratos.sql`, `sql/005_contrato_da_venda_e_pdf.sql`, `sql/006_modelo_base_e_personalizacao.sql`, `sql/007_validacao_por_cpf.sql`, `sql/008_modelos_por_servico.sql`, `sql/004_teste_isolamento.sql` (aplicar nesta ordem: 001, 002, 003, 005, 006, 007, 008, depois rodar 004)
- `supabase/functions/contrato/index.ts` e `pdf.ts` (deploy com `--no-verify-jwt`)
- 004 roda tudo em transação e desfaz no fim. Esperado: `NOTICE: ISOLAMENTO OK`. Testado em Postgres 16 local em 19/12/2026, inclusive com política quebrada de propósito (o teste acusou).
- Seed da primeira loja fica fora do repositório (dado pessoal, repo público).

## Pendências
- [ ] Supabase Auth: Site URL e cadastro fechado (só convite)
- O painel ainda é protótipo com dados no navegador. Para cliente entrar de verdade: login (Supabase Auth) e leitura/gravação no banco.
- Telas: seção Contratos no painel (modelos, contratos por tutor/pet, gerar link, aplicar no cadastro) e página pública do contrato.
- Convite de equipe pela tela Usuários: Edge Function com service role (convida e grava em `membros`).
- Matriz de acesso por perfil com a cliente (hoje: qualquer membro lê/grava; só admin apaga e gerencia equipe/modelos).
