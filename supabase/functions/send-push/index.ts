// Sends Apple push notifications when an order or a message changes.
// Called by two Database Webhooks (see docs/NOTIFICATIONS.md).
//
// Secrets: PUSH_WEBHOOK_SECRET, APNS_KEY (contents of the .p8 file),
//          APNS_KEY_ID, APNS_TEAM_ID, APNS_TOPIC (the bundle id)

import { createClient } from "npm:@supabase/supabase-js@2";
import { messageAlerts, orderAlerts } from "./alerts.js";

const db = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

const base64url = (bytes: Uint8Array) =>
  btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

const encode = (value: unknown) => base64url(new TextEncoder().encode(JSON.stringify(value)));

// Apple wants the same token reused for a while, not a new one per push
let cached: { token: string; made: number } | null = null;

async function providerToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cached && now - cached.made < 2400) return cached.token;

  const pem = Deno.env.get("APNS_KEY")!.replace(/-----[A-Z ]+-----|\s/g, "");
  const key = await crypto.subtle.importKey(
    "pkcs8",
    Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
  const unsigned = `${encode({ alg: "ES256", kid: Deno.env.get("APNS_KEY_ID") })}.${
    encode({ iss: Deno.env.get("APNS_TEAM_ID"), iat: now })
  }`;
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    key,
    new TextEncoder().encode(unsigned),
  );
  cached = { token: `${unsigned}.${base64url(new Uint8Array(signature))}`, made: now };
  return cached.token;
}

type Alert = { userId: string; title: string; body: string; data: Record<string, string> };

async function send(alert: Alert) {
  const { data: devices } = await db.from("device_tokens")
    .select("token, environment")
    .eq("user_id", alert.userId);

  for (const device of devices ?? []) {
    const host = device.environment === "sandbox" ? "api.sandbox.push.apple.com" : "api.push.apple.com";
    const response = await fetch(`https://${host}/3/device/${device.token}`, {
      method: "POST",
      headers: {
        authorization: `bearer ${await providerToken()}`,
        "apns-topic": Deno.env.get("APNS_TOPIC")!,
        "apns-push-type": "alert",
        "apns-priority": "10",
      },
      body: JSON.stringify({
        aps: { alert: { title: alert.title, body: alert.body }, sound: "default" },
        ...alert.data,
      }),
    });
    if (response.status === 410) {
      await db.from("device_tokens").delete().eq("token", device.token); // app was removed
    } else if (!response.ok) {
      console.error("APNs refused:", response.status, await response.text());
    }
  }
}

async function restaurant(id: string) {
  const { data } = await db.from("restaurants").select("name, owner_id").eq("id", id).single();
  return { restaurantName: data?.name ?? "The restaurant", ownerId: data?.owner_id };
}

async function personName(id: string) {
  const { data } = await db.from("profiles").select("name").eq("id", id).single();
  return data?.name ?? "A customer";
}

Deno.serve(async (req) => {
  const secret = Deno.env.get("PUSH_WEBHOOK_SECRET");
  if (!secret || req.headers.get("x-webhook-secret") !== secret) {
    return new Response("Unauthorized", { status: 401 });
  }

  const { type, table, record, old_record } = await req.json();
  let alerts: Alert[] = [];

  if (table === "orders" && record) {
    const { data: listing } = await db.from("listings").select("title").eq("id", record.listing_id).maybeSingle();
    alerts = orderAlerts(type, record, old_record, {
      ...await restaurant(record.restaurant_id),
      customerName: await personName(record.customer_id),
      itemName: listing?.title ?? "food",
    });
  } else if (table === "messages" && type === "INSERT") {
    const { data: chat } = await db.from("conversations")
      .select("customer_id, restaurant_id").eq("id", record.conversation_id).single();
    if (chat) {
      alerts = messageAlerts(record, {
        ...await restaurant(chat.restaurant_id),
        customerId: chat.customer_id,
        customerName: await personName(chat.customer_id),
      });
    }
  }

  for (const alert of alerts) await send(alert);
  return new Response(JSON.stringify({ sent: alerts.length }), {
    headers: { "Content-Type": "application/json" },
  });
});
