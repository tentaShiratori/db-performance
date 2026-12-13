-- このテーブルは problem34-run が毎回 TRUNCATE してから流し込む。テーブルがあれば何もしない
SELECT (to_regclass('public.imported_orders') IS NOT NULL)::int AS already_loaded \gset

\if :already_loaded
\else
CREATE TABLE imported_orders (
  id           bigint PRIMARY KEY,
  customer_id  bigint NOT NULL,
  amount       bigint NOT NULL,
  note         text NOT NULL,
  created_at   timestamptz NOT NULL
);

CREATE INDEX imported_orders_customer_id_idx ON imported_orders (customer_id);
\endif
