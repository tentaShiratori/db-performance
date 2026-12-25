EXPLAIN (ANALYZE, BUFFERS)
SELECT
  p.category,
  date_trunc('month', s.sold_at AT TIME ZONE 'Asia/Tokyo') AS month,
  count(*) AS orders,
  sum(s.quantity * s.price) AS revenue
FROM sales s
JOIN products p ON p.id = s.product_id
GROUP BY p.category, month
ORDER BY month, revenue DESC;
