# 問題33: 拡張統計（再現環境）

問題文: https://github.com/tentaShiratori/db-performance/issues/33

## 起動

リポジトリルートで共有 PostgreSQL を起動する。

```sh
docker compose up -d
docker compose logs -f db   # 「database system is ready to accept connections」が出るまで待つ
```

## 初期化

問題用データベース `33-posts-extended-stats` を作り、スキーマとデータを投入する（データ生成に少し時間がかかる）。

```sh
mise run problem33-init
```

## 接続

```sh
docker compose exec db psql -U postgres -d "33-posts-extended-stats"
```

統計の確認:

```sql
SELECT attname, n_distinct, most_common_vals, most_common_freqs FROM pg_stats WHERE tablename = 'posts' AND attname IN ('status','is_pinned');
```

## 遅いクエリを実行

```sh
mise run problem33-run
```

## リセット（データを作り直す）

```sh
docker compose exec -T db psql -U postgres -d postgres -c 'DROP DATABASE IF EXISTS "33-posts-extended-stats"'
mise run problem33-init
```

共有 DB ごと消す場合:

```sh
docker compose down -v
docker compose up -d
mise run problem33-init
```
