-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.access_logs') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM access_logs) = 8000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS access_logs;

CREATE TABLE access_logs (
  id          bigserial PRIMARY KEY,
  user_id     bigint NOT NULL,
  path        text NOT NULL,
  status      integer NOT NULL,
  created_at  timestamptz NOT NULL
);

CREATE INDEX access_logs_user_id_idx ON access_logs (user_id);

-- アクセスログ 800万件（2025-01-01 〜 2026-12-31 のおよそ24か月分）
INSERT INTO access_logs (user_id, path, status, created_at)
SELECT
  1 + (g::bigint * 7919) % 100000,
  '/api/v1/' || (ARRAY['items','orders','users','search','cart'])[1 + g % 5] || '/' || (g % 1000),
  (ARRAY[200, 200, 200, 200, 301, 404, 500])[1 + g % 7],
  timestamptz '2025-01-01 00:00:00+00' + ((g - 1)::bigint * 730 * 86400 / 8000000) * interval '1 second'
FROM generate_series(1, 8000000) AS g;

VACUUM ANALYZE access_logs;
\endif
