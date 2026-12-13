-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.counters') IS NOT NULL
  AND
  to_regclass('public.sales') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM counters) = 1000
  AND   (SELECT count(*) FROM sales) = 500000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS report_runs;
DROP TABLE IF EXISTS counters;
DROP TABLE IF EXISTS sales;

CREATE TABLE counters (
  id     bigint PRIMARY KEY,
  value  bigint NOT NULL
);

CREATE TABLE sales (
  id      bigserial PRIMARY KEY,
  amount  bigint NOT NULL
);

CREATE TABLE report_runs (
  id           bigserial PRIMARY KEY,
  started_at   timestamptz NOT NULL,
  finished_at  timestamptz,
  total        bigint
);

-- カウンタ 1,000件
INSERT INTO counters (id, value)
SELECT g, 0 FROM generate_series(1, 1000) AS g;

-- 売上 50万件
INSERT INTO sales (amount)
SELECT 100 + (g::bigint * 31) % 9900 FROM generate_series(1, 500000) AS g;

VACUUM ANALYZE counters, sales;
\endif
