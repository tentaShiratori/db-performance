-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.posts') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM posts) = 3000000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS posts;

CREATE TABLE posts (
  id          bigserial PRIMARY KEY,
  author_id   bigint NOT NULL,
  status      text NOT NULL,      -- 'published' / 'archived'
  is_pinned   boolean NOT NULL,
  title       text NOT NULL,
  created_at  timestamptz NOT NULL
);

CREATE INDEX posts_created_at_idx ON posts (created_at);
CREATE INDEX posts_is_pinned_idx ON posts (is_pinned);

-- 投稿 300万件。半分は archived。ピン留めは約0.4%で、公開中の投稿にしか付かない
-- （ただし移行前の古いデータに「archived かつピン留め」が 30件だけ残っている）
INSERT INTO posts (author_id, status, is_pinned, title, created_at)
SELECT
  1 + (g::bigint * 7919) % 50000,
  CASE WHEN g <= 30 THEN 'archived'
       WHEN g % 2 = 0 THEN 'archived' ELSE 'published' END,
  CASE WHEN g <= 30 THEN true
       WHEN g % 2 = 1 AND g % 500 < 4 THEN true ELSE false END,
  'post_' || g,
  timestamptz '2020-01-01 00:00:00+00' + g * interval '1 minute'
FROM generate_series(1, 3000000) AS g;

VACUUM ANALYZE posts;
\endif
