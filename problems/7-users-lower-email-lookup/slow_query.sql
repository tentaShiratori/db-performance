EXPLAIN (ANALYZE, BUFFERS)
SELECT id, name, created_at
FROM users
WHERE lower(email) = lower('User1234567@Example.com');
