-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.users') IS NOT NULL
  AND to_regclass('public.posts') IS NOT NULL
  AND to_regclass('public.comments') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM users) = 100000
  AND (SELECT count(*) FROM posts) = 1000000
  AND (SELECT count(*) FROM comments) = 3000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS comments;
DROP TABLE IF EXISTS posts;
DROP TABLE IF EXISTS users;

CREATE TABLE users (
  id    bigserial PRIMARY KEY,
  name  text NOT NULL
);

CREATE TABLE posts (
  id          bigserial PRIMARY KEY,
  user_id     bigint NOT NULL REFERENCES users(id),
  title       text NOT NULL,
  created_at  timestamptz NOT NULL
);

CREATE TABLE comments (
  id          bigserial PRIMARY KEY,
  post_id     bigint NOT NULL REFERENCES posts(id),
  body        text NOT NULL,
  created_at  timestamptz NOT NULL
);

CREATE INDEX posts_created_at_idx ON posts (created_at);
CREATE INDEX comments_post_id_idx ON comments (post_id);

-- ユーザー 10万件
INSERT INTO users (name)
SELECT 'user_' || g
FROM generate_series(1, 100000) AS g;

-- 投稿 100万件
INSERT INTO posts (user_id, title, created_at)
SELECT
  1 + (g::bigint * 7919) % 100000,
  'post_title_' || g,
  timestamptz '2024-01-01 00:00:00+00' + g * interval '10 seconds'
FROM generate_series(1, 1000000) AS g;

-- コメント 300万件
INSERT INTO comments (post_id, body, created_at)
SELECT
  1 + (g::bigint * 104729) % 1000000,
  'comment_body_' || g,
  timestamptz '2024-01-01 00:00:00+00' + g * interval '3 seconds'
FROM generate_series(1, 3000000) AS g;

VACUUM ANALYZE users, posts, comments;
\endif
