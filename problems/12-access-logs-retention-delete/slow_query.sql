-- 保持期間（直近23か月）を過ぎた最古1か月分を消す。計測だけしたいので最後に ROLLBACK する
BEGIN;

EXPLAIN (ANALYZE, BUFFERS)
DELETE FROM access_logs
WHERE created_at < timestamptz '2025-02-01 00:00:00+00';

ROLLBACK;
