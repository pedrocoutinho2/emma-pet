// EmmaPet · Edge Function "contrato"
// Única porta para o cliente final ASSINAR e BAIXAR o contrato (sem login).
//   POST { acao: "assinar", token, respostas, nome, cpf, concordo }
//   POST { acao: "baixar",  token, cpf }
// O cliente não tem login: valida com token + CPF (5 erros bloqueiam por 30 min).
// Responde { ok, url, arquivo } com link temporário (10 min) do PDF.
//
// Deploy: supabase functions deploy contrato --no-verify-jwt
// (a página pública não tem login; quem protege é o token de 48 caracteres)
// Variável opcional: ORIGENS_PERMITIDAS="https://painel.emmapet.app"

import { createClient } from "npm:@supabase/supabase-js@2";
import * as PDFLib from "npm:pdf-lib@1.17.1";
import { montarPdf } from "./pdf.ts";

const ORIGENS = (Deno.env.get("ORIGENS_PERMITIDAS") ?? "https://painel.emmapet.app")
  .split(",").map((s) => s.trim()).filter(Boolean);

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);

const cors = (origem: string | null) => ({
  "Access-Control-Allow-Origin": origem && ORIGENS.includes(origem) ? origem : ORIGENS[0],
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Vary": "Origin",
});

const hex = (buf: ArrayBuffer) => [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, "0")).join("");
const sha256 = async (dados: Uint8Array | string) =>
  hex(await crypto.subtle.digest("SHA-256", typeof dados === "string" ? new TextEncoder().encode(dados) : dados));

class Erro extends Error { constructor(msg: string, public status = 400) { super(msg); } }

async function garantirPdf(contratoId: string): Promise<{ path: string; arquivo: string }> {
  const { data: c, error } = await admin.from("contratos")
    .select("id, loja_id, status, corpo_assinado, hash_sha256, aceite_em, aceite_nome, aceite_cpf, aceite_ip, aceite_user_agent, enviado_em, enviado_por, pdf_path, dados")
    .eq("id", contratoId).single();
  if (error || !c || c.status !== "assinado") throw new Erro("Contrato não encontrado.", 404);

  const pet = String(c.dados?.pet_nome ?? "").normalize("NFD").replace(/[^\w]+/g, "-").replace(/^-|-$/g, "").toLowerCase();
  const arquivo = `contrato-${pet ? pet + "-" : ""}${c.id.slice(0, 8)}.pdf`;
  if (c.pdf_path) return { path: c.pdf_path, arquivo };

  const { data: l } = await admin.from("lojas")
    .select("nome, nome_fantasia, razao_social, documento, logo_path").eq("id", c.loja_id).single();
  if (!l) throw new Erro("Loja não encontrada.", 404);

  let enviado_por_nome: string | null = null;
  if (c.enviado_por) {
    const { data: m } = await admin.from("membros").select("nome")
      .eq("loja_id", c.loja_id).eq("user_id", c.enviado_por).maybeSingle();
    enviado_por_nome = m?.nome ?? null;
  }

  let logo: { bytes: Uint8Array; tipo: "png" | "jpg" } | null = null;
  if (l.logo_path) {
    const { data: blob } = await admin.storage.from("logos").download(l.logo_path);
    if (blob) {
      const bytes = new Uint8Array(await blob.arrayBuffer());
      const png = bytes[0] === 0x89 && bytes[1] === 0x50;
      const jpg = bytes[0] === 0xff && bytes[1] === 0xd8;
      if (png || jpg) logo = { bytes, tipo: png ? "png" : "jpg" };
    }
  }

  const pdf = await montarPdf(PDFLib, { ...c, ...l, enviado_por_nome, logo });
  const path = `${c.loja_id}/${c.id}.pdf`;
  const up = await admin.storage.from("contratos").upload(path, pdf, { contentType: "application/pdf", upsert: true });
  if (up.error) throw new Erro("Não foi possível salvar o PDF. Tente baixar de novo em instantes.", 500);

  await admin.from("contratos").update({
    pdf_path: path, pdf_sha256: await sha256(pdf), pdf_gerado_em: new Date().toISOString(),
  }).eq("id", c.id);
  return { path, arquivo };
}

Deno.serve(async (req) => {
  const h = cors(req.headers.get("origin"));
  const responder = (corpo: unknown, status = 200) =>
    new Response(JSON.stringify(corpo), { status, headers: { ...h, "Content-Type": "application/json" } });

  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: h });
  if (req.method !== "POST") return responder({ erro: "Método não permitido." }, 405);

  try {
    // deno-lint-ignore no-explicit-any
    const b: any = await req.json().catch(() => ({}));
    const token = String(b.token ?? "");
    if (!/^[0-9a-f]{48}$/.test(token)) throw new Erro("Link inválido ou expirado.", 404);

    let contratoId: string;
    const cpf = String(b.cpf ?? "");
    if (b.acao === "assinar") {
      // confere o CPF antes (conta tentativa errada; dentro da assinatura um erro desfaria a contagem)
      const { data: chk } = await admin.rpc("contrato_publico_abrir", { p_token: token, p_cpf: cpf });
      if (!chk || chk.erro) throw new Erro(chk?.erro ?? "Link inválido ou expirado.", 403);
      const ip = req.headers.get("cf-connecting-ip")
        ?? req.headers.get("x-forwarded-for")?.split(",")[0]?.trim()
        ?? req.headers.get("x-real-ip") ?? null;
      const { data, error } = await admin.rpc("contrato_assinar_servidor", {
        p_token: token,
        p_respostas: b.respostas && typeof b.respostas === "object" ? b.respostas : {},
        p_nome: String(b.nome ?? ""),
        p_cpf: cpf,
        p_concordo: b.concordo === true,
        p_ip: ip,
        p_user_agent: req.headers.get("user-agent"),
      });
      if (error) throw new Erro(error.message, 400);   // mensagens já vêm em português do banco
      contratoId = data as string;
    } else if (b.acao === "baixar") {
      const { data } = await admin.rpc("contrato_baixar_servidor", { p_token: token, p_cpf: cpf });
      if (!data?.contrato_id) throw new Erro(data?.erro ?? "Link inválido ou expirado.", 403);
      contratoId = data.contrato_id;
    } else {
      throw new Erro("Ação inválida.");
    }

    const { path, arquivo } = await garantirPdf(contratoId);
    const { data: s, error: e2 } = await admin.storage.from("contratos").createSignedUrl(path, 600, { download: arquivo });
    if (e2 || !s) throw new Erro("Contrato assinado. O PDF ainda está sendo preparado: tente baixar de novo.", 500);
    return responder({ ok: true, url: s.signedUrl, arquivo });
  } catch (e) {
    const status = e instanceof Erro ? e.status : 500;
    return responder({ erro: e instanceof Erro ? e.message : "Erro inesperado. Tente de novo." }, status);
  }
});
