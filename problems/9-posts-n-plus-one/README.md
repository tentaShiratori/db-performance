# 問題9: N+1（再現環境）

問題文: https://github.com/tentaShiratori/db-performance/issues/9

## 起動

リポジトリルートで共有 PostgreSQL を起動する。

```sh
docker compose up -d
docker compose logs -f db   # 「database system is ready to accept connections」が出るまで待つ
```

## 初期化

問題用データベース `9-posts-n-plus-one` を作り、スキーマとデータを投入する（データ生成に少し時間がかかる）。

```sh
mise run problem9-init
```

## 接続

```sh
docker compose exec db psql -U postgres -d "9-posts-n-plus-one"
```

## Go プログラムを実行

Go は mise が入れる（`mise run` が自動で用意する）。

- `feed.go` … **編集するのはここだけ**（`LatestFeed`）
- `db.go` / `main.go` … 計測用ハーネス（編集しない）
- `go.mod` / `go.sum`

```sh
mise run problem9-run
```

接続先を変えたいときは環境変数 `DATABASE_URL` を指定する（デフォルトは `postgres://postgres:postgres@localhost:5432/9-posts-n-plus-one`）。

## リセット（データを作り直す）

```sh
docker compose exec -T db psql -U postgres -d postgres -c 'DROP DATABASE IF EXISTS "9-posts-n-plus-one"'
mise run problem9-init
```

共有 DB ごと消す場合:

```sh
docker compose down -v
docker compose up -d
mise run problem9-init
```
