-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.customers') IS NOT NULL
  AND   to_regclass('public.orders') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM customers) = 1000000
  AND   (SELECT count(*) FROM orders) = 3000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
  id     bigserial PRIMARY KEY,
  email  text NOT NULL UNIQUE,
  name   text NOT NULL
);

CREATE TABLE orders (
  id           bigserial PRIMARY KEY,
  order_no     text NOT NULL UNIQUE,
  customer_id  bigint NOT NULL REFERENCES customers (id),
  total        integer NOT NULL,
  ordered_at   timestamptz NOT NULL
);

CREATE INDEX orders_customer_id_idx ON orders (customer_id);

-- 会員 100万件、注文 300万件
INSERT INTO customers (email, name)
SELECT 'user' || g || '@example.com', 'user_' || g
FROM generate_series(1, 1000000) AS g;

INSERT INTO orders (order_no, customer_id, total, ordered_at)
SELECT
  'ORD-' || lpad(g::text, 8, '0'),
  (g::bigint * 7919) % 1000000 + 1,
  (g::bigint * 31) % 10000 + 100,
  timestamptz '2024-01-01' + ((g::bigint * 104729) % 63072000) * interval '1 second'
FROM generate_series(1, 3000000) AS g;

VACUUM ANALYZE customers;
VACUUM ANALYZE orders;
\endif
