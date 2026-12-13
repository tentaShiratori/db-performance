EXPLAIN (ANALYZE, BUFFERS)
SELECT s.id, s.name, o.id AS order_id, o.total, o.created_at
FROM shops s
CROSS JOIN LATERAL (
  SELECT id, total, created_at
  FROM orders
  WHERE orders.shop_id = s.id
  ORDER BY created_at DESC
  LIMIT 1
) o
ORDER BY s.id;
