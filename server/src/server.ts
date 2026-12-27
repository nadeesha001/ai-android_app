import { createServer, IncomingMessage, ServerResponse } from "node:http";
import { cert, initializeApp } from "firebase-admin/app";
import { DecodedIdToken, getAuth } from "firebase-admin/auth";
import { FieldValue, getFirestore } from "firebase-admin/firestore";

import {
  analysisPrompt, analysisSchema, askGemini, interviewSchema, letterSchema, matchSchema,
} from "./gemini.js";
import {
  chunk, clampScore, cleanText, isPdf, JOBS, MAX_PDF_BYTES, nextUsage, Usage, verifiedCapture,
} from "./logic.js";
import { captureOrder, createOrder, getOrder, PayPalConfig } from "./paypal.js";

class ApiError extends Error {
  constructor(readonly status: number, message: string) {
    super(message);
  }
}

function env(name: string, fallback?: string): string {
  const value = process.env[name] || fallback;
  if (!value) throw new Error(`Missing environment variable ${name}`);
  return value;
}

initializeApp({ credential: cert(JSON.parse(env("FIREBASE_SERVICE_ACCOUNT"))) });
const db = getFirestore();

const GEMINI_API_KEY = env("GEMINI_API_KEY");
const GEMINI_MODEL = env("GEMINI_MODEL", "gemini-3.8-flash");
const PRICE = env("PRICE", "2.99");
const CURRENCY = env("CURRENCY", "USD");
const vercelHost =
  process.env.VERCEL_PROJECT_PRODUCTION_URL ?? process.env.VERCEL_URL;
const vercelUrl = vercelHost ? `https://${vercelHost}` : undefined;
const PUBLIC_URL = env("PUBLIC_URL", vercelUrl);
const paypal: PayPalConfig = {
  clientId: env("PAYPAL_CLIENT_ID"),
  secret: env("PAYPAL_CLIENT_SECRET"),
  live: process.env.PAYPAL_ENV === "live",
};

const reportRef = (uid: string, id: string) => db.doc(`users/${uid}/reports/${id}`);
/** Server only: security rules deny every client read of this collection. */
const vaultRef = (id: string) => db.doc(`vault/${id}`);

type Body = Record<string, unknown>;

async function spendAiCredit(uid: string): Promise<void> {
  const ref = db.doc(`usage/${uid}`);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const next = nextUsage(snap.data() as Usage | undefined, new Date().toISOString().slice(0, 10));
    if (!next) throw new ApiError(429, "Daily AI limit reached. Try again tomorrow.");
    tx.set(ref, next);
  });
}

async function ai<T>(schema: unknown, prompt: string, pdf?: Buffer): Promise<T> {
  try {
    return await askGemini<T>(GEMINI_API_KEY, GEMINI_MODEL, schema, prompt, pdf);
  } catch (error) {
    console.error("Gemini call failed", error);
    throw new ApiError(503, "The AI service is busy. Please try again.");
  }
}

/** Loads a report and its private data, rejecting other users' ids. */
async function loadOwned(uid: string, reportId: unknown) {
  const id = cleanText(reportId, 100);
  if (!/^[A-Za-z0-9]+$/.test(id)) throw new ApiError(400, "Invalid report.");
  const [report, vault] = await Promise.all([reportRef(uid, id).get(), vaultRef(id).get()]);
  if (!report.exists || !vault.exists || vault.get("uid") !== uid) {
    throw new ApiError(404, "Report not found.");
  }
  return { id, report, vault };
}

interface Analysis {
  isCv: boolean;
  scores: Record<string, unknown>;
  originalText: string;
  corrected: { summary: string };
  [key: string]: unknown;
}

async function removeReport(uid: string, reportId: string): Promise<void> {
  const vault = await vaultRef(reportId).get();
  // recursiveDelete also removes the stored PDF pieces.
  if (vault.get("uid") === uid) await db.recursiveDelete(vaultRef(reportId));
  await reportRef(uid, reportId).delete();
}

const routes: Record<string, (user: DecodedIdToken, body: Body) => Promise<object>> = {
  async analyzeCv({ uid }, body) {
    const job = JOBS[String(body.jobId)];
    const pdf = Buffer.from(typeof body.pdf === "string" ? body.pdf : "", "base64");
    if (!job) throw new ApiError(400, "Choose a job role.");
    if (!isPdf(pdf)) throw new ApiError(400, "The file must be a PDF no larger than 3 MB.");
    await spendAiCredit(uid);

    const result = await ai<Analysis>(analysisSchema, analysisPrompt(job), pdf);
    if (!result.isCv) throw new ApiError(422, "This does not look like a readable English CV.");

    const ref = db.collection(`users/${uid}/reports`).doc();
    const { originalText, corrected, isCv: _isCv, scores, ...visible } = result;
    const batch = db.batch();
    batch.set(ref, {
      ...visible,
      scores: Object.fromEntries(Object.entries(scores).map(([k, v]) => [k, clampScore(v)])),
      jobId: body.jobId,
      jobTitle: job,
      fileName: cleanText(body.fileName, 120) || "CV.pdf",
      preview: cleanText(corrected.summary, 160),
      paid: false,
      createdAt: FieldValue.serverTimestamp(),
    });
    batch.set(vaultRef(ref.id), { uid, originalText, corrected, orderIds: [] });
    chunk(pdf).forEach((data, i) => batch.set(vaultRef(ref.id).collection("parts").doc(`${i}`), { data }));
    await batch.commit();
    return { reportId: ref.id };
  },

  async matchJobDescription({ uid }, body) {
    const description = cleanText(body.jobDescription, 6000);
    if (description.length < 50) {
      throw new ApiError(400, "Paste the full job advertisement (at least 50 characters).");
    }
    const { id, vault } = await loadOwned(uid, body.reportId);
    await spendAiCredit(uid);
    const match = await ai<{ matchScore: number }>(
      matchSchema,
      `Compare the CV with the job advertisement. Score the match 0-100, list requirements the CV
meets and misses, and give short advice. Do not suggest claiming skills the person lacks.
<cv>${vault.get("originalText")}</cv>
<job_description>${description}</job_description>`,
    );
    const value = { ...match, matchScore: clampScore(match.matchScore) };
    await reportRef(uid, id).update({ match: value });
    return value;
  },

  async generateCoverLetter({ uid }, body) {
    const company = cleanText(body.company, 100);
    const { id, report, vault } = await loadOwned(uid, body.reportId);
    await spendAiCredit(uid);
    const { letter } = await ai<{ letter: string }>(
      letterSchema,
      `Write a cover letter of at most 280 words for the role of ${report.get("jobTitle")}
${company ? `at the company named in <company>${company}</company>` : ""}. Use only facts from the CV.
<cv>${vault.get("originalText")}</cv>`,
    );
    await reportRef(uid, id).update({ coverLetter: letter });
    return { letter };
  },

  async generateInterviewPrep({ uid }, body) {
    const { id, report, vault } = await loadOwned(uid, body.reportId);
    await spendAiCredit(uid);
    const { questions } = await ai<{ questions: unknown[] }>(
      interviewSchema,
      `Give 8 likely interview questions for a ${report.get("jobTitle")} candidate with this CV,
each with a one or two sentence tip on how to answer it.
<cv>${vault.get("originalText")}</cv>`,
    );
    await reportRef(uid, id).update({ interview: questions });
    return { questions };
  },

  async createPaymentOrder({ uid }, body) {
    const { id, report, vault } = await loadOwned(uid, body.reportId);
    if (report.get("paid") === true) return { alreadyPaid: true };
    if ((vault.get("orderIds") as string[]).length >= 10) {
      throw new ApiError(429, "Too many payment attempts for this report.");
    }
    const order = await createOrder(paypal, id, PRICE, CURRENCY, `${PUBLIC_URL}/paypal/return`);
    await vaultRef(id).update({ orderIds: FieldValue.arrayUnion(order.orderId) });
    return { alreadyPaid: false, approveUrl: order.approveUrl, price: PRICE, currency: CURRENCY };
  },

  async confirmPayment({ uid }, body) {
    const { id, report, vault } = await loadOwned(uid, body.reportId);
    if (report.get("paid") === true) return { paid: true };

    for (const orderId of [...(vault.get("orderIds") as string[])].reverse()) {
      try {
        let order = await getOrder(paypal, orderId);
        if (order.status === "APPROVED") {
          await captureOrder(paypal, orderId);
          order = await getOrder(paypal, orderId);
        }
        const captureId = verifiedCapture(order, id, PRICE, CURRENCY);
        if (!captureId) continue;
        const batch = db.batch();
        batch.update(reportRef(uid, id), { paid: true });
        batch.set(db.doc(`payments/${orderId}`), {
          uid, reportId: id, captureId, amount: PRICE, currency: CURRENCY,
          createdAt: FieldValue.serverTimestamp(),
        });
        await batch.commit();
        return { paid: true };
      } catch (error) {
        console.warn(`Could not confirm order ${orderId}`, error);
      }
    }
    return { paid: false };
  },

  async getCorrectedCv({ uid }, body) {
    const { report, vault } = await loadOwned(uid, body.reportId);
    if (report.get("paid") !== true) throw new ApiError(403, "Payment is required to unlock this CV.");
    return { corrected: vault.get("corrected"), originalText: vault.get("originalText") };
  },

  async deleteReport({ uid }, body) {
    const { id } = await loadOwned(uid, body.reportId);
    await removeReport(uid, id);
    return { ok: true };
  },

  async deleteAccount({ uid, auth_time }) {
    if (Date.now() / 1000 - auth_time > 300) throw new ApiError(401, "Please enter your password again.");
    const reports = await db.collection(`users/${uid}/reports`).listDocuments();
    for (const ref of reports) await removeReport(uid, ref.id);
    await db.doc(`usage/${uid}`).delete();
    await db.doc(`users/${uid}`).delete();
    await getAuth().deleteUser(uid);
    return { ok: true };
  },
};

async function readBody(req: IncomingMessage): Promise<Body> {
  // Base64 makes the PDF a third larger.
  const limit = Math.ceil(MAX_PDF_BYTES / 3) * 4 + 10_000;
  const parts: Buffer[] = [];
  let size = 0;
  for await (const part of req) {
    size += (part as Buffer).length;
    if (size > limit) throw new ApiError(413, "The file is too large.");
    parts.push(part as Buffer);
  }
  try {
    const value: unknown = JSON.parse(Buffer.concat(parts).toString() || "{}");
    if (typeof value === "object" && value !== null) return value as Body;
  } catch {
    // Reported below.
  }
  throw new ApiError(400, "Invalid request.");
}

async function signedIn(req: IncomingMessage): Promise<DecodedIdToken> {
  const token = req.headers.authorization?.replace(/^Bearer /, "") ?? "";
  try {
    return await getAuth().verifyIdToken(token, true);
  } catch {
    throw new ApiError(401, "Please sign in again.");
  }
}

function send(res: ServerResponse, status: number, type: string, body: string): void {
  res.writeHead(status, { "Content-Type": `${type}; charset=utf-8` }).end(body);
}

export async function handleRequest(
  req: IncomingMessage,
  res: ServerResponse,
): Promise<void> {
  try {
    const url = new URL(req.url ?? "/", "http://localhost");
    if (req.method === "GET" && url.pathname === "/") return send(res, 200, "text/plain", "ok");
    if (req.method === "GET" && url.pathname === "/paypal/return") {
      const cancelled = url.searchParams.has("cancelled");
      return send(res, 200, "text/html", `<!doctype html><meta name="viewport" content="width=device-width">
<body style="font-family:sans-serif;text-align:center;padding:3em 1em">
<h2>${cancelled ? "Payment cancelled" : "Payment approved"}</h2>
<p>Return to the CareerPilot AI app${cancelled ? "." : " and tap <b>Verify payment</b>."}</p>`);
    }
    const name = url.pathname.replace(/^\/api\//, "");
    if (req.method !== "POST" || !Object.hasOwn(routes, name)) throw new ApiError(404, "Not found.");
    const user = await signedIn(req);
    const result = await routes[name](user, await readBody(req));
    send(res, 200, "application/json", JSON.stringify(result));
  } catch (error) {
    if (!(error instanceof ApiError)) console.error(error);
    const status = error instanceof ApiError ? error.status : 500;
    const message = error instanceof ApiError ? error.message : "Something went wrong.";
    send(res, status, "application/json", JSON.stringify({ error: message }));
  }
}

if (process.env.VERCEL !== "1") {
  createServer(handleRequest).listen(Number(process.env.PORT ?? 8080), () =>
    console.log("CareerPilot server ready"),
  );
}
