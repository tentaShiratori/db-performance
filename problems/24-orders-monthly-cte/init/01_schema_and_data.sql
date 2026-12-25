-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.orders') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM orders) = 2000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS orders;

CREATE TABLE orders (
  id          bigserial PRIMARY KEY,
  user_id     bigint NOT NULL,
  amount      integer NOT NULL,
  ordered_at  timestamptz NOT NULL
);

CREATE INDEX orders_user_id_idx ON orders (user_id);

-- 注文 200万件（会員 4万人、2024〜2025年の2年分）
INSERT INTO orders (user_id, amount, ordered_at)
SELECT
  (g::bigint * 7919) % 40000 + 1,
  (g::bigint * 31) % 10000 + 100,
  timestamptz '2024-01-01' + ((g::bigint * 104729) % 63072000) * interval '1 second'
FROM generate_series(1, 2000000) AS g;

VACUUM ANALYZE orders;
\endif
