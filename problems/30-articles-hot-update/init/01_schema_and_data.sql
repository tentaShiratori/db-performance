-- 件数が期待どおりなら何もしない（再実行でデータを変えず、後から足したインデックスも残す）
SELECT (
  to_regclass('public.articles') IS NOT NULL
)::int AS tables_exist \gset

\if :tables_exist
SELECT (
  (SELECT count(*) FROM articles) = 200000
)::int AS already_loaded \gset
\else
\set already_loaded 0
\endif

\if :already_loaded
\else
DROP TABLE IF EXISTS articles;

CREATE TABLE articles (
  id          bigint PRIMARY KEY,
  author_id   bigint NOT NULL,
  title       text NOT NULL,
  body        text NOT NULL,
  view_count  bigint NOT NULL DEFAULT 0,
  viewed_at   timestamptz,
  created_at  timestamptz NOT NULL
);

CREATE INDEX articles_author_id_created_at_idx ON articles (author_id, created_at);
CREATE INDEX articles_viewed_at_idx ON articles (viewed_at);

-- 記事 20万件
INSERT INTO articles (id, author_id, title, body, view_count, viewed_at, created_at)
SELECT g, 1 + (g * 7) % 5000, 'article_' || g, repeat(md5(g::text), 6), 0, NULL,
       timestamptz '2024-01-01 00:00:00+00' + g * interval '1 minute'
FROM generate_series(1, 200000) AS g;

VACUUM ANALYZE articles;
\endif
