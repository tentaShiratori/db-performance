-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.users') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM users) = 5000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS users;

CREATE TABLE users (
  id          bigserial PRIMARY KEY,
  email       text NOT NULL,
  name        text NOT NULL,
  created_at  timestamptz NOT NULL
);

-- 「email で探すから」と貼った一意インデックス
CREATE UNIQUE INDEX users_email_key ON users (email);

-- メールアドレス 500万件（大文字小文字バラバラで登録されている）
INSERT INTO users (email, name, created_at)
SELECT
  CASE g % 3
    WHEN 0 THEN 'User' || g || '@Example.com'
    WHEN 1 THEN 'user' || g || '@example.com'
    ELSE        'USER' || g || '@EXAMPLE.COM'
  END,
  'user_' || g,
  timestamptz '2020-01-01' + (g % 1500) * interval '1 day'
FROM generate_series(1, 5000000) AS g;

ANALYZE users;
\endif
