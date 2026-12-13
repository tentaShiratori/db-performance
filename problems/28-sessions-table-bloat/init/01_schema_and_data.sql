-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.sessions') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM sessions) = 200000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS sessions;

-- ログインセッション。運用の都合で autovacuum を止めてある
CREATE TABLE sessions (
  id            bigint PRIMARY KEY,
  user_id       bigint NOT NULL,
  status        text NOT NULL,
  data          text NOT NULL,
  last_seen_at  timestamptz NOT NULL
) WITH (autovacuum_enabled = false);

CREATE INDEX sessions_last_seen_at_idx ON sessions (last_seen_at);

-- セッション 20万件
INSERT INTO sessions (id, user_id, status, data, last_seen_at)
SELECT g, 1 + (g * 7) % 100000,
       CASE WHEN g % 10 = 0 THEN 'active' ELSE 'expired' END,
       repeat(md5(g::text), 4),
       timestamptz '2024-06-01 00:00:00+00'
FROM generate_series(1, 200000) AS g;

-- 1か月分のハートビート更新（全セッションの last_seen_at を 30 回更新）
SELECT setseed(0.42);
DO $$
BEGIN
  FOR i IN 1..30 LOOP
    UPDATE sessions
    SET last_seen_at = last_seen_at + interval '1 day',
        status = CASE WHEN random() < 0.1 THEN 'active' ELSE 'expired' END;
    COMMIT;
  END LOOP;
END
$$;

ANALYZE sessions;
\endif
