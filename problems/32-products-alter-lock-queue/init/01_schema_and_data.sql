-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.products') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM products) = 100000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS products;

CREATE TABLE products (
  id     bigint PRIMARY KEY,
  name   text NOT NULL,
  price  bigint NOT NULL
);

-- 商品 10万件
INSERT INTO products (id, name, price)
SELECT g, 'product_' || g, 100 + (g * 31) % 9900
FROM generate_series(1, 100000) AS g;

VACUUM ANALYZE products;
\endif
