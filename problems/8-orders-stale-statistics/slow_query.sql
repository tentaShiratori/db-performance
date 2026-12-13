EXPLAIN (ANALYZE, BUFFERS)
SELECT c.region, count(*) AS cnt, sum(o.amount) AS total
FROM orders o
JOIN customers c ON c.id = o.customer_id
WHERE o.status = 'pending'
GROUP BY c.region
ORDER BY total DESC;
