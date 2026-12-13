EXPLAIN (ANALYZE, BUFFERS)
SELECT user_id,
       count(*) AS events,
       sum(length(payload)) AS bytes,
       max(created_at) AS last_seen
FROM events
GROUP BY user_id
HAVING count(*) >= 3
ORDER BY user_id;
