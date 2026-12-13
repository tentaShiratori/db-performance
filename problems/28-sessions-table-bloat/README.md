# 問題28: テーブル肥大化（再現環境）

問題文: https://github.com/tentaShiratori/db-performance/issues/28

## 起動

リポジトリルートで共有 PostgreSQL を起動する。

```sh
docker compose up -d
docker compose logs -f db   # 「database system is ready to accept connections」が出るまで待つ
```

## 初期化

問題用データベース `28-sessions-table-bloat` を作り、スキーマとデータを投入する（全行の UPDATE を30回流すので1〜2分かかる）。

```sh
mise run problem28-init
```

## 接続

```sh
docker compose exec db psql -U postgres -d "28-sessions-table-bloat"
```

サイズと死んだ行の確認:

```sql
SELECT pg_size_pretty(pg_table_size('sessions')), n_live_tup, n_dead_tup FROM pg_stat_user_tables WHERE relname = 'sessions';
```

## 遅いクエリを実行

```sh
mise run problem28-run
```

## リセット（データを作り直す）

```sh
docker compose exec -T db psql -U postgres -d postgres -c 'DROP DATABASE IF EXISTS "28-sessions-table-bloat"'
mise run problem28-init
```

共有 DB ごと消す場合:

```sh
docker compose down -v
docker compose up -d
mise run problem28-init
```
