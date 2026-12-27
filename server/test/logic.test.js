import test from "node:test";
import assert from "node:assert/strict";
import * as l from "../lib/logic.js";

test("only real PDFs within the size limit are accepted", () => {
  assert.ok(l.isPdf(Buffer.from("%PDF-1.7 body")));
  assert.ok(l.isPdf(Buffer.concat([
    Buffer.from("%PDF-"),
    Buffer.alloc(l.MAX_PDF_BYTES - 5),
  ])));
  assert.ok(!l.isPdf(Buffer.from("PK zip file")));
  assert.ok(!l.isPdf(Buffer.concat([Buffer.from("%PDF-"), Buffer.alloc(l.MAX_PDF_BYTES)])));
});

test("daily limit resets each day", () => {
  assert.deepStrictEqual(l.nextUsage(undefined, "d1"), { day: "d1", count: 1 });
  assert.strictEqual(l.nextUsage({ day: "d1", count: l.DAILY_AI_LIMIT }, "d1"), null);
  assert.strictEqual(l.nextUsage({ day: "d1", count: 99 }, "d2").count, 1);
});

test("scores are clamped", () => {
  assert.strictEqual(l.clampScore(140), 100);
  assert.strictEqual(l.clampScore(-1), 0);
  assert.strictEqual(l.clampScore("abc"), 0);
});

const order = (patch = {}, status = "COMPLETED") => ({
  id: "o1",
  status,
  purchase_units: [{ payments: { captures: [{
    id: "c1", status: "COMPLETED", custom_id: "r1",
    amount: { currency_code: "USD", value: "2.99" }, ...patch,
  }] } }],
});

test("payment unlocks only a matching completed capture", () => {
  const check = (o) => l.verifiedCapture(o, "r1", "2.99", "USD");
  assert.strictEqual(check(order()), "c1");
  assert.strictEqual(check(order({}, "APPROVED")), null);
  assert.strictEqual(check(order({ status: "PENDING" })), null);
  assert.strictEqual(check(order({ custom_id: "other" })), null);
  assert.strictEqual(check(order({ amount: { currency_code: "USD", value: "0.01" } })), null);
  assert.strictEqual(check(order({ amount: { currency_code: "LKR", value: "2.99" } })), null);
});

test("a PDF is split into pieces that rebuild it exactly", () => {
  const data = Buffer.alloc(l.MAX_PDF_BYTES, 7);
  const parts = l.chunk(data);
  assert.ok(parts.every((p) => p.length <= l.CHUNK_BYTES));
  assert.ok(Buffer.concat(parts).equals(data));
});
