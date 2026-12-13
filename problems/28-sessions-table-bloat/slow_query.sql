EXPLAIN (ANALYZE, BUFFERS)
SELECT status, count(*)
FROM sessions
GROUP BY status;
