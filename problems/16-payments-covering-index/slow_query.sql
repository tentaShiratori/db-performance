EXPLAIN (ANALYZE, BUFFERS)
SELECT paid_at::date AS day, count(*) AS cnt, sum(amount) AS total
FROM payments
WHERE merchant_id BETWEEN 1 AND 20
GROUP BY paid_at::date
ORDER BY day;
