-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.events') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM events) = 3000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS events;

CREATE TABLE events (
  id          bigserial PRIMARY KEY,
  user_id     bigint NOT NULL,
  event_type  text NOT NULL,
  payload     text NOT NULL,
  created_at  timestamptz NOT NULL
);

-- イベント 300万件（ユーザー 100万人）
INSERT INTO events (user_id, event_type, payload, created_at)
SELECT
  1 + (g::bigint * 7919) % 1000000,
  (ARRAY['view','click','cart','purchase'])[1 + g % 4],
  md5(g::text),
  timestamptz '2024-01-01 00:00:00+00' + (g::bigint * 13) % 31536000 * interval '1 second'
FROM generate_series(1, 3000000) AS g;

VACUUM ANALYZE events;
\endif
