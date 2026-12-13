EXPLAIN (ANALYZE, BUFFERS)
SELECT
  c.id,
  c.name,
  (SELECT count(*)          FROM orders o WHERE o.customer_id = c.id) AS order_count,
  (SELECT max(o.ordered_at) FROM orders o WHERE o.customer_id = c.id) AS last_ordered_at
FROM customers c
WHERE c.plan = 'premium'
ORDER BY c.id;
