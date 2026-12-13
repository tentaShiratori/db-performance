-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.sensor_readings') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM sensor_readings) = 10000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS sensor_readings;

-- センサーの計測値。追記しかしない（UPDATE / DELETE なし）
CREATE TABLE sensor_readings (
  id           bigserial PRIMARY KEY,
  sensor_id    integer NOT NULL,
  recorded_at  timestamptz NOT NULL,
  value        double precision NOT NULL
);

-- 計測値 1000万件（センサー100台、3秒ごとに時刻順で追記された想定。約1年分）
INSERT INTO sensor_readings (sensor_id, recorded_at, value)
SELECT
  g % 100 + 1,
  timestamptz '2025-01-01' + g * interval '3 seconds',
  (g % 1000) / 10.0
FROM generate_series(1, 10000000) AS g;

VACUUM ANALYZE sensor_readings;
\endif
