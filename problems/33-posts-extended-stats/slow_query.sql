EXPLAIN (ANALYZE, BUFFERS)
SELECT id, title, created_at
FROM posts
WHERE status = 'archived'
  AND is_pinned
ORDER BY created_at DESC
LIMIT 10;
