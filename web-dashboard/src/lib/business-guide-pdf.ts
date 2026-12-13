// "Guía de inicio y contrato de servicio": the PDF an approved business
// downloads from Dashboard → Solicitud. Built in the browser with pdf-lib
// (loaded only when someone presses Download). Spanish only: it is for
// businesses in México.
//
// The contract text below is versioned by CONTRACT_VERSION (lib/application.ts).
// Change the version whenever the text changes, so every business's
// acceptance points at the text it accepted.

import { PDFDocument, rgb, type PDFFont, type PDFPage, type RGB } from "pdf-lib";
import fontkit from "@pdf-lib/fontkit";
import { PLANS } from "@/lib/plans";
import { SUPPORT_EMAIL } from "@/lib/legal";

export interface GuideData {
  businessName: string;
  address?: string | null;
  city?: string | null;
  personType?: string | null;
  legalName?: string | null;
  rfc?: string | null;
  regime?: string | null;
  fiscalZip?: string | null;
  fiscalAddress?: string | null;
  repName?: string | null;
  repPosition?: string | null;
  accountEmail?: string | null;
  approvedAt?: string | null;
  signer?: string | null;
  acceptedAt?: string | null;
  version: string;
  site: string;
}

const hex = (h: string): RGB => rgb(parseInt(h.slice(1, 3), 16) / 255, parseInt(h.slice(3, 5), 16) / 255, parseInt(h.slice(5, 7), 16) / 255);
const C = {
  ink: hex("#111215"),
  text: hex("#4B5160"),
  muted: hex("#8A90A0"),
  line: hex("#E8EAF0"),
  blue: hex("#2F6BFF"),
  blueDeep: hex("#1A45B5"),
  tint: hex("#EEF4FF"),
  white: rgb(1, 1, 1),
};

const W = 612; // US Letter
const H = 792;
const M = 56;
const TOP = H - 78; // first line under the running header
const BOTTOM = 70;

type Seg = { t: string; f?: "r" | "s" | "b"; c?: RGB };

const dateEs = (iso?: string | null, withTime = false) => {
  if (!iso) return "";
  const d = new Date(iso);
  const s = d.toLocaleDateString("es-MX", { day: "numeric", month: "long", year: "numeric", timeZone: "America/Mexico_City" });
  if (!withTime) return s;
  const t = d.toLocaleTimeString("es-MX", { hour: "2-digit", minute: "2-digit", timeZone: "America/Mexico_City" });
  return `${s}, ${t} (hora del centro de México)`;
};

class Writer {
  page!: PDFPage;
  y = TOP;
  pages: PDFPage[] = [];

  constructor(
    public doc: PDFDocument,
    public f: { r: PDFFont; s: PDFFont; b: PDFFont },
  ) {}

  font(k: Seg["f"] = "r") {
    return this.f[k];
  }

  newPage() {
    this.page = this.doc.addPage([W, H]);
    this.pages.push(this.page);
    this.y = TOP;
  }

  ensure(h: number) {
    if (this.y - h < BOTTOM) this.newPage();
  }

  /** Word-wraps mixed-font text into lines that fit `width`. */
  layout(segs: Seg[], size: number, width: number) {
    type Word = { t: string; f: PDFFont; c?: RGB; w: number };
    const words: Word[][] = [[]];
    for (const s of segs) {
      const f = this.font(s.f);
      const parts = s.t.split(/(\s+|\n)/);
      for (const p of parts) {
        if (p === "\n") {
          words.push([]);
          continue;
        }
        if (!p) continue;
        if (/^\s+$/.test(p)) {
          words[words.length - 1].push({ t: " ", f, c: s.c, w: f.widthOfTextAtSize(" ", size) });
          continue;
        }
        words[words.length - 1].push({ t: p, f, c: s.c, w: f.widthOfTextAtSize(p, size) });
      }
    }
    const lines: Word[][] = [];
    for (const para of words) {
      let line: Word[] = [];
      let lw = 0;
      for (const w of para) {
        if (w.t === " " && line.length === 0) continue;
        if (w.t !== " " && lw + w.w > width && line.length) {
          while (line.length && line[line.length - 1].t === " ") line.pop();
          lines.push(line);
          line = [];
          lw = 0;
        }
        line.push(w);
        lw += w.w;
      }
      while (line.length && line[line.length - 1].t === " ") line.pop();
      lines.push(line);
    }
    return lines;
  }

  rich(segs: Seg[], o: { size?: number; color?: RGB; x?: number; width?: number; lead?: number; after?: number } = {}) {
    const size = o.size ?? 10.5;
    const x = o.x ?? M;
    const width = o.width ?? W - M - x;
    const lead = o.lead ?? size * 1.5;
    for (const line of this.layout(segs, size, width)) {
      this.ensure(lead);
      let cx = x;
      for (const w of line) {
        if (w.t !== " ") this.page.drawText(w.t, { x: cx, y: this.y - size, size, font: w.f, color: w.c ?? o.color ?? C.text });
        cx += w.w;
      }
      this.y -= lead;
    }
    this.y -= o.after ?? 8;
  }

  p(text: string, o?: Parameters<Writer["rich"]>[1]) {
    this.rich([{ t: text }], o);
  }

  h1(text: string) {
    this.ensure(150); // keep a heading with the text under it
    this.y -= 6;
    this.page.drawRectangle({ x: M, y: this.y - 3, width: 28, height: 3, color: C.blue });
    this.y -= 14;
    this.rich([{ t: text, f: "b", c: C.ink }], { size: 20, lead: 26, after: 10 });
  }

  h2(text: string) {
    this.ensure(50);
    this.y -= 4;
    this.rich([{ t: text, f: "b", c: C.ink }], { size: 13, lead: 18, after: 6 });
  }

  bullets(items: (string | Seg[])[], o: { size?: number } = {}) {
    const size = o.size ?? 10.5;
    for (const it of items) {
      this.ensure(size * 1.5);
      this.page.drawCircle({ x: M + 4, y: this.y - size * 0.62, size: 2, color: C.blue });
      this.rich(typeof it === "string" ? [{ t: it }] : it, { size, x: M + 16, after: 4 });
    }
    this.y -= 4;
  }

  steps(items: (string | Seg[])[]) {
    items.forEach((it, i) => {
      this.ensure(26);
      const cy = this.y - 9;
      this.page.drawCircle({ x: M + 10, y: cy, size: 10, color: C.ink });
      const n = String(i + 1);
      const nw = this.f.b.widthOfTextAtSize(n, 10);
      this.page.drawText(n, { x: M + 10 - nw / 2, y: cy - 3.6, size: 10, font: this.f.b, color: C.white });
      this.rich(typeof it === "string" ? [{ t: it }] : it, { x: M + 30, after: 7 });
    });
    this.y -= 2;
  }

  /** Tinted box with a bold title and bullet lines; moves to a new page if it doesn't fit. */
  box(title: string, lines: string[]) {
    const size = 10;
    const innerX = M + 18;
    const innerW = W - 2 * M - 36;
    const textLines = lines.map((l) => this.layout([{ t: l }], size, innerW - 14).length);
    const h = 18 + 18 + textLines.reduce((a, n) => a + n * 15 + 3, 0) + 12;
    this.ensure(h + 8);
    const top = this.y;
    this.page.drawRectangle({ x: M, y: top - h, width: W - 2 * M, height: h, color: C.tint, borderColor: C.tint });
    this.page.drawRectangle({ x: M, y: top - h, width: 3, height: h, color: C.blue });
    this.y = top - 16;
    this.rich([{ t: title, f: "b", c: C.blueDeep }], { size: 11, x: innerX, width: innerW, lead: 16, after: 4 });
    for (const l of lines) {
      this.page.drawCircle({ x: innerX + 3, y: this.y - size * 0.62, size: 1.8, color: C.blueDeep });
      this.rich([{ t: l }], { size, x: innerX + 13, width: innerW - 14, lead: 15, after: 3 });
    }
    this.y = top - h - 14;
  }

  /** Two-column key/value table. */
  table(rows: [string, string][], o: { keyWidth?: number } = {}) {
    const kw = o.keyWidth ?? 150;
    const size = 10;
    for (const [k, v] of rows) {
      const vl = this.layout([{ t: v || "—" }], size, W - 2 * M - kw - 12);
      const h = Math.max(1, vl.length) * 15 + 10;
      this.ensure(h);
      const top = this.y;
      this.page.drawLine({ start: { x: M, y: top }, end: { x: W - M, y: top }, thickness: 0.6, color: C.line });
      this.page.drawText(k, { x: M, y: top - 5 - size, size, font: this.f.s, color: C.muted });
      this.y = top - 5;
      this.rich([{ t: v || "—", c: C.ink }], { size, x: M + kw, width: W - 2 * M - kw - 12, lead: 15, after: 0 });
      this.y = top - h;
    }
    this.page.drawLine({ start: { x: M, y: this.y }, end: { x: W - M, y: this.y }, thickness: 0.6, color: C.line });
    this.y -= 14;
  }
}

async function bytes(url: string) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`No se pudo cargar ${url}`);
  return new Uint8Array(await res.arrayBuffer());
}

export async function buildBusinessGuidePdf(d: GuideData): Promise<Uint8Array> {
  const doc = await PDFDocument.create();
  doc.registerFontkit(fontkit);
  const [r, s, b, logo] = await Promise.all([
    bytes("/fonts/pdf/PlusJakartaSans-Regular.ttf"),
    bytes("/fonts/pdf/PlusJakartaSans-SemiBold.ttf"),
    bytes("/fonts/pdf/PlusJakartaSans-Bold.ttf"),
    bytes("/brand/promofy-symbol-white.png"),
  ]);
  const fonts = {
    r: await doc.embedFont(r, { subset: true }),
    s: await doc.embedFont(s, { subset: true }),
    b: await doc.embedFont(b, { subset: true }),
  };
  const mark = await doc.embedPng(logo);
  const site = d.site.replace(/\/$/, "");
  const siteShort = site.replace(/^https?:\/\//, "");
  const company = d.legalName || d.businessName;
  const isMoral = d.personType === "moral";

  doc.setTitle(`Promofy · Guía de inicio y contrato · ${d.businessName}`);
  doc.setAuthor("Promofy");
  doc.setSubject("Guía de inicio y contrato de prestación de servicios para negocios");
  doc.setLanguage("es-MX");
  doc.setCreationDate(new Date());

  const w = new Writer(doc, fonts);

  // ── Cover ─────────────────────────────────────────────────────────────
  w.newPage();
  const cover = w.page;
  cover.drawRectangle({ x: 0, y: H - 330, width: W, height: 330, color: C.blue });
  cover.drawImage(mark, { x: M, y: H - 112, width: 44, height: 44 });
  cover.drawText("Promofy", { x: M + 54, y: H - 98, size: 22, font: fonts.b, color: C.white });
  cover.drawText("PARA NEGOCIOS", { x: M, y: H - 170, size: 10, font: fonts.s, color: C.white, opacity: 0.8 });
  cover.drawText("Guía de inicio", { x: M, y: H - 210, size: 34, font: fonts.b, color: C.white });
  cover.drawText("y contrato de servicio", { x: M, y: H - 250, size: 34, font: fonts.b, color: C.white });
  cover.drawText("Todo lo que necesitas para publicar ofertas y validar cupones.", {
    x: M, y: H - 300, size: 11.5, font: fonts.r, color: C.white, opacity: 0.9,
  });

  w.y = H - 380;
  w.rich([{ t: d.businessName, f: "b", c: C.ink }], { size: 22, lead: 28, after: 4 });
  if (d.address || d.city) w.p([d.address, d.city].filter(Boolean).join(", "), { size: 11, color: C.muted, after: 18 });
  w.table([
    ["Razón social / nombre", company],
    ["RFC", d.rfc ?? ""],
    ["Régimen fiscal", d.regime ?? ""],
    [isMoral ? "Representante legal" : "Titular", [d.repName, d.repPosition].filter(Boolean).join(" · ")],
    ["Cuenta de acceso", d.accountEmail ?? ""],
    ["Aprobado el", dateEs(d.approvedAt)],
    ["Contrato", d.acceptedAt ? `Versión ${d.version} · aceptado el ${dateEs(d.acceptedAt)}` : `Versión ${d.version} · pendiente de aceptar`],
  ]);
  w.y -= 6;
  w.rich([{ t: "¿Dudas? ", f: "s", c: C.ink }, { t: `Escríbenos a ${SUPPORT_EMAIL} o, en la app, entra a Perfil → Ayuda y soporte.` }], { size: 10 });
  cover.drawText(siteShort, { x: M, y: 42, size: 9, font: fonts.s, color: C.muted });

  // ── 1. Welcome ────────────────────────────────────────────────────────
  w.newPage();
  w.h1("Bienvenido a Promofy");
  w.p(
    `Promofy avisa de tus ofertas a las personas que están cerca de ${d.businessName}. Ellas guardan el cupón en la app, llegan a tu negocio, te enseñan el código y tú lo validas en segundos. Tú decides qué ofreces, cuándo y a cuántas personas.`,
  );
  w.h2("Así funciona");
  w.steps([
    [{ t: "Publicas una promoción ", f: "s", c: C.ink }, { t: "en tu panel o en la app: descuento, 2x1, 3x2, producto gratis o regalo de cumpleaños." }],
    [{ t: "Avisamos a la gente cerca ", f: "s", c: C.ink }, { t: "con una notificación, según el alcance de tu plan." }],
    [{ t: "El cliente toma su cupón ", f: "s", c: C.ink }, { t: "en la app: un código QR y un código de letras y números, únicos para esa persona." }],
    [{ t: "Lo validas en tu negocio ", f: "s", c: C.ink }, { t: "y aplicas la oferta. Cada cupón sirve una sola vez." }],
  ]);

  w.h1("Cómo entrar");
  w.steps([
    [{ t: "En la computadora: ", f: "s", c: C.ink }, { t: `entra a ${siteShort} y toca «Entrar».` }],
    [{ t: "En el celular: ", f: "s", c: C.ink }, { t: "descarga la app Promofy (Android o iPhone) y entra con la misma cuenta." }],
    [{ t: "Usa tu correo ", f: "s", c: C.ink }, { t: `${d.accountEmail ? `(${d.accountEmail}) ` : ""}y la contraseña que elegiste al registrarte. Si no la recuerdas, toca «¿Olvidaste tu contraseña?» y te mandamos un código.` }],
    [{ t: "Si tienes varias sucursales, ", f: "s", c: C.ink }, { t: "cámbiate de una a otra desde el selector de tiendas, arriba a la derecha del panel." }],
  ]);
  w.box("Cuida tu cuenta", [
    "No compartas tu contraseña. Si tu personal valida cupones, que lo haga desde la app con tu cuenta en un celular del negocio.",
    "Promofy nunca te pedirá tu contraseña por correo, teléfono o WhatsApp.",
  ]);

  // ── 2. QR ─────────────────────────────────────────────────────────────
  w.h1("Cómo validar un cupón (QR)");
  w.p("Hazlo antes de cobrar, para aplicar la oferta en el ticket.");
  w.h2("Con la app (recomendado)");
  w.steps([
    "Pide al cliente que abra su cupón en la app Promofy: verás un código QR grande y, debajo, su código.",
    [{ t: "Abre la app y toca " }, { t: "Escanear", f: "s", c: C.ink }, { t: ". Apunta la cámara al QR; se lee solo." }],
    "Revisa la tarjeta que aparece: nombre y foto del cliente, la oferta y su vigencia.",
    [{ t: "Toca " }, { t: "Validar", f: "s", c: C.ink }, { t: ". Verás «Promoción aplicada» en verde: aplica la oferta. El cliente también ve en su celular que el cupón ya se usó." }],
  ]);
  w.h2("Desde la computadora");
  w.steps([
    [{ t: "En el panel, entra a " }, { t: "Validar código", f: "s", c: C.ink }, { t: " (el icono de QR, arriba a la derecha)." }],
    "Escribe el código que aparece debajo del QR del cliente (por ejemplo 7F3A9C21) y presiona Validar.",
    "Revisa los datos y aplica la oferta en cuanto veas «Promoción aplicada».",
  ]);
  w.box("Qué revisar antes de aplicar", [
    "Que el cupón sea de tu negocio y de esta sucursal: si no, el sistema lo rechaza.",
    "Que esté vigente: fecha, días y horario de la promoción.",
    "Que el nombre y la foto coincidan con quien lo presenta.",
    "Cupón de cumpleaños: verás la fecha de cumpleaños del cliente; puedes pedir una identificación para confirmarla.",
    "Si sale «Ya usado» o «Vencido», no apliques la oferta. Cada cupón sirve una sola vez.",
  ]);

  // ── 3. Promotions ─────────────────────────────────────────────────────
  w.h1("Publica tu primera promoción");
  w.steps([
    [{ t: "En el panel, entra a " }, { t: "Promociones → Nueva promoción", f: "s", c: C.ink }, { t: ", o desde " }, { t: "Menú y precios", f: "s", c: C.ink }, { t: " toca «Promoción» junto a un producto." }],
    "Elige el tipo: % de descuento, $ de descuento, 2x1, 3x2, producto gratis o cumpleaños.",
    "Pon un título claro, una foto real del producto, el precio normal y las condiciones (días, horario, piezas disponibles).",
    "Publica. La gente cerca recibe el aviso y la ve en el mapa y en sus ofertas.",
  ]);
  w.box("Consejos que funcionan", [
    "Sube tu menú (foto, PDF o Excel) en «Menú y precios»: así creas promociones en dos toques.",
    "Ofertas concretas venden más: «2x1 en tacos al pastor de 1 a 4 pm» mejor que «descuentos».",
    "Usa fotos tuyas, con buena luz. Evita fotos de internet.",
    "Respeta siempre los cupones vigentes, aunque se agote la promoción en el panel.",
    "Revisa «Estadísticas» para ver cuántas personas vieron, guardaron y usaron tu oferta.",
  ]);

  // ── 4. Plans ──────────────────────────────────────────────────────────
  w.h1("Planes");
  w.p("Cada plan define hasta dónde llegan tus avisos y cuántas promociones puedes tener activas a la vez. Cambia de plan cuando quieras en «Suscripción».");
  w.table(
    PLANS.map((pl) => [
      pl.tier === "free" ? "Local · gratis" : `${({ premium: "Zona", gold: "Ciudad", state: "Estado" } as Record<string, string>)[pl.tier] ?? pl.name} · $${pl.price} USD/mes`,
      `${({ free: "2 km alrededor de tu negocio", premium: "5 km alrededor de tu negocio", gold: "Toda tu ciudad", state: "Todo tu estado" } as Record<string, string>)[pl.tier] ?? pl.reach} · ${Number.isFinite(pl.maxLive) ? `${pl.maxLive} promoción${pl.maxLive === 1 ? "" : "es"} activa${pl.maxLive === 1 ? "" : "s"}` : "promociones ilimitadas"}`,
    ]),
    { keyWidth: 170 },
  );
  w.p("Los precios vigentes y las promociones de lanzamiento están siempre en tu panel. Los pagos se hacen con tarjeta a través de Stripe.", { size: 9.5, color: C.muted });


  // ── 5. Contract ───────────────────────────────────────────────────────
  w.newPage();
  w.h1("Contrato de prestación de servicios");
  w.p(`Versión ${d.version}`, { size: 9.5, color: C.muted, after: 10 });
  w.rich(
    [
      { t: "Contrato que celebran, por una parte, " },
      { t: "Promofy", f: "s", c: C.ink },
      { t: " («el Proveedor»), plataforma disponible en " + siteShort + " y en las apps Promofy, y por la otra " },
      { t: company, f: "s", c: C.ink },
      { t: d.rfc ? `, con RFC ${d.rfc}` : "" },
      { t: d.fiscalAddress ? `, con domicilio fiscal en ${d.fiscalAddress}${d.fiscalZip ? `, C.P. ${d.fiscalZip}` : ""}` : d.fiscalZip ? `, con código postal fiscal ${d.fiscalZip}` : "" },
      { t: d.repName ? `, ${isMoral ? "representada por" : "por su propio derecho,"} ${d.repName}${isMoral && d.repPosition ? `, ${d.repPosition}` : ""}` : "" },
      { t: ` («el Negocio»), respecto del establecimiento «${d.businessName}» y de los demás que registre en la plataforma, al tenor de las siguientes cláusulas:` },
    ],
    { after: 12 },
  );

  const clauses: [string, string][] = [
    ["Objeto.", "El Proveedor da al Negocio acceso a la plataforma Promofy (panel web y apps) para publicar promociones, avisar de ellas a clientes cercanos y validar los cupones que esos clientes presenten. El Proveedor actúa como intermediario tecnológico y no es parte de las ventas entre el Negocio y sus clientes."],
    ["Información del Negocio.", "El Negocio declara que la información y los documentos que entregó en su solicitud (Constancia de Situación Fiscal, identificación, comprobante de domicilio y, en su caso, acta constitutiva y poderes) son verdaderos y vigentes, y se obliga a mantenerlos actualizados. El Proveedor puede verificarlos y suspender la cuenta si resultan falsos o incompletos."],
    ["Promociones.", "El Negocio es el único responsable del contenido, precios, existencias y condiciones de sus promociones; debe describirlas de forma clara y veraz, con precios en moneda nacional e impuestos incluidos, conforme a la Ley Federal de Protección al Consumidor y demás normas aplicables. No publicará productos o servicios ilícitos, ni ofrecerá bebidas alcohólicas o tabaco a menores de edad. El Proveedor puede pausar o retirar promociones que incumplan este contrato o reciban reportes fundados."],
    ["Cupones.", "Cada cupón tiene un código y un QR únicos y sirve una sola vez. El Negocio se obliga a honrar todo cupón válido que se presente dentro de su vigencia, y a capacitar a su personal para validarlo en la app o en el panel antes de cobrar. En los cupones de cumpleaños, el Negocio puede pedir una identificación para confirmar la fecha."],
    ["Planes y pagos.", "El plan Local es gratuito. Los planes de pago se cobran por adelantado cada mes, con tarjeta a través de Stripe, al precio mostrado en el panel al contratarlos, y se renuevan automáticamente. El Negocio puede cambiar o cancelar su plan en cualquier momento desde el panel; la cancelación surte efecto al terminar el periodo ya pagado y no da lugar a reembolsos de periodos parciales, salvo cobros indebidos. El Proveedor avisará con al menos 30 días cualquier cambio de precio. Las facturas se emitirán con los datos fiscales registrados, a solicitud del Negocio."],
    ["Datos personales.", "Al validar un cupón, el Negocio recibe el nombre y la foto del cliente y, en cupones de cumpleaños, el día y mes de su cumpleaños. El Negocio usará esos datos solo para validar el cupón, no los copiará, venderá ni usará para otros fines, y los tratará conforme a la Ley Federal de Protección de Datos Personales en Posesión de los Particulares. El Proveedor trata los datos de los usuarios según su Aviso de Privacidad, publicado en " + siteShort + "/privacidad."],
    ["Marcas y contenido.", "El Negocio conserva la titularidad de sus marcas, logotipos, fotos y textos, y concede al Proveedor una licencia gratuita, no exclusiva y por la vigencia de este contrato para mostrarlos en la plataforma y en la difusión de Promofy. El Negocio garantiza que tiene derecho a usar ese material."],
    ["Obligaciones del Proveedor.", "El Proveedor mantendrá la plataforma disponible de forma razonable, dará soporte por correo y avisará de los cambios relevantes. No garantiza un número mínimo de notificaciones, visitas, clientes ni ventas."],
    ["Responsabilidad.", "Cada parte responde de sus propios actos. El Negocio responderá frente a los clientes por sus productos, servicios y promociones, y sacará en paz y a salvo al Proveedor de reclamaciones derivadas de ellos. La responsabilidad total del Proveedor se limita a lo pagado por el Negocio en los tres meses anteriores al hecho que la origine, salvo dolo o negligencia grave."],
    ["Vigencia y terminación.", "Este contrato inicia al aceptarlo y es por tiempo indefinido. El Negocio puede terminarlo cuando quiera cancelando su plan y eliminando su cuenta. El Proveedor puede suspender o terminar el servicio por incumplimiento, información falsa, fraude o reportes graves, avisando por correo salvo que la urgencia del caso no lo permita."],
    ["Cambios al contrato.", "El Proveedor puede modificar este contrato avisando con 30 días de anticipación por correo o en el panel. Si el Negocio no está de acuerdo, puede terminarlo antes de que el cambio entre en vigor; si sigue usando la plataforma, se entiende que lo acepta."],
    ["Avisos.", `Las comunicaciones se harán por correo electrónico: al Negocio, a la dirección de su cuenta; al Proveedor, a ${SUPPORT_EMAIL}.`],
    ["Aceptación electrónica.", "Las partes reconocen que la aceptación de este contrato en el panel de Promofy, escribiendo el nombre completo de quien acepta y confirmando la casilla correspondiente, expresa su consentimiento y tiene la misma validez que la firma autógrafa, conforme a los artículos 1803 y 1834 bis del Código Civil Federal y 89 y siguientes del Código de Comercio."],
    ["Ley aplicable y jurisdicción.", "Este contrato se rige por las leyes federales de los Estados Unidos Mexicanos. Para su interpretación y cumplimiento, las partes se someten a los tribunales competentes de la Ciudad de México, renunciando a cualquier otro fuero que pudiera corresponderles."],
  ];
  const roman = ["PRIMERA", "SEGUNDA", "TERCERA", "CUARTA", "QUINTA", "SEXTA", "SÉPTIMA", "OCTAVA", "NOVENA", "DÉCIMA", "DÉCIMA PRIMERA", "DÉCIMA SEGUNDA", "DÉCIMA TERCERA", "DÉCIMA CUARTA"];
  clauses.forEach(([title, body], i) => {
    w.rich(
      [
        { t: `${roman[i]}. `, f: "b", c: C.blueDeep },
        { t: title + " ", f: "s", c: C.ink },
        { t: body },
      ],
      { size: 10, lead: 14.5, after: 8 },
    );
  });

  // Acceptance
  const boxH = 120;
  w.ensure(boxH + 12);
  w.y -= 6;
  const top = w.y;
  w.page.drawRectangle({ x: M, y: top - boxH, width: W - 2 * M, height: boxH, borderColor: d.acceptedAt ? C.blue : C.line, borderWidth: 1.2, color: d.acceptedAt ? C.tint : C.white });
  w.y = top - 18;
  if (d.acceptedAt) {
    w.rich([{ t: "Aceptado electrónicamente", f: "b", c: C.blueDeep }], { size: 12, x: M + 18, lead: 18, after: 4 });
    w.rich([{ t: "Por el Negocio: ", f: "s", c: C.ink }, { t: `${d.signer ?? ""}${d.repPosition && isMoral ? `, ${d.repPosition}` : ""}, en nombre de ${company}` }], { size: 10, x: M + 18, width: W - 2 * M - 36, lead: 15, after: 2 });
    w.rich([{ t: "Fecha: ", f: "s", c: C.ink }, { t: dateEs(d.acceptedAt, true) }], { size: 10, x: M + 18, lead: 15, after: 2 });
    w.rich([{ t: "Medio: ", f: "s", c: C.ink }, { t: `panel de Promofy, con la cuenta ${d.accountEmail ?? ""} · versión ${d.version}` }], { size: 10, x: M + 18, width: W - 2 * M - 36, lead: 15, after: 2 });
  } else {
    w.rich([{ t: "Pendiente de aceptar", f: "b", c: C.ink }], { size: 12, x: M + 18, lead: 18, after: 4 });
    w.rich([{ t: `Para activar tu negocio, entra a ${siteShort}/dashboard/solicitud, escribe tu nombre completo y acepta el contrato. Al hacerlo, descarga de nuevo este PDF: aquí aparecerá tu aceptación.` }], { size: 10, x: M + 18, width: W - 2 * M - 36, lead: 15 });
  }
  w.y = top - boxH - 10;

  // ── Running header and footer ─────────────────────────────────────────
  const total = w.pages.length;
  w.pages.forEach((pg, i) => {
    if (i > 0) {
      pg.drawText("Promofy · Guía de inicio y contrato", { x: M, y: H - 40, size: 8.5, font: fonts.s, color: C.muted });
      const name = d.businessName.length > 48 ? d.businessName.slice(0, 47) + "…" : d.businessName;
      const nw = fonts.r.widthOfTextAtSize(name, 8.5);
      pg.drawText(name, { x: W - M - nw, y: H - 40, size: 8.5, font: fonts.r, color: C.muted });
      pg.drawLine({ start: { x: M, y: H - 50 }, end: { x: W - M, y: H - 50 }, thickness: 0.6, color: C.line });
    }
    const label = `Página ${i + 1} de ${total}`;
    const lw = fonts.r.widthOfTextAtSize(label, 8.5);
    pg.drawText(label, { x: W - M - lw, y: 42, size: 8.5, font: fonts.r, color: C.muted });
    if (i > 0) pg.drawText(`Contrato versión ${d.version}`, { x: M, y: 42, size: 8.5, font: fonts.r, color: C.muted });
  });

  return doc.save();
}

/** Builds the PDF and starts the download. */
export async function downloadBusinessGuide(d: GuideData) {
  const pdf = await buildBusinessGuidePdf(d);
  const blob = new Blob([pdf as BlobPart], { type: "application/pdf" });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  const slug = d.businessName.normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/[^A-Za-z0-9]+/g, "-").replace(/^-|-$/g, "").slice(0, 40) || "negocio";
  a.href = url;
  a.download = `Promofy-guia-y-contrato-${slug}.pdf`;
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 10_000);
}
