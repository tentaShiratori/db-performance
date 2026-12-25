EXPLAIN (ANALYZE, BUFFERS)
SELECT
  pf.name   AS prefecture,
  cat.name  AS category,
  b.name    AS brand,
  count(DISTINCT o.id)                 AS orders,
  count(DISTINCT cu.id)                AS customers,
  count(DISTINCT st.id)                AS staff,
  sum(oi.quantity * oi.unit_price)     AS sales
FROM order_items oi
JOIN orders      o   ON o.id   = oi.order_id
JOIN customers   cu  ON cu.id  = o.customer_id
JOIN products    p   ON p.id   = oi.product_id
JOIN brands      b   ON b.id   = p.brand_id
JOIN categories  cat ON cat.id = p.category_id
JOIN stores      s   ON s.id   = o.store_id
JOIN prefectures pf  ON pf.id  = s.prefecture_id
JOIN staff       st  ON st.id  = o.staff_id
JOIN campaigns   cp  ON cp.id  = o.campaign_id
WHERE cp.code = 'CP2025-042'
GROUP BY pf.name, cat.name, b.name
ORDER BY sales DESC
LIMIT 20;
