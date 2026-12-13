EXPLAIN (ANALYZE, BUFFERS)
SELECT u.id, u.name
FROM users u
WHERE u.id NOT IN (SELECT o.user_id FROM orders o)
ORDER BY u.id;
