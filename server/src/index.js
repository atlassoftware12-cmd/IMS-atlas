// AtlasIMS licence server (Cloudflare Worker + D1).
//
// App:   POST /v1/register  first run: who is using it; starts the trial
//        POST /v1/check     every launch: returns the current licence
// Admin: GET  /admin        the Super Admin page (password protected)
//        /v1/admin/*        JSON API used by that page

import { ADMIN_HTML } from "./admin.js";

const DAY = 86_400_000;
const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Authorization",
};

const json = (data, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", "Cache-Control": "no-store", ...CORS },
  });
const fail = (status, error) => json({ error }, status);

const clean = (v, max = 200) => String(v ?? "").trim().slice(0, max);
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

/** What the app needs to decide whether to unlock. */
function licenceOf(c, env) {
  const now = Date.now();
  const status = c.blocked ? "blocked" : c.expires_at <= now ? "expired" : "active";
  return {
    email: c.email,
    name: c.name,
    shop: c.shop,
    phone: c.phone,
    plan: c.plan,
    status,
    expires_at: c.expires_at,
    days_left: Math.max(0, Math.ceil((c.expires_at - now) / DAY)),
    server_time: now,
    pay_info: env.PAY_INFO,
    contact_url: env.CONTACT_URL,
    price_npr: Number(env.PRICE_NPR || 15000),
    latest_version: env.LATEST_VERSION,
    update_url: env.UPDATE_URL,
    update_note: env.UPDATE_NOTE || "",
    download_base: env.DOWNLOAD_BASE,
    support_phone: env.SUPPORT_PHONE || "",
  };
}

async function touchDevice(env, body, email, now) {
  const deviceId = clean(body.device_id, 80);
  if (!deviceId) return;
  await env.DB.prepare(
    `INSERT INTO devices (device_id, email, platform, app_version, first_seen, last_seen)
     VALUES (?1, ?2, ?3, ?4, ?5, ?5)
     ON CONFLICT(device_id) DO UPDATE SET email = ?2, platform = ?3, app_version = ?4, last_seen = ?5`,
  ).bind(deviceId, email, clean(body.platform, 20), clean(body.version, 20), now).run();
}

async function register(req, env) {
  const body = await req.json().catch(() => ({}));
  const email = clean(body.email, 120).toLowerCase();
  const name = clean(body.name, 100);
  const shop = clean(body.shop, 120);
  const phone = clean(body.phone, 30);
  const address = clean(body.address, 200);
  if (!EMAIL_RE.test(email)) return fail(400, "Enter a valid email address.");
  if (!name || !shop || !phone) return fail(400, "Name, shop name and phone are required.");

  const now = Date.now();
  const trialEnds = now + Number(env.TRIAL_DAYS || 14) * DAY;
  // Same email again (new device or reinstall): keep its trial/paid expiry,
  // only refresh the contact details. So reinstalling never resets a trial.
  await env.DB.prepare(
    `INSERT INTO customers (email, name, shop, phone, address, plan, expires_at, created_at, last_seen, platform, app_version)
     VALUES (?1, ?2, ?3, ?4, ?5, 'trial', ?6, ?7, ?7, ?8, ?9)
     ON CONFLICT(email) DO UPDATE SET name = ?2, shop = ?3, phone = ?4,
       address = CASE WHEN ?5 = '' THEN address ELSE ?5 END,
       last_seen = ?7, platform = ?8, app_version = ?9`,
  ).bind(email, name, shop, phone, address, trialEnds, now, clean(body.platform, 20), clean(body.version, 20)).run();
  await touchDevice(env, body, email, now);

  const c = await env.DB.prepare("SELECT * FROM customers WHERE email = ?").bind(email).first();
  return json(licenceOf(c, env));
}

async function check(req, env) {
  const body = await req.json().catch(() => ({}));
  const email = clean(body.email, 120).toLowerCase();
  const c = email && (await env.DB.prepare("SELECT * FROM customers WHERE email = ?").bind(email).first());
  if (!c) return fail(404, "not_registered");
  const now = Date.now();
  await env.DB.prepare("UPDATE customers SET last_seen = ?2, platform = ?3, app_version = ?4 WHERE email = ?1")
    .bind(email, now, clean(body.platform, 20), clean(body.version, 20)).run();
  await touchDevice(env, body, email, now);
  return json(licenceOf(c, env));
}

// ---------- admin ----------

async function sha(s) {
  return new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s)));
}
async function isAdmin(req, env) {
  const given = (req.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
  if (!given) return false;
  if (env.ADMIN_PASSWORD) {
    const [a, b] = await Promise.all([sha(given), sha(env.ADMIN_PASSWORD)]);
    let diff = 0;
    for (let i = 0; i < a.length; i++) diff |= a[i] ^ b[i];
    if (diff === 0) return true;
  }
  return siteAdmin(given, env);
}

// The company website's admin (Supabase login) may manage licences too,
// but only for the emails listed in ADMIN_EMAILS.
async function siteAdmin(token, env) {
  if (!env.SUPABASE_URL || !env.SUPABASE_ANON_KEY || !env.ADMIN_EMAILS) return false;
  if (token.split(".").length !== 3) return false; // not a login token
  try {
    const r = await fetch(`${env.SUPABASE_URL}/auth/v1/user`, {
      headers: { apikey: env.SUPABASE_ANON_KEY, Authorization: `Bearer ${token}` },
    });
    if (!r.ok) return false;
    const user = await r.json();
    const email = String(user.email || "").toLowerCase();
    const allowed = env.ADMIN_EMAILS.toLowerCase().split(",").map((e) => e.trim());
    return email !== "" && allowed.includes(email);
  } catch {
    return false;
  }
}

async function admin(req, env, path) {
  if (!(await isAdmin(req, env))) return fail(401, "Not allowed. Wrong password, or this account is not a licence admin.");
  const now = Date.now();

  if (req.method === "GET" && path === "/v1/admin/customers") {
    const { results } = await env.DB.prepare(
      `SELECT c.*,
         (SELECT COUNT(*) FROM devices d WHERE d.email = c.email) AS devices,
         (SELECT COALESCE(SUM(amount), 0) FROM payments p WHERE p.email = c.email) AS paid_total
       FROM customers c ORDER BY c.created_at DESC`,
    ).all();
    return json({ now, customers: results });
  }

  const m = path.match(/^\/v1\/admin\/customers\/([^/]+)\/(extend|block|update|payments)$/);
  if (!m) return fail(404, "Not found");
  const email = decodeURIComponent(m[1]).toLowerCase();
  const action = m[2];
  const c = await env.DB.prepare("SELECT * FROM customers WHERE email = ?").bind(email).first();
  if (!c) return fail(404, "No such customer.");

  if (action === "payments") {
    const { results } = await env.DB.prepare("SELECT * FROM payments WHERE email = ? ORDER BY created_at DESC").bind(email).all();
    return json({ payments: results });
  }

  const body = await req.json().catch(() => ({}));
  if (action === "extend") {
    const days = Math.round(Number(body.days));
    const amount = Math.max(0, Math.round(Number(body.amount) || 0));
    if (!Number.isFinite(days) || days === 0 || Math.abs(days) > 3650) return fail(400, "Days must be between -3650 and 3650.");
    // Adding days always counts from today if the licence already ran out.
    const base = days > 0 ? Math.max(now, c.expires_at) : c.expires_at;
    const expires = base + days * DAY;
    const plan = amount > 0 || body.paid ? "paid" : c.plan;
    await env.DB.batch([
      env.DB.prepare("UPDATE customers SET expires_at = ?2, plan = ?3 WHERE email = ?1").bind(email, expires, plan),
      env.DB.prepare("INSERT INTO payments (email, amount, days, note, created_at) VALUES (?, ?, ?, ?, ?)")
        .bind(email, amount, days, clean(body.note, 300), now),
    ]);
  } else if (action === "block") {
    await env.DB.prepare("UPDATE customers SET blocked = ?2 WHERE email = ?1").bind(email, body.blocked ? 1 : 0).run();
  } else if (action === "update") {
    await env.DB.prepare(
      "UPDATE customers SET name = ?2, shop = ?3, phone = ?4, address = ?5, notes = ?6 WHERE email = ?1",
    ).bind(email, clean(body.name ?? c.name, 100), clean(body.shop ?? c.shop, 120), clean(body.phone ?? c.phone, 30),
      clean(body.address ?? c.address, 200), clean(body.notes ?? c.notes, 1000)).run();
  }
  const updated = await env.DB.prepare("SELECT * FROM customers WHERE email = ?").bind(email).first();
  return json({ customer: updated });
}

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const path = url.pathname.replace(/\/+$/, "") || "/";
    if (req.method === "OPTIONS") return new Response(null, { headers: CORS });
    try {
      if (path === "/" || path === "/admin") {
        return new Response(ADMIN_HTML, {
          headers: {
            "Content-Type": "text/html; charset=utf-8",
            "Cache-Control": "no-store",
            "X-Frame-Options": "DENY",
            "Referrer-Policy": "no-referrer",
          },
        });
      }
      if (req.method === "POST" && path === "/v1/register") return await register(req, env);
      if (req.method === "POST" && path === "/v1/check") return await check(req, env);
      if (path.startsWith("/v1/admin/")) return await admin(req, env, path);
      return fail(404, "Not found");
    } catch (e) {
      console.error(e);
      return fail(500, "Server error. Please try again.");
    }
  },
};
