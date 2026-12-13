# 問題18: GINインデックス（再現環境）

問題文: https://github.com/tentaShiratori/db-performance/issues/18

## 起動

リポジトリルートで共有 PostgreSQL を起動する。

```sh
docker compose up -d
docker compose logs -f db   # 「database system is ready to accept connections」が出るまで待つ
```

## 初期化

問題用データベース `18-products-jsonb-containment` を作り、スキーマとデータを投入する（データ生成に少し時間がかかる）。

```sh
mise run problem18-init
```

## 接続

```sh
docker compose exec db psql -U postgres -d "18-products-jsonb-containment"
```

行数確認:

```sql
SELECT relname, reltuples FROM pg_class WHERE relname IN ('products');
```

## 遅いクエリを実行

```sh
mise run problem18-run
```

## リセット（データを作り直す）

```sh
docker compose exec -T db psql -U postgres -d postgres -c 'DROP DATABASE IF EXISTS "18-products-jsonb-containment"'
mise run problem18-init
```

共有 DB ごと消す場合:

```sh
docker compose down -v
docker compose up -d
mise run problem18-init
```
