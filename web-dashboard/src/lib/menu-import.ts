/**
 * Turns an uploaded menu into rows the owner can check before saving:
 *   - photo of the menu (jpg, png, webp…) → text recognition in the browser
 *   - PDF → its text, or text recognition when it is a scanned PDF
 *   - Excel (.xlsx) or CSV → columns (section, name, price, description)
 *   - plain text → one item per line
 * Nothing is sent to a server: the file is read on the owner's computer.
 */

export interface ImportedRow {
  section: string | null;
  name: string;
  price: number | null;
  description: string | null;
}

export type Progress = (key: string, ratio: number | null, vars?: Record<string, string | number>) => void;

const MAX_PDF_PAGES = 8;
const PRICE_RE = /^\$?\s*(\d{1,6}(?:[.,]\d{1,2})?)\s*(?:€|eur|mxn|pesos?)?$/i;

function cleanLine(s: string): string {
  const line = s
    .replace(/[|_•·]{1,}/g, " ")
    .replace(/\.{2,}|…+|-{3,}/g, " ")
    .replace(/\s+/g, " ")
    .trim();
  // Spaced-out titles ("B E B I D A S") come back one letter at a time.
  const tokens = line.split(" ");
  if (tokens.length >= 4 && tokens.filter((t) => t.length === 1).length / tokens.length >= 0.75) return tokens.join("");
  return line;
}

function toNumber(s: string): number | null {
  const n = Number(s.replace(",", "."));
  return Number.isFinite(n) && n >= 0 && n < 1_000_000 ? n : null;
}

function niceCase(s: string): string {
  if (s !== s.toUpperCase()) return s;
  const lower = s.toLowerCase();
  return lower.charAt(0).toUpperCase() + lower.slice(1);
}

/** "Tacos al pastor ... $25" → name + price; a line without a price keeps price null. */
export function splitNamePrice(line: string): { name: string; price: number | null } | null {
  const text = cleanLine(line);
  if (!text) return null;
  const m = text.match(/^(.*?)[\s:\-–—]*\$?\s*(\d{1,6}(?:[.,]\d{1,2})?)\s*(?:€|eur|mxn|pesos?)?$/i);
  if (m && /[a-záéíóúñü]{2}/i.test(m[1])) {
    return { name: m[1].trim().slice(0, 120), price: toNumber(m[2]) };
  }
  return { name: text.slice(0, 120), price: null };
}

function looksLikeSection(line: string): boolean {
  if (line.endsWith(":")) return true;
  if (line.length > 32 || /\d/.test(line)) return false;
  const words = line.split(" ");
  if (words.length > 4) return false;
  const letters = line.replace(/[^a-záéíóúñü]/gi, "");
  return letters.length >= 3 && line === line.toUpperCase();
}

/** Menu text (from a photo, a PDF or a paste) → rows. */
export function parseMenuText(text: string): ImportedRow[] {
  const out: ImportedRow[] = [];
  let section: string | null = null;

  for (const raw of text.split(/\r?\n/)) {
    let line = cleanLine(raw);
    if (!line || !/[a-z0-9]/i.test(line)) continue;

    // A price alone on its line belongs to the item just above it.
    const lone = line.match(PRICE_RE);
    if (lone) {
      const last = out[out.length - 1];
      if (last && last.price === null) last.price = toNumber(lone[1]);
      continue;
    }

    if (looksLikeSection(line)) {
      section = niceCase(line.replace(/:$/, "").trim()).slice(0, 60) || null;
      continue;
    }

    // Two columns read as one line: "Taco al pastor $25 Agua fresca $30".
    if ((line.match(/\$\s?\d/g) ?? []).length >= 2) {
      const parts = line.match(/[^$]+\$\s?\d{1,6}(?:[.,]\d{1,2})?/g) ?? [];
      for (const part of parts) {
        const p = splitNamePrice(part);
        if (p && p.name.length >= 2) out.push({ section, name: niceCase(p.name), price: p.price, description: null });
      }
      continue;
    }

    const p = splitNamePrice(line);
    if (!p || p.name.replace(/[^a-záéíóúñü]/gi, "").length < 2) continue;

    const last = out[out.length - 1];
    const descriptionLike = p.price === null && last && (/^[a-záéíóúñü(]/.test(line) || line.length > 40);
    if (descriptionLike) {
      last.description = ((last.description ? last.description + " " : "") + line).slice(0, 500);
      continue;
    }
    line = p.name;
    out.push({ section, name: niceCase(line), price: p.price, description: null });
  }
  return out.slice(0, 300);
}

// ── Spreadsheets ────────────────────────────────────────────────────────────

const HEAD = {
  section: /^(secci[oó]n|section|categor[ií]a|category|tipo)$/i,
  name: /^(nombre|name|producto|product|platillo|plato|art[ií]culo|item|servicio|service)$/i,
  price: /^(precio|price|costo|importe|pvp)$/i,
  description: /^(descripci[oó]n|description|detalle|detalles|notes?)$/i,
};

type Cell = string | number | boolean | Date | null;

export function rowsFromTable(table: Cell[][]): ImportedRow[] {
  const rows = table.filter((r) => r.some((c) => c !== null && String(c).trim() !== ""));
  if (!rows.length) return [];

  const header = rows[0].map((c) => String(c ?? "").trim());
  let col = {
    section: header.findIndex((h) => HEAD.section.test(h)),
    name: header.findIndex((h) => HEAD.name.test(h)),
    price: header.findIndex((h) => HEAD.price.test(h)),
    description: header.findIndex((h) => HEAD.description.test(h)),
  };
  let body = rows;
  if (col.name >= 0) {
    body = rows.slice(1);
  } else {
    // No header: guess from the first row ("name, price" or "section, name, price").
    const first = rows[0];
    const numIdx = first.findIndex((c) => typeof c === "number" || (typeof c === "string" && PRICE_RE.test(c.trim())));
    if (first.length >= 3 && numIdx === 2) col = { section: 0, name: 1, price: 2, description: first.length > 3 ? 3 : -1 };
    else col = { section: -1, name: 0, price: numIdx >= 0 ? numIdx : 1, description: -1 };
  }

  const out: ImportedRow[] = [];
  for (const r of body) {
    const name = String(r[col.name] ?? "").trim();
    if (!name) continue;
    const rawPrice = col.price >= 0 ? r[col.price] : null;
    const price =
      typeof rawPrice === "number" ? rawPrice : typeof rawPrice === "string" ? toNumber(rawPrice.replace(/[^0-9.,]/g, "")) : null;
    out.push({
      section: col.section >= 0 ? String(r[col.section] ?? "").trim().slice(0, 60) || null : null,
      name: name.slice(0, 120),
      price: price !== null && price >= 0 && price < 1_000_000 ? price : null,
      description: col.description >= 0 ? String(r[col.description] ?? "").trim().slice(0, 500) || null : null,
    });
  }
  return out.slice(0, 300);
}

function parseCsv(text: string): Cell[][] {
  const sep = (text.split("\n")[0].match(/;/g)?.length ?? 0) > (text.split("\n")[0].match(/,/g)?.length ?? 0) ? ";" : text.includes("\t") ? "\t" : ",";
  const rows: Cell[][] = [];
  let row: string[] = [];
  let cur = "";
  let quoted = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (quoted) {
      if (ch === '"' && text[i + 1] === '"') {
        cur += '"';
        i++;
      } else if (ch === '"') quoted = false;
      else cur += ch;
    } else if (ch === '"') quoted = true;
    else if (ch === sep) {
      row.push(cur);
      cur = "";
    } else if (ch === "\n" || ch === "\r") {
      if (ch === "\r" && text[i + 1] === "\n") i++;
      row.push(cur);
      rows.push(row);
      row = [];
      cur = "";
    } else cur += ch;
  }
  if (cur || row.length) {
    row.push(cur);
    rows.push(row);
  }
  return rows;
}

// ── Photos and PDFs ─────────────────────────────────────────────────────────

async function ocr(images: (File | HTMLCanvasElement)[], progress: Progress): Promise<string> {
  const { createWorker } = await import("tesseract.js");
  let page = 0;
  const worker = await createWorker(["spa", "eng"], 1, {
    logger: (m: { status: string; progress: number }) => {
      if (m.status === "recognizing text") {
        progress(images.length > 1 ? "Reading page {p} of {n}" : "Reading your menu", (page + m.progress) / images.length, { p: page + 1, n: images.length });
      } else if (m.status.startsWith("loading")) {
        progress("Getting the reader ready", null);
      }
    },
  });
  try {
    const texts: string[] = [];
    for (; page < images.length; page++) {
      const { data } = await worker.recognize(images[page]);
      texts.push(data.text);
    }
    return texts.join("\n");
  } finally {
    await worker.terminate();
  }
}

async function pdfText(file: File, progress: Progress): Promise<string> {
  progress("Opening the PDF", null);
  const pdfjs = await import("pdfjs-dist");
  pdfjs.GlobalWorkerOptions.workerSrc = new URL("pdfjs-dist/build/pdf.worker.min.mjs", import.meta.url).toString();
  const doc = await pdfjs.getDocument({ data: new Uint8Array(await file.arrayBuffer()) }).promise;
  const pages = Math.min(doc.numPages, MAX_PDF_PAGES);

  // Text PDFs: rebuild the lines from the words' positions.
  const lines: string[] = [];
  for (let i = 1; i <= pages; i++) {
    const page = await doc.getPage(i);
    const content = await page.getTextContent();
    const rows = new Map<number, { x: number; w: number; size: number; s: string }[]>();
    for (const it of content.items as { str: string; transform: number[]; width: number }[]) {
      if (!it.str) continue;
      const y = Math.round(it.transform[5] / 3) * 3;
      if (!rows.has(y)) rows.set(y, []);
      rows.get(y)!.push({ x: it.transform[4], w: it.width ?? 0, size: Math.abs(it.transform[0]) || 10, s: it.str });
    }
    Array.from(rows.keys())
      .sort((a, b) => b - a)
      .forEach((y) => {
        // Letters drawn one by one (spaced-out titles) are joined back into words.
        const parts = rows.get(y)!.sort((a, b) => a.x - b.x);
        let line = "";
        let end = -Infinity;
        for (const part of parts) {
          const gap = part.x - end;
          line += line && gap > part.size * 0.6 && !line.endsWith(" ") && !part.s.startsWith(" ") ? " " + part.s : part.s;
          end = part.x + part.w;
        }
        if (line.trim()) lines.push(line);
      });
  }
  const text = lines.join("\n");
  if (text.replace(/\s/g, "").length > 40) return text;

  // Scanned PDF: draw each page and read it like a photo.
  const canvases: HTMLCanvasElement[] = [];
  for (let i = 1; i <= pages; i++) {
    const page = await doc.getPage(i);
    const viewport = page.getViewport({ scale: 2 });
    const canvas = document.createElement("canvas");
    canvas.width = viewport.width;
    canvas.height = viewport.height;
    await page.render({ canvas, viewport }).promise;
    canvases.push(canvas);
  }
  return ocr(canvases, progress);
}

export const ACCEPT = "image/*,.pdf,application/pdf,.xlsx,.csv,.tsv,.txt,text/plain,text/csv";

export async function importMenuFile(file: File, progress: Progress): Promise<ImportedRow[]> {
  const name = file.name.toLowerCase();
  if (file.size > 15 * 1024 * 1024) throw new Error("The file is over 15 MB");

  if (name.endsWith(".xlsx")) {
    progress("Reading the spreadsheet", null);
    const { readSheet } = await import("read-excel-file/browser");
    return rowsFromTable((await readSheet(file)) as Cell[][]);
  }
  if (name.endsWith(".csv") || name.endsWith(".tsv")) {
    return rowsFromTable(parseCsv(await file.text()));
  }
  if (name.endsWith(".txt") || file.type === "text/plain") {
    return parseMenuText(await file.text());
  }
  if (name.endsWith(".pdf") || file.type === "application/pdf") {
    return parseMenuText(await pdfText(file, progress));
  }
  if (file.type.startsWith("image/")) {
    return parseMenuText(await ocr([file], progress));
  }
  throw new Error("Upload a photo, a PDF, an Excel file (.xlsx) or a CSV");
}
