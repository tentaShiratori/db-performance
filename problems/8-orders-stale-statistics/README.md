# 問題8: 統計情報（再現環境）

問題文: https://github.com/tentaShiratori/db-performance/issues/8

## 起動

リポジトリルートで共有 PostgreSQL を起動する。

```sh
docker compose up -d
docker compose logs -f db   # 「database system is ready to accept connections」が出るまで待つ
```

## 初期化

問題用データベース `8-orders-stale-statistics` を作り、スキーマとデータを投入する（データ生成に少し時間がかかる）。

```sh
mise run problem8-init
```

## 接続

```sh
docker compose exec db psql -U postgres -d "8-orders-stale-statistics"
```

統計の状態確認:

```sql
SELECT relname, last_analyze, last_autoanalyze, n_mod_since_analyze FROM pg_stat_user_tables WHERE relname IN ('customers','orders');
```

## 遅いクエリを実行

```sh
mise run problem8-run
```

## リセット（データを作り直す）

```sh
docker compose exec -T db psql -U postgres -d postgres -c 'DROP DATABASE IF EXISTS "8-orders-stale-statistics"'
mise run problem8-init
```

共有 DB ごと消す場合:

```sh
docker compose down -v
docker compose up -d
mise run problem8-init
```
