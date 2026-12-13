-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.users') IS NOT NULL
  AND   to_regclass('public.orders') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM users) = 5000
  AND   (SELECT count(*) FROM orders) = 300000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS users;

CREATE TABLE users (
  id    bigint PRIMARY KEY,
  name  text NOT NULL
);

-- ゲスト注文の仕様が検討中なので user_id は NULL 可にしてある（今は NULL は入っていない）
CREATE TABLE orders (
  id          bigserial PRIMARY KEY,
  user_id     bigint,
  total       integer NOT NULL,
  ordered_at  timestamptz NOT NULL
);

CREATE INDEX orders_user_id_idx ON orders (user_id);

-- 会員 5000件、注文 30万件。id が 100 の倍数の会員（50人）はまだ一度も注文していない
INSERT INTO users (id, name)
SELECT g, 'user_' || g
FROM generate_series(1, 5000) AS g;

INSERT INTO orders (user_id, total, ordered_at)
SELECT
  u.id,
  (g::bigint * 31) % 10000 + 100,
  timestamptz '2025-01-01' + ((g::bigint * 104729) % 31536000) * interval '1 second'
FROM generate_series(1, 300000) AS g
CROSS JOIN LATERAL (
  SELECT ((g::bigint * 7919) % 4950) AS k
) AS x
CROSS JOIN LATERAL (
  SELECT x.k + x.k / 99 + 1 AS id
) AS u;

VACUUM ANALYZE users;
VACUUM ANALYZE orders;
\endif
