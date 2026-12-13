-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.shops') IS NOT NULL
  AND   to_regclass('public.orders') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM shops) = 1000
  AND   (SELECT count(*) FROM orders) = 1000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS shops;

CREATE TABLE shops (
  id    integer PRIMARY KEY,
  name  text NOT NULL
);

CREATE TABLE orders (
  id          bigserial PRIMARY KEY,
  shop_id     integer NOT NULL REFERENCES shops (id),
  total       integer NOT NULL,
  created_at  timestamptz NOT NULL
);

-- 「shop_id で引くから」と貼ったインデックス
CREATE INDEX orders_shop_id_idx ON orders (shop_id);

-- 店舗 1000件、注文 100万件（1店舗あたり約1000件、時刻はバラバラに入っている）
INSERT INTO shops (id, name)
SELECT g, 'shop_' || g
FROM generate_series(1, 1000) AS g;

INSERT INTO orders (shop_id, total, created_at)
SELECT
  (g::bigint * 7919) % 1000 + 1,
  (g::bigint * 31) % 10000 + 100,
  timestamptz '2025-01-01' + ((g::bigint * 104729) % 31536000) * interval '1 second'
FROM generate_series(1, 1000000) AS g;

ANALYZE shops;
ANALYZE orders;
\endif
