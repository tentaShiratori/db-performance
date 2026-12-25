-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.point_histories') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM point_histories) = 5000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS point_histories;

CREATE TABLE point_histories (
  id          bigserial PRIMARY KEY,
  user_id     bigint NOT NULL,
  points      integer NOT NULL,
  reason      text NOT NULL,
  created_at  timestamptz NOT NULL
);

-- 「user_id で引くから」と貼ったインデックス
CREATE INDEX point_histories_user_id_idx ON point_histories (user_id);

-- ポイント履歴 500万件（会員 50万人）
INSERT INTO point_histories (user_id, points, reason, created_at)
SELECT
  (g::bigint * 7919) % 500000 + 1,
  (g % 50) * 10 - 100,
  (ARRAY['purchase', 'campaign', 'expire', 'refund'])[g % 4 + 1],
  timestamptz '2024-01-01' + ((g::bigint * 104729) % 63072000) * interval '1 second'
FROM generate_series(1, 5000000) AS g;

VACUUM ANALYZE point_histories;
\endif
