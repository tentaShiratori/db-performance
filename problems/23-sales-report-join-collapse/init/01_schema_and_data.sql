-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.prefectures') IS NOT NULL
  AND   to_regclass('public.stores') IS NOT NULL
  AND   to_regclass('public.staff') IS NOT NULL
  AND   to_regclass('public.categories') IS NOT NULL
  AND   to_regclass('public.brands') IS NOT NULL
  AND   to_regclass('public.products') IS NOT NULL
  AND   to_regclass('public.customers') IS NOT NULL
  AND   to_regclass('public.campaigns') IS NOT NULL
  AND   to_regclass('public.orders') IS NOT NULL
  AND   to_regclass('public.order_items') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM prefectures) = 47
  AND   (SELECT count(*) FROM stores) = 2000
  AND   (SELECT count(*) FROM staff) = 20000
  AND   (SELECT count(*) FROM categories) = 100
  AND   (SELECT count(*) FROM brands) = 1000
  AND   (SELECT count(*) FROM products) = 50000
  AND   (SELECT count(*) FROM customers) = 200000
  AND   (SELECT count(*) FROM campaigns) = 500
  AND   (SELECT count(*) FROM orders) = 1000000
  AND   (SELECT count(*) FROM order_items) = 3000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS campaigns;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS brands;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS staff;
DROP TABLE IF EXISTS stores;
DROP TABLE IF EXISTS prefectures;

CREATE TABLE prefectures (id integer PRIMARY KEY, name text NOT NULL);
CREATE TABLE stores      (id integer PRIMARY KEY, name text NOT NULL, prefecture_id integer NOT NULL REFERENCES prefectures (id));
CREATE TABLE staff       (id integer PRIMARY KEY, name text NOT NULL, store_id integer NOT NULL REFERENCES stores (id));
CREATE TABLE categories  (id integer PRIMARY KEY, name text NOT NULL);
CREATE TABLE brands      (id integer PRIMARY KEY, name text NOT NULL);
CREATE TABLE products (
  id           integer PRIMARY KEY,
  name         text NOT NULL,
  brand_id     integer NOT NULL REFERENCES brands (id),
  category_id  integer NOT NULL REFERENCES categories (id)
);
CREATE TABLE customers   (id integer PRIMARY KEY, name text NOT NULL);
CREATE TABLE campaigns   (id integer PRIMARY KEY, code text NOT NULL UNIQUE);
CREATE TABLE orders (
  id           bigint PRIMARY KEY,
  customer_id  integer NOT NULL REFERENCES customers (id),
  store_id     integer NOT NULL REFERENCES stores (id),
  staff_id     integer NOT NULL REFERENCES staff (id),
  campaign_id  integer NOT NULL REFERENCES campaigns (id),
  ordered_at   timestamptz NOT NULL
);
CREATE TABLE order_items (
  id          bigserial PRIMARY KEY,
  order_id    bigint NOT NULL REFERENCES orders (id),
  product_id  integer NOT NULL REFERENCES products (id),
  quantity    integer NOT NULL,
  unit_price  integer NOT NULL
);

-- 外部キーの列にはひととおりインデックスがある
CREATE INDEX orders_customer_id_idx      ON orders (customer_id);
CREATE INDEX orders_store_id_idx         ON orders (store_id);
CREATE INDEX orders_staff_id_idx         ON orders (staff_id);
CREATE INDEX orders_campaign_id_idx      ON orders (campaign_id);
CREATE INDEX order_items_order_id_idx    ON order_items (order_id);
CREATE INDEX order_items_product_id_idx  ON order_items (product_id);

-- マスタ類
INSERT INTO prefectures SELECT g, 'pref_' || g FROM generate_series(1, 47) AS g;
INSERT INTO stores      SELECT g, 'store_' || g, g % 47 + 1 FROM generate_series(1, 2000) AS g;
INSERT INTO staff       SELECT g, 'staff_' || g, g % 2000 + 1 FROM generate_series(1, 20000) AS g;
INSERT INTO categories  SELECT g, 'category_' || g FROM generate_series(1, 100) AS g;
INSERT INTO brands      SELECT g, 'brand_' || g FROM generate_series(1, 1000) AS g;
INSERT INTO products    SELECT g, 'product_' || g, g % 1000 + 1, g % 100 + 1 FROM generate_series(1, 50000) AS g;
INSERT INTO customers   SELECT g, 'customer_' || g FROM generate_series(1, 200000) AS g;
INSERT INTO campaigns   SELECT g, 'CP2025-' || lpad(g::text, 3, '0') FROM generate_series(1, 500) AS g;

-- 注文 100万件（1キャンペーンあたり約2000件）、明細 300万件
INSERT INTO orders (id, customer_id, store_id, staff_id, campaign_id, ordered_at)
SELECT
  g,
  (g * 7919) % 200000 + 1,
  (g * 31) % 2000 + 1,
  (g * 131) % 20000 + 1,
  (g * 17) % 500 + 1,
  timestamptz '2025-01-01' + ((g * 104729) % 31536000) * interval '1 second'
FROM generate_series(1::bigint, 1000000) AS g;

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT
  (g - 1) / 3 + 1,
  (g * 7919) % 50000 + 1,
  g % 5 + 1,
  (g * 37) % 5000 + 100
FROM generate_series(1::bigint, 3000000) AS g;

VACUUM ANALYZE;
\endif
