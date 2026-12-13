-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.page_views') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM page_views) = 5000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS page_views;

CREATE TABLE page_views (
  id          bigserial PRIMARY KEY,
  user_id     bigint NOT NULL,
  path        text NOT NULL,
  user_agent  text NOT NULL,
  viewed_at   timestamptz NOT NULL
);

-- PV 500万件
INSERT INTO page_views (user_id, path, user_agent, viewed_at)
SELECT
  1 + (g::bigint * 7919) % 300000,
  '/articles/' || (g % 50000) || '?ref=' || md5(g::text),
  'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/' || (100 + g % 40),
  timestamptz '2024-01-01 00:00:00+00' + g * interval '5 seconds'
FROM generate_series(1, 5000000) AS g;

VACUUM ANALYZE page_views;
\endif
