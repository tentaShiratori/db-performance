-- 「記事が読まれた」ときの更新を 5 ラウンド流して、HOT 更新率・サイズ・時間を測る
-- 計測条件をそろえるため、毎回テーブルを今の設定で詰め直してから始める
\set QUIET on
\pset footer off
VACUUM FULL articles;
SELECT pg_stat_force_next_flush();
SELECT n_tup_upd AS upd0, n_tup_hot_upd AS hot0 FROM pg_stat_user_tables WHERE relname = 'articles' \gset
SELECT pg_table_size('articles') AS heap0, pg_indexes_size('articles') AS idx0 \gset
SELECT clock_timestamp() AS t0 \gset

UPDATE articles SET view_count = view_count + 1, viewed_at = now() WHERE id % 50 = 1;
UPDATE articles SET view_count = view_count + 1, viewed_at = now() WHERE id % 50 = 2;
UPDATE articles SET view_count = view_count + 1, viewed_at = now() WHERE id % 50 = 3;
UPDATE articles SET view_count = view_count + 1, viewed_at = now() WHERE id % 50 = 4;
UPDATE articles SET view_count = view_count + 1, viewed_at = now() WHERE id % 50 = 5;
UPDATE articles SET view_count = view_count + 1, viewed_at = now() WHERE id % 50 = 1;
UPDATE articles SET view_count = view_count + 1, viewed_at = now() WHERE id % 50 = 2;
UPDATE articles SET view_count = view_count + 1, viewed_at = now() WHERE id % 50 = 3;
UPDATE articles SET view_count = view_count + 1, viewed_at = now() WHERE id % 50 = 4;
UPDATE articles SET view_count = view_count + 1, viewed_at = now() WHERE id % 50 = 5;

SELECT round(extract(epoch FROM clock_timestamp() - :'t0'::timestamptz) * 1000) AS elapsed_ms \gset
SELECT pg_stat_force_next_flush();
SELECT pg_sleep(0.2);
SELECT
  :elapsed_ms AS elapsed_ms,
  n_tup_upd - :upd0 AS updates,
  n_tup_hot_upd - :hot0 AS hot_updates,
  round(100.0 * (n_tup_hot_upd - :hot0) / nullif(n_tup_upd - :upd0, 0), 1) AS hot_pct,
  pg_size_pretty(pg_table_size('articles') - :heap0) AS heap_growth,
  pg_size_pretty(pg_indexes_size('articles') - :idx0) AS index_growth
FROM pg_stat_user_tables WHERE relname = 'articles';
