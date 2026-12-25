-- アプリのドライバが会員IDを numeric でバインドしてくる（123456::numeric の部分）
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, points, reason, created_at
FROM point_histories
WHERE user_id = 123456::numeric
ORDER BY created_at DESC;
