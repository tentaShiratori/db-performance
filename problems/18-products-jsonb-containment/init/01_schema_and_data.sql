-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.products') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM products) = 2000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS products;

CREATE TABLE products (
  id     bigserial PRIMARY KEY,
  name   text NOT NULL,
  attrs  jsonb NOT NULL
);

-- 商品 200万件。属性は jsonb にまとめて入っている
INSERT INTO products (name, attrs)
SELECT
  'product_' || g,
  jsonb_build_object(
    'brand', 'brand_' || (g % 500),
    'color', (ARRAY['red', 'blue', 'green', 'black', 'white'])[g % 5 + 1],
    'size',  (ARRAY['S', 'M', 'L', 'XL'])[g % 4 + 1],
    'tags',  jsonb_build_array('tag_' || (g % 97), 'tag_' || (g % 89))
  )
FROM generate_series(1, 2000000) AS g;

VACUUM ANALYZE products;
\endif
