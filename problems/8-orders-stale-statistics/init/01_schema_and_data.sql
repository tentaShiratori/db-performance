-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.customers') IS NOT NULL
  AND to_regclass('public.orders') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM customers) = 200000
  AND (SELECT count(*) FROM orders) = 3001000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customers;

-- 夜間バッチ用テーブル。autovacuum（自動 ANALYZE）は止めてある
CREATE TABLE customers (
  id      bigserial PRIMARY KEY,
  name    text NOT NULL,
  region  text NOT NULL
) WITH (autovacuum_enabled = false);

CREATE TABLE orders (
  id           bigserial PRIMARY KEY,
  customer_id  bigint NOT NULL REFERENCES customers(id),
  status       text NOT NULL,
  amount       integer NOT NULL,
  created_at   timestamptz NOT NULL
) WITH (autovacuum_enabled = false);

CREATE INDEX orders_customer_id_idx ON orders (customer_id);
CREATE INDEX orders_status_idx ON orders (status);

-- 顧客 20万件
INSERT INTO customers (name, region)
SELECT 'customer_' || g,
       (ARRAY['hokkaido','tohoku','kanto','chubu','kansai','chugoku','shikoku','kyushu'])[1 + g % 8]
FROM generate_series(1, 200000) AS g;

-- 稼働初日の注文 1,000件（全部 shipped）。この時点で統計を取る
INSERT INTO orders (customer_id, status, amount, created_at)
SELECT 1 + (g % 200000), 'shipped', 1000 + (g % 5000), timestamptz '2024-01-01'
FROM generate_series(1, 1000) AS g;

ANALYZE customers;
ANALYZE orders;

-- その後の一括取り込み 300万件（約3割が pending）
INSERT INTO orders (customer_id, status, amount, created_at)
SELECT
  1 + (g::bigint * 7919) % 200000,
  CASE WHEN g % 10 < 3 THEN 'pending' ELSE 'shipped' END,
  1000 + (g % 5000),
  timestamptz '2024-01-02' + (g % 600) * interval '1 hour'
FROM generate_series(1, 3000000) AS g;

-- ヒントビット/可視性マップだけ整えておく（統計情報は更新しない）
VACUUM orders;
\endif
