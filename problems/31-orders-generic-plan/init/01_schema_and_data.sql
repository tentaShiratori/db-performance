-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.customers') IS NOT NULL
  AND
  to_regclass('public.orders') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM customers) = 200000
  AND   (SELECT count(*) FROM orders) = 2000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
  id      bigint PRIMARY KEY,
  name    text NOT NULL,
  region  text NOT NULL
);

CREATE TABLE orders (
  id           bigserial PRIMARY KEY,
  tenant_id    bigint NOT NULL,
  customer_id  bigint NOT NULL REFERENCES customers(id),
  amount       bigint NOT NULL,
  created_at   timestamptz NOT NULL
);

CREATE INDEX orders_tenant_id_idx ON orders (tenant_id);

-- 顧客 20万件
INSERT INTO customers (id, name, region)
SELECT g, 'customer_' || g,
       (ARRAY['hokkaido','tohoku','kanto','chubu','kansai','chugoku','shikoku','kyushu'])[1 + (g / 7) % 8]
FROM generate_series(1, 200000) AS g;

-- 注文 200万件。半分は大口テナント(tenant_id = 1)、残りは 1万テナントに薄く分散
INSERT INTO orders (tenant_id, customer_id, amount, created_at)
SELECT
  CASE WHEN g % 2 = 0 THEN 1 ELSE 2 + (g::bigint * 7919) % 10000 END,
  1 + (g::bigint * 104729) % 200000,
  100 + (g::bigint * 31) % 9900,
  timestamptz '2024-01-01 00:00:00+00' + g * interval '10 seconds'
FROM generate_series(1, 2000000) AS g;

VACUUM ANALYZE customers, orders;
\endif
