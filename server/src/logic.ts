/** Pure rules, kept free of Firebase so they can be unit tested. */

export const MAX_PDF_BYTES = 3 * 1024 * 1024;
export const DAILY_AI_LIMIT = 15;

export const JOBS: Record<string, string> = {
  software_engineer: "Software Engineer",
  hr_assistant: "HR Assistant",
  accountant: "Accountant",
  marketing_executive: "Marketing Executive",
  admin_officer: "Administrative Officer",
  project_manager: "Project Manager",
};

export function isPdf(bytes: Uint8Array): boolean {
  return (
    bytes.length > 4 &&
    bytes.length <= MAX_PDF_BYTES &&
    String.fromCharCode(...bytes.subarray(0, 5)) === "%PDF-"
  );
}

export function cleanText(value: unknown, max: number): string {
  return typeof value === "string" ? value.trim().slice(0, max) : "";
}

export interface Usage {
  day: string;
  count: number;
}

export function nextUsage(current: Usage | undefined, day: string): Usage | null {
  const count = current && current.day === day ? current.count : 0;
  return count >= DAILY_AI_LIMIT ? null : { day, count: count + 1 };
}

export function clampScore(value: unknown): number {
  const n = Number(value);
  return Number.isFinite(n) ? Math.min(100, Math.max(0, Math.round(n))) : 0;
}

export interface PayPalOrder {
  id: string;
  status: string;
  purchase_units?: Array<{
    custom_id?: string;
    payments?: {
      captures?: Array<{
        id: string;
        status: string;
        custom_id?: string;
        amount: { currency_code: string; value: string };
      }>;
    };
  }>;
}

/**
 * Returns the capture id only if PayPal reports a completed capture for this
 * report, in the expected currency and for at least the expected amount.
 */
export function verifiedCapture(
  order: PayPalOrder,
  reportId: string,
  price: string,
  currency: string,
): string | null {
  if (order.status !== "COMPLETED") return null;
  const unit = order.purchase_units?.[0];
  const capture = unit?.payments?.captures?.find((c) => c.status === "COMPLETED");
  if (!capture) return null;
  if ((capture.custom_id ?? unit?.custom_id) !== reportId) return null;
  if (capture.amount.currency_code !== currency) return null;
  const paid = Math.round(Number(capture.amount.value) * 100);
  const due = Math.round(Number(price) * 100);
  return due > 0 && paid >= due ? capture.id : null;
}

/** Firestore documents are limited to 1 MiB, so a PDF is stored in pieces. */
export const CHUNK_BYTES = 900_000;

export function chunk(data: Buffer, size = CHUNK_BYTES): Buffer[] {
  const parts: Buffer[] = [];
  for (let i = 0; i < data.length; i += size) parts.push(data.subarray(i, i + size));
  return parts;
}
