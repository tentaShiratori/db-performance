-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.jobs') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM jobs) = 5000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS jobs;

CREATE TABLE jobs (
  id          bigserial PRIMARY KEY,
  queue       text NOT NULL,
  status      text NOT NULL,
  priority    integer NOT NULL,
  payload     text NOT NULL,
  created_at  timestamptz NOT NULL
);

-- 「status で絞るから」と貼ったインデックス
CREATE INDEX jobs_status_idx ON jobs (status);

-- ジョブ 500万件。ほとんどは done、キュー待ち(queued)は約1%
INSERT INTO jobs (queue, status, priority, payload, created_at)
SELECT
  'default',
  CASE
    WHEN g % 100 = 0 THEN 'queued'
    WHEN g % 1000 = 1 THEN 'running'
    WHEN g % 500 = 2 THEN 'failed'
    ELSE 'done'
  END,
  ((g::bigint * 7919) / 100) % 100,
  'job_payload_' || g,
  timestamptz '2025-01-01' + g * interval '5 seconds'
FROM generate_series(1, 5000000) AS g;

VACUUM ANALYZE jobs;
\endif
