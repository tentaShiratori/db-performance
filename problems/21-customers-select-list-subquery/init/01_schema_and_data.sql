-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.customers') IS NOT NULL
  AND   to_regclass('public.orders') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM customers) = 100000
  AND   (SELECT count(*) FROM orders) = 500000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
  id    bigint PRIMARY KEY,
  name  text NOT NULL,
  plan  text NOT NULL
);

CREATE TABLE orders (
  id           bigserial PRIMARY KEY,
  customer_id  bigint NOT NULL,
  amount       integer NOT NULL,
  ordered_at   timestamptz NOT NULL
);

-- 会員 10万件（うち premium は 200人）、注文 50万件
-- id が 1000 の倍数の会員は注文ゼロ（premium の半分はまだ注文していない）
INSERT INTO customers (id, name, plan)
SELECT g, 'customer_' || g, CASE WHEN g % 500 = 0 THEN 'premium' ELSE 'free' END
FROM generate_series(1, 100000) AS g;

INSERT INTO orders (customer_id, amount, ordered_at)
SELECT
  CASE WHEN c % 1000 = 0 THEN c + 1 ELSE c END,
  (g::bigint * 31) % 10000 + 100,
  timestamptz '2025-01-01' + ((g::bigint * 104729) % 31536000) * interval '1 second'
FROM generate_series(1, 500000) AS g
CROSS JOIN LATERAL (SELECT (g::bigint * 7919) % 99999 + 1 AS c) AS x;

VACUUM ANALYZE customers;
VACUUM ANALYZE orders;
\endif
