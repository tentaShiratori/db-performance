# 問題29: 長いトランザクション（再現環境）

問題文: https://github.com/tentaShiratori/db-performance/issues/29

## 起動

リポジトリルートで共有 PostgreSQL を起動する。

```sh
docker compose up -d
docker compose logs -f db   # 「database system is ready to accept connections」が出るまで待つ
```

## 初期化

問題用データベース `29-counters-long-transaction` を作り、スキーマとデータを投入する。

```sh
mise run problem29-init
```

## 接続

```sh
docker compose exec db psql -U postgres -d "29-counters-long-transaction"
```

計測中の様子は別の psql で見られる:

```sql
SELECT pid, state, xact_start, backend_xid, backend_xmin, query FROM pg_stat_activity WHERE datname = current_database();
```

## Go プログラムを実行

Go は mise が入れる（`mise run` が自動で用意する）。

- `report.go` … **編集するのはここだけ**（`RunReport`）
- `main.go` … 計測用ハーネス（編集しない）
- `go.mod` / `go.sum`

```sh
mise run problem29-run
```

接続先を変えたいときは環境変数 `DATABASE_URL` を指定する（デフォルトは `postgres://postgres:postgres@localhost:5432/29-counters-long-transaction`）。

## リセット（データを作り直す）

```sh
docker compose exec -T db psql -U postgres -d postgres -c 'DROP DATABASE IF EXISTS "29-counters-long-transaction"'
mise run problem29-init
```

共有 DB ごと消す場合:

```sh
docker compose down -v
docker compose up -d
mise run problem29-init
```
