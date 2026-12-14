// The Super Admin page, served at /admin. Plain HTML + JS, no build step.
export const ADMIN_HTML = `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<title>AtlasIMS · Super Admin</title>
<style>
  :root { --green:#0b3d2c; --emerald:#50c878; --mint:#eef3ef; --pearl:#f8f8f5; --line:#e3e8e4; --muted:#6b7a72;
          --amber:#b45309; --amber-bg:#fef3c7; --red:#be123c; --red-bg:#ffe4e6; --blue:#1d4ed8; --blue-bg:#dbeafe; }
  * { box-sizing:border-box; }
  body { margin:0; font:14px/1.45 -apple-system, BlinkMacSystemFont, "Segoe UI", Inter, sans-serif; background:var(--pearl); color:#1c2420; }
  header { background:var(--green); color:#fff; padding:14px 24px; display:flex; align-items:center; gap:12px; }
  header b { font-size:16px; } header span { color:#a7c4b5; }
  header button { margin-left:auto; }
  main { max-width:1280px; margin:0 auto; padding:24px; }
  button { font:inherit; cursor:pointer; border-radius:999px; border:1px solid var(--line); background:#fff; padding:6px 12px; color:inherit; }
  button.primary { background:var(--emerald); border-color:var(--emerald); color:var(--green); font-weight:600; }
  button.dark { background:var(--green); border-color:var(--green); color:#fff; font-weight:600; }
  button.danger { color:var(--red); }
  button:hover { filter:brightness(.96); }
  button:focus-visible, input:focus-visible, textarea:focus-visible { outline:3px solid #50c87866; outline-offset:1px; }
  input, textarea { font:inherit; border:1px solid var(--line); border-radius:10px; padding:8px 10px; background:#fff; width:100%; }
  label { display:block; font-size:12px; font-weight:600; color:var(--muted); margin:10px 0 4px; }
  .login { max-width:360px; margin:12vh auto; background:#fff; border:1px solid var(--line); border-radius:16px; padding:28px; }
  .login h1 { margin:0 0 4px; font-size:20px; color:var(--green); }
  .err { color:var(--red); font-size:13px; min-height:18px; margin-top:8px; }
  .stats { display:grid; grid-template-columns:repeat(auto-fit,minmax(160px,1fr)); gap:12px; margin-bottom:20px; }
  .stat { background:#fff; border:1px solid var(--line); border-radius:14px; padding:14px 16px; }
  .stat .n { font-size:24px; font-weight:700; color:var(--green); } .stat .l { color:var(--muted); font-size:12px; }
  .bar { display:flex; gap:8px; align-items:center; margin-bottom:12px; flex-wrap:wrap; }
  .bar input { max-width:320px; }
  .chip { border-radius:999px; padding:5px 12px; }
  .chip.on { background:var(--green); color:#fff; border-color:var(--green); }
  .table { background:#fff; border:1px solid var(--line); border-radius:14px; overflow:auto; }
  table { border-collapse:collapse; width:100%; min-width:980px; }
  th { text-align:left; font-size:11px; text-transform:uppercase; letter-spacing:.04em; color:var(--muted); background:var(--mint); padding:10px 12px; }
  td { padding:10px 12px; border-top:1px solid var(--line); vertical-align:top; }
  td .sub { color:var(--muted); font-size:12px; }
  .pill { display:inline-block; border-radius:999px; padding:2px 9px; font-size:12px; font-weight:600; white-space:nowrap; }
  .p-trial { background:var(--blue-bg); color:var(--blue); } .p-paid { background:#dcfce7; color:#166534; }
  .p-exp { background:var(--red-bg); color:var(--red); } .p-soon { background:var(--amber-bg); color:var(--amber); }
  .p-blk { background:#1c2420; color:#fff; }
  .acts { display:flex; gap:6px; flex-wrap:wrap; }
  .empty { padding:40px; text-align:center; color:var(--muted); }
  dialog { border:none; border-radius:16px; padding:24px; width:min(460px, 92vw); box-shadow:0 20px 60px #0b3d2c40; }
  dialog::backdrop { background:#0b3d2c66; }
  dialog h2 { margin:0 0 2px; font-size:18px; color:var(--green); }
  .row { display:grid; grid-template-columns:1fr 1fr; gap:10px; }
  .quick { display:flex; gap:6px; flex-wrap:wrap; margin-top:8px; }
  .foot { display:flex; justify-content:flex-end; gap:8px; margin-top:18px; }
  .hist { margin-top:14px; font-size:12px; color:var(--muted); max-height:140px; overflow:auto; }
  .hist div { padding:4px 0; border-top:1px solid var(--line); }

  /* ATLAS brand: sharp edges, deep green, gold on dark */
  *, *::before, *::after { border-radius:0 !important; }
  body { background:var(--pearl); }
  header { border-bottom:3px solid #FFD700; }
  header b { font-family:ui-monospace, "JetBrains Mono", Menlo, monospace; letter-spacing:.04em; }
  header b em { font-style:normal; color:#FFD700; }
  header button { background:transparent; color:#FFD700; border-color:#1e5843; }
  header button:hover { background:#114a36; filter:none; }
  button.primary { background:var(--green); border-color:var(--green); color:#fff; }
  .stat .n, .login h1, dialog h2 { font-family:ui-monospace, "JetBrains Mono", Menlo, monospace; }
  .stat:first-child { background:var(--green); border-color:var(--green); }
  .stat:first-child .n { color:#FFD700; } .stat:first-child .l { color:#c9d6cf; }
  th { font-family:ui-monospace, Menlo, monospace; }
  .pill { font-family:ui-monospace, Menlo, monospace; font-size:11px; border-left:2px solid currentColor; }
  .chip.on { background:var(--green); }
  dialog { box-shadow:none; border:1px solid var(--green); }
</style>
</head>
<body>
<div id="login" class="login" hidden>
  <h1>AtlasIMS Super Admin</h1>
  <p style="color:var(--muted);margin:0 0 8px">Enter the admin password.</p>
  <form id="loginForm">
    <label for="pw">Password</label>
    <input id="pw" type="password" autocomplete="current-password" required autofocus>
    <div class="err" id="loginErr"></div>
    <button class="dark" style="width:100%;margin-top:6px">Sign in</button>
  </form>
</div>

<div id="app" hidden>
  <header><b>ATLAS <em>IMS</em></b><span>Super Admin</span><button id="logout">Sign out</button></header>
  <main>
    <div class="stats" id="stats"></div>
    <div class="bar">
      <input id="q" type="search" placeholder="Search name, shop, email or phone" aria-label="Search customers">
      <span id="filters"></span>
      <button id="refresh" style="margin-left:auto">Refresh</button>
    </div>
    <div class="table"><table>
      <thead><tr><th>Customer</th><th>Contact</th><th>Licence</th><th>Expires</th><th>Last opened</th><th>Paid</th><th></th></tr></thead>
      <tbody id="rows"></tbody>
    </table></div>
  </main>
</div>

<dialog id="extendDlg">
  <form id="extendForm" method="dialog">
    <h2>Add days</h2>
    <div class="sub" id="extendWho" style="color:var(--muted)"></div>
    <div class="quick">
      <button type="button" data-days="365" data-amount="15000">1 year · paid Rs 15,000</button>
      <button type="button" data-days="30" data-amount="0">+30 days free</button>
      <button type="button" data-days="7" data-amount="0">+7 days free</button>
    </div>
    <div class="row">
      <div><label for="exDays">Days to add</label><input id="exDays" type="number" required></div>
      <div><label for="exAmount">Amount received (Rs)</label><input id="exAmount" type="number" min="0" value="0"></div>
    </div>
    <label for="exNote">Note (e.g. eSewa ref)</label>
    <input id="exNote" maxlength="300">
    <div class="sub" id="exPreview" style="margin-top:10px;font-weight:600"></div>
    <div class="err" id="exErr"></div>
    <div class="hist" id="exHist"></div>
    <div class="foot"><button type="button" data-close>Cancel</button><button class="primary" id="exSave">Save</button></div>
  </form>
</dialog>

<dialog id="editDlg">
  <form id="editForm" method="dialog">
    <h2>Edit customer</h2>
    <div class="sub" id="editWho" style="color:var(--muted)"></div>
    <div class="row">
      <div><label for="edName">Name</label><input id="edName" maxlength="100"></div>
      <div><label for="edPhone">Phone</label><input id="edPhone" maxlength="30"></div>
    </div>
    <label for="edShop">Shop / business</label><input id="edShop" maxlength="120">
    <label for="edAddress">Address</label><input id="edAddress" maxlength="200">
    <label for="edNotes">Private notes</label><textarea id="edNotes" rows="3" maxlength="1000"></textarea>
    <div class="err" id="edErr"></div>
    <div class="foot"><button type="button" data-close>Cancel</button><button class="primary">Save</button></div>
  </form>
</dialog>

<script>
const DAY = 86400000;
let token = sessionStorage.getItem("atlasims_admin") || "";
let data = [], filter = "all", current = null;
const $ = (id) => document.getElementById(id);
const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&":"&amp;", "<":"&lt;", ">":"&gt;", '"':"&quot;", "'":"&#39;" }[c]));
const fmtDate = (t) => new Date(t).toLocaleDateString("en-GB", { day:"numeric", month:"short", year:"numeric" });
const ago = (t) => { const m = Math.round((Date.now()-t)/60000); if (m < 2) return "just now"; if (m < 60) return m+" min ago";
  const h = Math.round(m/60); if (h < 24) return h+" h ago"; const d = Math.round(h/24); return d+" day"+(d>1?"s":"")+" ago"; };
const money = (n) => "Rs " + Number(n||0).toLocaleString("en-IN");

async function api(path, opts = {}) {
  const res = await fetch(path, { ...opts, headers: { "Content-Type":"application/json", Authorization: "Bearer " + token } });
  const body = await res.json().catch(() => ({}));
  if (res.status === 401) { showLogin("Your session ended. Sign in again."); throw new Error("401"); }
  if (!res.ok) throw new Error(body.error || "Something went wrong. Try again.");
  return body;
}

function showLogin(msg = "") { $("app").hidden = true; $("login").hidden = false; $("loginErr").textContent = msg; $("pw").focus(); }
$("loginForm").onsubmit = async (e) => {
  e.preventDefault(); token = $("pw").value;
  try { await load(); sessionStorage.setItem("atlasims_admin", token); $("login").hidden = true; $("app").hidden = false; }
  catch (err) { if (err.message !== "401") $("loginErr").textContent = err.message; else $("loginErr").textContent = "Wrong password."; }
};
$("logout").onclick = () => { sessionStorage.removeItem("atlasims_admin"); token = ""; showLogin(); };
$("refresh").onclick = () => load();
$("q").oninput = render;

function statusOf(c) {
  if (c.blocked) return { key:"blocked", label:"Blocked", cls:"p-blk" };
  const left = Math.ceil((c.expires_at - Date.now()) / DAY);
  if (left <= 0) return { key:"expired", label: c.plan === "paid" ? "Expired" : "Trial ended", cls:"p-exp", left };
  if (c.plan === "trial") return { key:"trial", label:"Trial", cls:"p-trial", left };
  return { key: left <= 30 ? "soon" : "paid", label: left <= 30 ? "Renew soon" : "Paid", cls: left <= 30 ? "p-soon" : "p-paid", left };
}

async function load() {
  const res = await api("/v1/admin/customers");
  data = res.customers; render();
}

function render() {
  const all = data.map((c) => ({ c, s: statusOf(c) }));
  const count = (k) => all.filter((x) => k === "all" || x.s.key === k || (k === "paid" && x.s.key === "soon")).length;
  const revenue = data.reduce((a, c) => a + (c.paid_total || 0), 0);
  $("stats").innerHTML = [
    ["Customers", data.length], ["On trial", count("trial")], ["Paid", count("paid")],
    ["Trial ended / expired", count("expired")], ["Received", money(revenue)],
  ].map(([l, n]) => '<div class="stat"><div class="n">'+esc(n)+'</div><div class="l">'+esc(l)+'</div></div>').join("");

  const F = [["all","All"],["trial","Trial"],["paid","Paid"],["soon","Renew soon"],["expired","Expired"],["blocked","Blocked"]];
  $("filters").innerHTML = F.map(([k,l]) => '<button class="chip'+(filter===k?" on":"")+'" data-f="'+k+'">'+l+' '+count(k)+'</button>').join(" ");
  $("filters").querySelectorAll("[data-f]").forEach((b) => b.onclick = () => { filter = b.dataset.f; render(); });

  const q = $("q").value.trim().toLowerCase();
  const rows = all.filter(({ c, s }) =>
    (filter === "all" || s.key === filter || (filter === "paid" && s.key === "soon")) &&
    (!q || [c.name, c.shop, c.email, c.phone].join(" ").toLowerCase().includes(q)));

  $("rows").innerHTML = rows.length ? rows.map(({ c, s }) => \`
    <tr>
      <td><b>\${esc(c.shop || "—")}</b><div class="sub">\${esc(c.name)}</div>\${c.notes ? '<div class="sub">📝 '+esc(c.notes)+'</div>' : ""}</td>
      <td>\${esc(c.email)}<div class="sub">\${esc(c.phone)}\${c.address ? " · "+esc(c.address) : ""}</div></td>
      <td><span class="pill \${s.cls}">\${s.label}</span></td>
      <td>\${fmtDate(c.expires_at)}<div class="sub">\${s.left > 0 ? s.left+" days left" : "ended"}</div></td>
      <td>\${ago(c.last_seen)}<div class="sub">\${esc(c.platform)} \${esc(c.app_version)} · \${c.devices} device\${c.devices==1?"":"s"}</div></td>
      <td>\${c.paid_total ? money(c.paid_total) : '<span class="sub">—</span>'}</td>
      <td><div class="acts">
        <button class="primary" data-act="extend" data-e="\${esc(c.email)}">Add days</button>
        <button data-act="edit" data-e="\${esc(c.email)}">Edit</button>
        <button class="\${c.blocked ? "" : "danger"}" data-act="block" data-e="\${esc(c.email)}">\${c.blocked ? "Unblock" : "Block"}</button>
      </div></td>
    </tr>\`).join("") : '<tr><td colspan="7" class="empty">'+(data.length ? "No customers match." : "No one has opened AtlasIMS yet. New users appear here as soon as they register in the app.")+'</td></tr>';

  $("rows").querySelectorAll("[data-act]").forEach((b) => b.onclick = () => {
    current = data.find((c) => c.email === b.dataset.e);
    ({ extend: openExtend, edit: openEdit, block: toggleBlock })[b.dataset.act]();
  });
}

function preview() {
  const d = Number($("exDays").value);
  if (!d) { $("exPreview").textContent = ""; return; }
  const base = d > 0 ? Math.max(Date.now(), current.expires_at) : current.expires_at;
  $("exPreview").textContent = "New expiry: " + fmtDate(base + d * DAY);
}
async function openExtend() {
  $("extendWho").textContent = (current.shop || current.name) + " · " + current.email + " · now ends " + fmtDate(current.expires_at);
  $("exDays").value = 365; $("exAmount").value = 15000; $("exNote").value = ""; $("exErr").textContent = ""; preview();
  $("exHist").innerHTML = "";
  $("extendDlg").showModal();
  try {
    const { payments } = await api("/v1/admin/customers/" + encodeURIComponent(current.email) + "/payments");
    $("exHist").innerHTML = payments.length ? "<b>History</b>" + payments.map((p) =>
      "<div>"+fmtDate(p.created_at)+" · "+(p.days>0?"+":"")+p.days+" days · "+(p.amount?money(p.amount):"free")+(p.note?" · "+esc(p.note):"")+"</div>").join("") : "";
  } catch {}
}
$("exDays").oninput = preview;
document.querySelectorAll("#extendDlg [data-days]").forEach((b) => b.onclick = () => {
  $("exDays").value = b.dataset.days; $("exAmount").value = b.dataset.amount; preview();
});
$("extendForm").onsubmit = async (e) => {
  e.preventDefault();
  try {
    await api("/v1/admin/customers/" + encodeURIComponent(current.email) + "/extend", { method:"POST",
      body: JSON.stringify({ days: Number($("exDays").value), amount: Number($("exAmount").value), note: $("exNote").value }) });
    $("extendDlg").close(); await load();
  } catch (err) { $("exErr").textContent = err.message; }
};

function openEdit() {
  $("editWho").textContent = current.email;
  $("edName").value = current.name; $("edPhone").value = current.phone; $("edShop").value = current.shop;
  $("edAddress").value = current.address; $("edNotes").value = current.notes; $("edErr").textContent = "";
  $("editDlg").showModal();
}
$("editForm").onsubmit = async (e) => {
  e.preventDefault();
  try {
    await api("/v1/admin/customers/" + encodeURIComponent(current.email) + "/update", { method:"POST", body: JSON.stringify({
      name:$("edName").value, phone:$("edPhone").value, shop:$("edShop").value, address:$("edAddress").value, notes:$("edNotes").value }) });
    $("editDlg").close(); await load();
  } catch (err) { $("edErr").textContent = err.message; }
};

async function toggleBlock() {
  const block = !current.blocked;
  if (block && !confirm("Block " + (current.shop || current.email) + "? Their app locks the next time it goes online.")) return;
  try { await api("/v1/admin/customers/" + encodeURIComponent(current.email) + "/block", { method:"POST", body: JSON.stringify({ blocked: block }) }); await load(); }
  catch (err) { alert(err.message); }
}
document.querySelectorAll("[data-close]").forEach((b) => b.onclick = () => b.closest("dialog").close());

if (token) load().then(() => { $("app").hidden = false; }).catch(() => {}); else showLogin();
setInterval(() => { if (!$("app").hidden && !document.querySelector("dialog[open]")) load().catch(() => {}); }, 30000);
</script>
</body>
</html>`;
