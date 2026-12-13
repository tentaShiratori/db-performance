-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.payments') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM payments) = 2000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS payments;

-- 夜間バッチでまとめて書き込むテーブルなので autovacuum は止めてある
CREATE TABLE payments (
  id           bigserial PRIMARY KEY,
  merchant_id  integer NOT NULL,
  amount       integer NOT NULL,
  paid_at      timestamptz NOT NULL,
  memo         text NOT NULL
) WITH (autovacuum_enabled = false);

-- 「merchant_id で絞るから」と貼ったインデックス
CREATE INDEX payments_merchant_id_idx ON payments (merchant_id);

-- 決済 200万件（加盟店 1000、memo が長いので1行が太い）
INSERT INTO payments (merchant_id, amount, paid_at, memo)
SELECT
  (g::bigint * 7919) % 1000 + 1,
  (g::bigint * 37) % 50000 + 100,
  timestamptz '2025-01-01' + ((g::bigint * 104729) % 31536000) * interval '1 second',
  'memo_' || g || '_' || repeat('x', 200)
FROM generate_series(1, 2000000) AS g;

ANALYZE payments;
\endif
