// EmmaPet · PDF do contrato assinado + termo de aceite eletrônico.
// Recebe a biblioteca pdf-lib por parâmetro (Deno usa npm:pdf-lib; o teste local usa o pacote do Node).

export type DadosPdf = {
  id: string;
  corpo_assinado: string;
  hash_sha256: string;
  aceite_em: string;
  aceite_nome: string;
  aceite_cpf: string;
  aceite_ip: string | null;
  aceite_user_agent: string | null;
  enviado_em: string | null;
  enviado_por_nome: string | null;
  razao_social: string | null;
  nome_fantasia: string | null;
  nome: string;
  documento: string | null;
  logo?: { bytes: Uint8Array; tipo: "png" | "jpg" } | null;
};

const A4: [number, number] = [595.28, 841.89];
const M = 56;               // margem
const LARG = A4[0] - 2 * M;
const COR_TEXTO = [0.12, 0.10, 0.09];
const COR_APOIO = [0.42, 0.36, 0.32];

// Helvetica padrão só codifica WinAnsi: troca ou remove o resto (emoji etc.).
const WIN = "€‚ƒ„…†‡ˆ‰Š‹ŒŽ‘’“”•–—˜™š›œžŸ";
function limpar(t: string): string {
  return (t ?? "")
    .replace(/\r/g, "")
    .replace(/\t/g, "    ")
    .replace(/[\u2010-\u2012]/g, "-")
    .replace(/[\u00A0\u2007\u202F]/g, " ")
    .split("")
    .filter((ch) => { const c = ch.charCodeAt(0); return ch === "\n" || (c >= 32 && c < 127) || (c >= 160 && c <= 255) || WIN.includes(ch); })
    .join("");
}

const fmtData = (iso: string | null, comSegundos = false) => {
  if (!iso) return "";
  const d = new Date(iso);
  const f = new Intl.DateTimeFormat("pt-BR", {
    timeZone: "America/Sao_Paulo", day: "2-digit", month: "2-digit", year: "numeric",
    hour: "2-digit", minute: "2-digit", ...(comSegundos ? { second: "2-digit" } : {}),
  }).formatToParts(d);
  const p = (t: string) => f.find((x) => x.type === t)?.value ?? "";
  return `${p("day")}/${p("month")}/${p("year")} às ${p("hour")}:${p("minute")}${comSegundos ? ":" + p("second") : ""}`;
};
const fmtCpf = (c: string) => c.replace(/^(\d{3})(\d{3})(\d{3})(\d{2})$/, "$1.$2.$3-$4");

// deno-lint-ignore no-explicit-any
export async function montarPdf(PDFLib: any, d: DadosPdf): Promise<Uint8Array> {
  const { PDFDocument, StandardFonts, rgb } = PDFLib;
  const doc = await PDFDocument.create();
  const fonte = await doc.embedFont(StandardFonts.Helvetica);
  const negrito = await doc.embedFont(StandardFonts.HelveticaBold);
  const loja = d.nome_fantasia || d.nome;
  const idCurto = d.id.slice(0, 8).toUpperCase();

  doc.setTitle(limpar(`Contrato ${idCurto} · ${loja}`));
  doc.setAuthor(limpar(loja));
  doc.setSubject("Contrato com termo de aceite eletrônico");
  doc.setProducer("EmmaPet");
  doc.setCreator("EmmaPet");
  doc.setCreationDate(new Date(d.aceite_em));
  doc.setModificationDate(new Date(d.aceite_em));

  // deno-lint-ignore no-explicit-any
  let logo: any = null;
  if (d.logo) {
    try { logo = d.logo.tipo === "png" ? await doc.embedPng(d.logo.bytes) : await doc.embedJpg(d.logo.bytes); }
    catch { logo = null; }
  }

  // deno-lint-ignore no-explicit-any
  let pag: any; let y = 0;
  const novaPagina = () => { pag = doc.addPage(A4); y = A4[1] - M; };
  const cabe = (h: number) => { if (y - h < M + 30) novaPagina(); };

  // deno-lint-ignore no-explicit-any
  const quebrar = (texto: string, f: any, tam: number, largura: number): string[] => {
    const linhas: string[] = [];
    for (const par of texto.split("\n")) {
      if (par.trim() === "") { linhas.push(""); continue; }
      let atual = "";
      for (const palavra of par.split(/ +/)) {
        const teste = atual ? atual + " " + palavra : palavra;
        if (f.widthOfTextAtSize(teste, tam) <= largura) { atual = teste; continue; }
        if (atual) linhas.push(atual);
        // palavra maior que a linha (ex.: hash, user agent): corta no caractere
        let resto = palavra;
        while (f.widthOfTextAtSize(resto, tam) > largura) {
          let n = resto.length;
          while (n > 1 && f.widthOfTextAtSize(resto.slice(0, n), tam) > largura) n--;
          linhas.push(resto.slice(0, n)); resto = resto.slice(n);
        }
        atual = resto;
      }
      linhas.push(atual);
    }
    return linhas;
  };

  // deno-lint-ignore no-explicit-any
  const escrever = (texto: string, o: { f?: any; tam?: number; cor?: number[]; recuo?: number; entre?: number } = {}) => {
    const f = o.f ?? fonte, tam = o.tam ?? 10.5, cor = o.cor ?? COR_TEXTO, recuo = o.recuo ?? 0;
    const alt = tam * (o.entre ?? 1.45);
    for (const linha of quebrar(limpar(texto), f, tam, LARG - recuo)) {
      cabe(alt);
      y -= alt;
      if (linha) pag.drawText(linha, { x: M + recuo, y, size: tam, font: f, color: rgb(cor[0], cor[1], cor[2]) });
    }
  };

  // ---------------- página 1: cabeçalho com a marca da loja
  novaPagina();
  if (logo) {
    const lado = 64, s = logo.scale(1), k = lado / Math.max(s.width, s.height);
    pag.drawImage(logo, { x: M, y: y - lado, width: s.width * k, height: s.height * k });
    pag.drawText(limpar(loja), { x: M + lado + 14, y: y - 30, size: 13, font: negrito, color: rgb(...COR_TEXTO) });
    pag.drawText(`Contrato ${idCurto}`, { x: M + lado + 14, y: y - 48, size: 9.5, font: fonte, color: rgb(...COR_APOIO) });
    y -= lado + 18;
  } else {
    escrever(loja, { f: negrito, tam: 13 });
    escrever(`Contrato ${idCurto}`, { tam: 9.5, cor: COR_APOIO });
    y -= 10;
  }
  pag.drawLine({ start: { x: M, y }, end: { x: A4[0] - M, y }, thickness: 0.6, color: rgb(0.85, 0.80, 0.74) });
  y -= 8;

  // ---------------- corpo do contrato
  const linhas = limpar(d.corpo_assinado).split("\n");
  linhas.forEach((l, i) => {
    const t = l.trim();
    if (t === "") { y -= 6; return; }
    if (i === 0) { y -= 6; escrever(t, { f: negrito, tam: 15 }); y -= 4; return; }
    const titulo = /^\d+\.\s/.test(t) || (t === t.toUpperCase() && /[A-ZÀ-Ý]/.test(t) && !t.includes(":") && t.length < 60);
    if (titulo) { y -= 6; escrever(t, { f: negrito, tam: 11 }); return; }
    if (t.startsWith("•")) { escrever(t, { recuo: 10 }); return; }
    escrever(t);
  });

  // ---------------- termo de aceite (página própria)
  novaPagina();
  escrever("TERMO DE ACEITE ELETRÔNICO", { f: negrito, tam: 15 });
  y -= 6;
  escrever(`Este termo faz parte do Contrato ${idCurto} (identificador completo: ${d.id}) e registra como e quando as partes o aceitaram.`, { cor: COR_APOIO });
  y -= 8;

  const item = (rotulo: string, valor: string) => {
    escrever(rotulo, { f: negrito, tam: 9.5, cor: COR_APOIO, entre: 1.3 });
    escrever(valor || "não registrado", { entre: 1.4 });
    y -= 5;
  };
  item("CONTRATADA", [d.razao_social || loja, d.documento ? `CPF/CNPJ ${d.documento}` : "", d.nome_fantasia ? `Nome fantasia: ${d.nome_fantasia}` : ""].filter(Boolean).join("\n"));
  item("CONTRATO EMITIDO E ENVIADO PELA CONTRATADA", `${d.enviado_por_nome ? d.enviado_por_nome + ", em " : ""}${fmtData(d.enviado_em)} (horário de Brasília)`);
  item("CONTRATANTE", `${d.aceite_nome}\nCPF ${fmtCpf(d.aceite_cpf)} (conferido no acesso ao contrato)`);
  item("ACEITE DO CONTRATANTE", `${fmtData(d.aceite_em, true)} (horário de Brasília)`);
  item("ENDEREÇO IP DO ACEITE", d.aceite_ip ?? "");
  item("NAVEGADOR E APARELHO", d.aceite_user_agent ?? "");
  item("CÓDIGO DE VERIFICAÇÃO (SHA-256 DO CONTRATO ACEITO)", d.hash_sha256);
  y -= 4;
  escrever(
    "O CONTRATANTE leu o contrato acima pelo link enviado pela CONTRATADA, sem necessidade de cadastro ou senha, validou o acesso com o CPF informado pela CONTRATADA, marcou a opção \"Li e concordo com o contrato\" e informou o nome completo. " +
    "A CONTRATADA manifestou sua concordância ao emitir e enviar o contrato. As partes reconhecem este aceite eletrônico como forma válida de assinatura, " +
    "nos termos do art. 10, § 2º, da Medida Provisória nº 2.200-2/2001. Qualquer alteração no texto do contrato muda o código de verificação acima.",
    { tam: 9.5 });

  // ---------------- rodapé em todas as páginas
  const pags = doc.getPages();
  pags.forEach((p: typeof pag, i: number) => {
    const t1 = limpar(`Contrato ${idCurto} · ${loja}`);
    const t2 = `Página ${i + 1} de ${pags.length} · Documento gerado pelo EmmaPet`;
    p.drawText(t1, { x: M, y: 30, size: 8, font: fonte, color: rgb(...COR_APOIO) });
    p.drawText(t2, { x: A4[0] - M - fonte.widthOfTextAtSize(t2, 8), y: 30, size: 8, font: fonte, color: rgb(...COR_APOIO) });
  });

  return await doc.save();
}
