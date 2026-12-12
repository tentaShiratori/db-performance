-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.products') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM products) = 3000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS products;

CREATE TABLE products (
  id          bigserial PRIMARY KEY,
  name        text NOT NULL,
  category_id integer NOT NULL,
  price       integer NOT NULL
);

CREATE INDEX products_category_id_idx ON products (category_id);
CREATE INDEX products_name_idx ON products (name);

-- 商品 300万件。商品名は「形容詞 名詞 管理コード」の形式
INSERT INTO products (name, category_id, price)
SELECT
  (ARRAY['Wireless','Portable','Compact','Premium','Classic','Smart','Eco','Pro'])[1 + g % 8]
    || ' ' ||
  (ARRAY['Mouse','Keyboard','Monitor','Speaker','Charger','Camera','Router','Lamp','Cable','Headset'])[1 + (g / 8) % 10]
    || ' ' ||
  upper(substr(md5(g::text), 1, 8)),
  1 + g % 200,
  500 + (g % 90000)
FROM generate_series(1, 3000000) AS g;

ANALYZE products;
\endif
