-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.accounts') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM accounts) = 10
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS accounts;

CREATE TABLE accounts (
  id       bigint PRIMARY KEY,
  balance  bigint NOT NULL CHECK (balance >= 0)
);

-- 口座 10件（全部の残高の合計は 10,000,000 のまま保たれるべき）
INSERT INTO accounts (id, balance)
SELECT g, 1000000
FROM generate_series(1, 10) AS g;

ANALYZE accounts;
\endif
