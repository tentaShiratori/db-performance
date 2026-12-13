# 問題32: DDLロック待ち（再現環境）

問題文: https://github.com/tentaShiratori/db-performance/issues/32

## 起動

リポジトリルートで共有 PostgreSQL を起動する。

```sh
docker compose up -d
docker compose logs -f db   # 「database system is ready to accept connections」が出るまで待つ
```

## 初期化

問題用データベース `32-products-alter-lock-queue` を作り、スキーマとデータを投入する。

```sh
mise run problem32-init
```

## 接続

```sh
docker compose exec db psql -U postgres -d "32-products-alter-lock-queue"
```

計測中のロック待ちは別の psql で見られる:

```sql
SELECT pid, state, wait_event_type, wait_event, pg_blocking_pids(pid), query FROM pg_stat_activity WHERE datname = current_database();
```

## Go プログラムを実行

Go は mise が入れる（`mise run` が自動で用意する）。

- `migrate.go` … **編集するのはここだけ**（`Migrate`）
- `main.go` … 計測用ハーネス（編集しない）
- `go.mod` / `go.sum`

```sh
mise run problem32-run
```

接続先を変えたいときは環境変数 `DATABASE_URL` を指定する（デフォルトは `postgres://postgres:postgres@localhost:5432/32-products-alter-lock-queue`）。

## リセット（データを作り直す）

```sh
docker compose exec -T db psql -U postgres -d postgres -c 'DROP DATABASE IF EXISTS "32-products-alter-lock-queue"'
mise run problem32-init
```

共有 DB ごと消す場合:

```sh
docker compose down -v
docker compose up -d
mise run problem32-init
```
