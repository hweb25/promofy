// Business application (migration 018): what a new business sends before it
// shows up in the app, and the contract it accepts once approved.
// Fiscal fields follow the SAT's Constancia de Situación Fiscal (México).

export type OnboardingStatus = "draft" | "pending" | "changes" | "rejected" | "approved" | "live";

/** Version of the contract text in business-guide-pdf.ts. Change it when the text changes. */
export const CONTRACT_VERSION = "2026-12";

/** Private bucket for the application documents. */
export const DOCS_BUCKET = "business-docs";

export interface BusinessApplication {
  business_id: string;
  owner_id: string;
  person_type: "fisica" | "moral" | null;
  legal_name: string | null;
  rfc: string | null;
  tax_regime: string | null;
  fiscal_zip: string | null;
  fiscal_address: string | null;
  cfdi_use: string | null;
  billing_email: string | null;
  rep_name: string | null;
  rep_position: string | null;
  rep_phone: string | null;
  rep_email: string | null;
  website: string | null;
  instagram: string | null;
  branches: number | null;
  years_open: number | null;
  csf_path: string | null;
  id_path: string | null;
  address_proof_path: string | null;
  deed_path: string | null;
  storefront_path: string | null;
  data_true: boolean;
  submitted_at: string | null;
  reviewed_at: string | null;
  review_note: string | null;
  approved_at: string | null;
  contract_version: string | null;
  contract_signer: string | null;
  contract_accepted_at: string | null;
}

/** The fields the owner fills in (everything else is set by the database). */
export const EDITABLE_FIELDS = [
  "person_type", "legal_name", "rfc", "tax_regime", "fiscal_zip", "fiscal_address", "cfdi_use", "billing_email",
  "rep_name", "rep_position", "rep_phone", "rep_email", "website", "instagram", "branches", "years_open",
  "csf_path", "id_path", "address_proof_path", "deed_path", "storefront_path", "data_true",
] as const;
export type EditableField = (typeof EDITABLE_FIELDS)[number];

export type DocKey = "csf" | "id" | "address_proof" | "deed" | "storefront";
export const DOCS: {
  key: DocKey;
  column: "csf_path" | "id_path" | "address_proof_path" | "deed_path" | "storefront_path";
  label: string;
  hint: string;
  required: (personType: string | null) => boolean;
}[] = [
  {
    key: "csf",
    column: "csf_path",
    label: "Tax status certificate (Constancia de Situación Fiscal)",
    hint: "The PDF from the SAT, issued in the last 3 months.",
    required: () => true,
  },
  {
    key: "id",
    column: "id_path",
    label: "Official ID of the owner or legal representative",
    hint: "INE (both sides) or passport.",
    required: () => true,
  },
  {
    key: "address_proof",
    column: "address_proof_path",
    label: "Proof of address of the business",
    hint: "Electricity, water, phone or internet bill, less than 3 months old.",
    required: () => true,
  },
  {
    key: "deed",
    column: "deed_path",
    label: "Articles of incorporation and power of attorney",
    hint: "Acta constitutiva and the representative's poder notarial (companies only).",
    required: (t) => t === "moral",
  },
  {
    key: "storefront",
    column: "storefront_path",
    label: "Photo of your storefront",
    hint: "Optional. It helps us approve you faster.",
    required: () => false,
  },
];

/** SAT c_RegimenFiscal, the ones a business on Promofy can have. */
export const TAX_REGIMES: { code: string; label: string; for: ("fisica" | "moral")[] }[] = [
  { code: "601", label: "General de Ley Personas Morales", for: ["moral"] },
  { code: "603", label: "Personas Morales con Fines no Lucrativos", for: ["moral"] },
  { code: "612", label: "Personas Físicas con Actividades Empresariales y Profesionales", for: ["fisica"] },
  { code: "626", label: "Régimen Simplificado de Confianza (RESICO)", for: ["fisica", "moral"] },
  { code: "621", label: "Incorporación Fiscal", for: ["fisica"] },
  { code: "625", label: "Actividades Empresariales a través de Plataformas Tecnológicas", for: ["fisica"] },
  { code: "606", label: "Arrendamiento", for: ["fisica"] },
  { code: "620", label: "Sociedades Cooperativas de Producción", for: ["moral"] },
  { code: "622", label: "Actividades Agrícolas, Ganaderas, Silvícolas y Pesqueras", for: ["moral"] },
  { code: "616", label: "Sin obligaciones fiscales", for: ["fisica"] },
];
export const regimeLabel = (code?: string | null) => {
  const r = TAX_REGIMES.find((x) => x.code === code);
  return r ? `${r.code} · ${r.label}` : code ?? "";
};

/** SAT c_UsoCFDI for Promofy's invoices to the business. */
export const CFDI_USES = [
  { code: "G03", label: "Gastos en general" },
  { code: "G01", label: "Adquisición de mercancías" },
  { code: "S01", label: "Sin efectos fiscales" },
];

/** RFC: 3 letters (company) or 4 (person), date YYMMDD, 3 characters. */
export function rfcProblem(rfc: string, personType: string | null): string | null {
  const v = normalizeRfc(rfc);
  if (!v) return null;
  if (!/^[A-ZÑ&]{3,4}\d{6}[A-Z0-9]{3}$/.test(v)) return "This RFC doesn't look right.";
  const mm = +v.slice(-7, -5);
  const dd = +v.slice(-5, -3);
  if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return "This RFC doesn't look right.";
  if (personType === "moral" && v.length !== 12) return "A company's RFC has 12 characters.";
  if (personType === "fisica" && v.length !== 13) return "A person's RFC has 13 characters.";
  return null;
}
export const normalizeRfc = (rfc: string) => rfc.toUpperCase().replace(/[\s-]/g, "");

/** What submit_business_application() reports as missing → where it is in the form. */
export const MISSING_LABELS: Record<string, string> = {
  name: "Business name",
  address: "Address of the business",
  location: "Pin on the map",
  person_type: "Type of taxpayer",
  legal_name: "Legal name",
  rfc: "RFC",
  tax_regime: "Tax regime",
  fiscal_zip: "Fiscal postcode",
  rep_name: "Name of the owner or representative",
  rep_phone: "Contact phone",
  csf: "Tax status certificate",
  id: "Official ID",
  address_proof: "Proof of address",
  deed: "Articles of incorporation",
  data_true: "Declaration that the information is true",
};

export const STATUS_INFO: Record<OnboardingStatus, { label: string; tone: "gray" | "amber" | "blue" | "red" | "green" }> = {
  draft: { label: "Application not sent", tone: "gray" },
  pending: { label: "In review", tone: "amber" },
  changes: { label: "Changes requested", tone: "amber" },
  rejected: { label: "Not approved", tone: "red" },
  approved: { label: "Approved: accept the contract", tone: "blue" },
  live: { label: "Live", tone: "green" },
};

export const statusOf = (b?: { onboarding_status?: string | null } | null): OnboardingStatus =>
  ((b?.onboarding_status as OnboardingStatus) || "live");
