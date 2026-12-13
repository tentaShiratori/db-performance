EXPLAIN (ANALYZE, BUFFERS)
SELECT id, name, attrs
FROM products
WHERE attrs @> '{"brand": "brand_42", "tags": ["tag_7"]}';
