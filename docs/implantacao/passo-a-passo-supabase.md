# EmmaPet · Subir banco e contratos no Supabase

Tempo estimado: 20 a 30 minutos. Tudo testado em Postgres local em 19/12/2026 (o pacote inteiro, na ordem abaixo).

## O que tem neste pacote

| Arquivo | Para quê |
|---|---|
| `01-banco-completo.sql` | Banco inteiro num arquivo só (001, 002, 003, 005, 006, 007, 008). Roda uma vez. |
| `02-teste-isolamento.sql` | Confere que uma loja não vê nada da outra. Não grava nada (desfaz no fim). |
| `supabase/functions/contrato/` | Função que assina o contrato e gera o PDF (`index.ts` + `pdf.ts`). |
| `NAO-VERSIONAR/03-entrada-loja-gisele.sql` | Cria a loja da Gisele. Tem dado pessoal: não vai para o GitHub. |
| `NAO-VERSIONAR/logo.png` | Logo da Gisele (tirada do PDF do contrato dela). |
| `sql-separado/` | Os mesmos SQL em arquivos numerados. São estes que vão para `sql/` do repositório. |
| `modelos-contrato-emmapet-revisao.md` | Texto dos 6 modelos de contrato, para leitura e revisão do advogado. |
| `contrato-modelo-emmapet-exemplo.pdf` | Exemplo do PDF final com termo de aceite (dados fictícios). |
| `decisao-multitenant-contratos.md` | Registro das decisões. Vai para `50-decisoes` no vault. |
| `04-PENDENCIAS-OUTRAS-CONVERSAS.md` | Tudo que ficou pendente nas outras conversas (protótipo v3.17, site, vault, mascote). |

---

## Passo 1 · Criar o projeto

O limite de 2 projetos gratuitos está cheio. Escolha um caminho:
- **Plano Pro** na org (cerca de US$ 25/mês + projeto), ou
- **Pausar** um projeto gratuito que não usa mais (Dashboard > projeto > Settings > General > Pause).

Depois: **New project**
- Nome: `emmapet`
- Região: **South America (São Paulo)**
- Senha do banco: gere e guarde no gerenciador de senhas (não no vault)

Espere ficar verde (1 a 2 minutos).

## Passo 2 · Banco

SQL Editor > New query > colar **todo** o `01-banco-completo.sql` > Run.

Esperado: "Success. No rows returned". Se der erro, pare e me mande a mensagem.

## Passo 3 · Teste de isolamento

Nova query > colar `02-teste-isolamento.sql` > Run.

Esperado na aba de mensagens: `NOTICE: ISOLAMENTO OK`. Qualquer linha começando com `FALHA:` = não seguir, me mandar o print.

## Passo 4 · Função do contrato

**Pelo painel (sem instalar nada):**
1. Edge Functions > Deploy a new function > Via Editor.
2. Nome: `contrato`.
3. Apagar o conteúdo de exemplo, colar o `index.ts`.
4. Adicionar arquivo `pdf.ts` (botão de novo arquivo no editor) e colar o `pdf.ts`.
5. Deploy.
6. Na função > Details (ou Settings): **desligar "Enforce JWT verification"**. A página do cliente não tem login: quem protege é o link + CPF.

**Ou pelo terminal**, se tiver a CLI:
```
supabase functions deploy contrato --no-verify-jwt --project-ref <ref-do-projeto>
```

Opcional: em Edge Functions > Secrets, criar `ORIGENS_PERMITIDAS` = `https://painel.emmapet.app` (já é o padrão).

## Passo 5 · Autenticação (só configurar, ninguém é convidado ainda)

Authentication > URL Configuration:
- Site URL: `https://painel.emmapet.app`
- Redirect URLs: `https://painel.emmapet.app/**`

Authentication > Sign In / Providers: deixar só **Email**. Desligar "Allow new users to sign up" (só entra quem for convidado).

## Passo 6 · Loja da Gisele (fazer quando o painel estiver ligado ao Supabase)

Por que esperar: o convite manda e-mail para ela, e hoje o painel ainda é o protótipo. Se convidar agora, o link do e-mail leva a uma tela que ainda não usa o banco.

Quando for a hora:
1. Authentication > Users > Invite user > `<e-mail da cliente>`. (Isso envia e-mail para ela.)
2. SQL Editor > colar `NAO-VERSIONAR/03-entrada-loja-gisele.sql` > Run.
   - Se aparecer "Convide <e-mail da cliente> no Auth antes", o passo 1 não foi feito.
3. Pegar o id da loja:
   ```sql
   select id from public.lojas where email = '<e-mail da cliente>';
   ```
4. Storage > bucket `logos` > criar pasta com esse id > subir `logo.png` com o nome `logo.png`.
5. Ligar a logo à loja (trocar `<ID>` pelo id do passo 3):
   ```sql
   update public.lojas set logo_path = '<ID>/logo.png' where id = '<ID>';
   ```

## Passo 7 · Guardar e versionar

- Repositório `gestao-pet`: copiar `sql-separado/*` para `sql/` e `supabase/functions/contrato/` para o mesmo caminho. Commit.
- **Não** subir a pasta `NAO-VERSIONAR` (o repositório é público).
- Vault: `decisao-multitenant-contratos.md` em `50-decisoes`, `modelos-contrato-emmapet-revisao.md` na pasta do EmmaPet.

---

## Pendências que não dependem do Supabase

- [CONFIRMAR] Advogado revisar os 6 modelos (principalmente diária por atraso, limites de responsabilidade, LGPD).
- [CONFIRMAR] Termo de saúde/veterinário: precisa ser do veterinário responsável.
- [CONFIRMAR] Gisele tem CNPJ? Hoje entra o CPF dela no campo da contratada.
- Próxima rodada de código: painel ligado ao Supabase (login + dados), telas de contrato e página pública do contrato.
