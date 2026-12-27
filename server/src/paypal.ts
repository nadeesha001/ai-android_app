import type { PayPalOrder } from "./logic.js";

export interface PayPalConfig {
  clientId: string;
  secret: string;
  live: boolean;
}

const base = (c: PayPalConfig) =>
  c.live ? "https://api-m.paypal.com" : "https://api-m.sandbox.paypal.com";

async function call<T>(url: string, init: RequestInit): Promise<T> {
  const res = await fetch(url, { ...init, signal: AbortSignal.timeout(30_000) });
  if (!res.ok) throw new Error(`PayPal ${res.status}: ${await res.text()}`);
  return (await res.json()) as T;
}

async function token(c: PayPalConfig): Promise<string> {
  const data = await call<{ access_token: string }>(`${base(c)}/v1/oauth2/token`, {
    method: "POST",
    headers: {
      Authorization: "Basic " + Buffer.from(`${c.clientId}:${c.secret}`).toString("base64"),
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: "grant_type=client_credentials",
  });
  return data.access_token;
}

async function headers(c: PayPalConfig, requestId?: string) {
  return {
    Authorization: `Bearer ${await token(c)}`,
    "Content-Type": "application/json",
    ...(requestId ? { "PayPal-Request-Id": requestId } : {}),
  };
}

export async function createOrder(
  c: PayPalConfig,
  reportId: string,
  price: string,
  currency: string,
  returnUrl: string,
): Promise<{ orderId: string; approveUrl: string }> {
  const order = await call<{ id: string; links: Array<{ rel: string; href: string }> }>(
    `${base(c)}/v2/checkout/orders`,
    {
      method: "POST",
      headers: await headers(c),
      body: JSON.stringify({
        intent: "CAPTURE",
        purchase_units: [
          {
            custom_id: reportId,
            description: "CareerPilot AI corrected CV",
            amount: { currency_code: currency, value: price },
          },
        ],
        payment_source: {
          paypal: {
            experience_context: {
              brand_name: "CareerPilot AI",
              user_action: "PAY_NOW",
              shipping_preference: "NO_SHIPPING",
              return_url: returnUrl,
              cancel_url: `${returnUrl}?cancelled=1`,
            },
          },
        },
      }),
    },
  );
  const link = order.links.find((l) => l.rel === "payer-action" || l.rel === "approve");
  if (!link) throw new Error("PayPal returned no approval link");
  return { orderId: order.id, approveUrl: link.href };
}

export async function getOrder(c: PayPalConfig, orderId: string): Promise<PayPalOrder> {
  return call(`${base(c)}/v2/checkout/orders/${encodeURIComponent(orderId)}`, {
    headers: await headers(c),
  });
}

export async function captureOrder(c: PayPalConfig, orderId: string): Promise<void> {
  // The request id makes a repeated capture safe.
  await call(`${base(c)}/v2/checkout/orders/${encodeURIComponent(orderId)}/capture`, {
    method: "POST",
    headers: await headers(c, `capture-${orderId}`),
    body: "{}",
  });
}
