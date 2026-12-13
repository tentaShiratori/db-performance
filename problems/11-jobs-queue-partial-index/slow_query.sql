EXPLAIN (ANALYZE, BUFFERS)
SELECT id, payload
FROM jobs
WHERE status = 'queued'
ORDER BY priority DESC, id
LIMIT 20;
