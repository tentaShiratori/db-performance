EXPLAIN (ANALYZE, BUFFERS)
WITH monthly AS (
  SELECT
    user_id,
    date_trunc('month', ordered_at) AS month,
    count(*)    AS cnt,
    sum(amount) AS total
  FROM orders
  GROUP BY user_id, date_trunc('month', ordered_at)
)
SELECT cur.month, cur.cnt, cur.total, prev.total AS prev_year_total
FROM monthly cur
LEFT JOIN monthly prev
  ON prev.user_id = cur.user_id
 AND prev.month   = cur.month - interval '1 year'
WHERE cur.user_id = 4242
ORDER BY cur.month;
