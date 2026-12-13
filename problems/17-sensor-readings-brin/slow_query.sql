EXPLAIN (ANALYZE, BUFFERS)
SELECT sensor_id, count(*) AS cnt, avg(value) AS avg_value
FROM sensor_readings
WHERE recorded_at >= '2025-06-01 00:00:00+00'
  AND recorded_at <  '2025-06-02 00:00:00+00'
GROUP BY sensor_id
ORDER BY sensor_id;
