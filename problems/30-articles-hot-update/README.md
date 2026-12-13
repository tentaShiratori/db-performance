# 問題30: HOT更新（再現環境）

問題文: https://github.com/tentaShiratori/db-performance/issues/30

## 起動

リポジトリルートで共有 PostgreSQL を起動する。

```sh
docker compose up -d
docker compose logs -f db   # 「database system is ready to accept connections」が出るまで待つ
```

## 初期化

問題用データベース `30-articles-hot-update` を作り、スキーマとデータを投入する。

```sh
mise run problem30-init
```

## 接続

```sh
docker compose exec db psql -U postgres -d "30-articles-hot-update"
```

`problem30-run` は計測条件をそろえるため、最初に `VACUUM FULL articles` でテーブルを詰め直してから UPDATE を流す（データの中身は `view_count` / `viewed_at` 以外変わらない）。

## 遅いクエリを実行

```sh
mise run problem30-run
```

## リセット（データを作り直す）

```sh
docker compose exec -T db psql -U postgres -d postgres -c 'DROP DATABASE IF EXISTS "30-articles-hot-update"'
mise run problem30-init
```

共有 DB ごと消す場合:

```sh
docker compose down -v
docker compose up -d
mise run problem30-init
```
