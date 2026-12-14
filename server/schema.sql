-- AtlasIMS licence database (Cloudflare D1). Times are Unix milliseconds.
CREATE TABLE IF NOT EXISTS customers (
  email        TEXT PRIMARY KEY,           -- lower-case Gmail
  name         TEXT NOT NULL DEFAULT '',
  shop         TEXT NOT NULL DEFAULT '',
  phone        TEXT NOT NULL DEFAULT '',
  address      TEXT NOT NULL DEFAULT '',
  plan         TEXT NOT NULL DEFAULT 'trial', -- trial | paid
  blocked      INTEGER NOT NULL DEFAULT 0,
  expires_at   INTEGER NOT NULL,
  notes        TEXT NOT NULL DEFAULT '',
  created_at   INTEGER NOT NULL,
  last_seen    INTEGER NOT NULL,
  platform     TEXT NOT NULL DEFAULT '',
  app_version  TEXT NOT NULL DEFAULT ''
);
CREATE TABLE IF NOT EXISTS devices (
  device_id    TEXT PRIMARY KEY,
  email        TEXT NOT NULL,
  platform     TEXT NOT NULL DEFAULT '',
  app_version  TEXT NOT NULL DEFAULT '',
  first_seen   INTEGER NOT NULL,
  last_seen    INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS devices_email ON devices(email);
CREATE TABLE IF NOT EXISTS payments (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  email        TEXT NOT NULL,
  amount       INTEGER NOT NULL DEFAULT 0,  -- rupees
  days         INTEGER NOT NULL DEFAULT 0,
  note         TEXT NOT NULL DEFAULT '',
  created_at   INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS payments_email ON payments(email);
