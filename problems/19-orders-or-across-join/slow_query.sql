EXPLAIN (ANALYZE, BUFFERS)
SELECT o.id, o.order_no, o.total, o.ordered_at, c.email, c.name
FROM orders o
JOIN customers c ON c.id = o.customer_id
WHERE o.order_no = 'ORD-00123456'
   OR c.email = 'user4242@example.com'
ORDER BY o.ordered_at DESC;
