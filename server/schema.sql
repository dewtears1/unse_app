-- K-pop idol 운세 프리미엄 서버 DB (여러 번 실행해도 안전)
CREATE TABLE IF NOT EXISTS fortunes (
  device_id TEXT NOT NULL,
  date TEXT NOT NULL,
  body TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (device_id, date)
);
CREATE TABLE IF NOT EXISTS usage (
  device_id TEXT NOT NULL,
  date TEXT NOT NULL,
  kind TEXT NOT NULL,
  count INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (device_id, date, kind)
);
CREATE TABLE IF NOT EXISTS daily_total (
  date TEXT PRIMARY KEY,
  count INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS subscriptions (
  device_id TEXT PRIMARY KEY,
  purchase_token TEXT,
  product_id TEXT,
  expires_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
