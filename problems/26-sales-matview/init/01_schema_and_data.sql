-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.products') IS NOT NULL
  AND
  to_regclass('public.sales') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM products) = 2000
  AND   (SELECT count(*) FROM sales) = 4000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS sales;
DROP TABLE IF EXISTS products;

CREATE TABLE products (
  id        bigint PRIMARY KEY,
  name      text NOT NULL,
  category  text NOT NULL
);

CREATE TABLE sales (
  id          bigserial PRIMARY KEY,
  product_id  bigint NOT NULL REFERENCES products(id),
  quantity    integer NOT NULL,
  price       integer NOT NULL,
  sold_at     timestamptz NOT NULL
);

CREATE INDEX sales_product_id_idx ON sales (product_id);
CREATE INDEX sales_sold_at_idx ON sales (sold_at);

-- 商品 2,000件（20カテゴリ）
INSERT INTO products (id, name, category)
SELECT g, 'product_' || g, 'category_' || (g % 20)
FROM generate_series(1, 2000) AS g;

-- 売上 400万件（2024年の1年分）
INSERT INTO sales (product_id, quantity, price, sold_at)
SELECT
  1 + (g::bigint * 7919) % 2000,
  1 + g % 5,
  100 + (g::bigint * 31) % 9900,
  timestamptz '2024-01-01 00:00:00+00' + (g::bigint * 7) % 31536000 * interval '1 second'
FROM generate_series(1, 4000000) AS g;

VACUUM ANALYZE products, sales;
\endif
