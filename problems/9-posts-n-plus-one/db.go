package main

import (
	"context"
	"sync/atomic"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

// DB は pgxpool.Pool のラッパー。発行したクエリ数を数えるためのもの。
// （このファイルは採点用の計測なので編集しないこと）
type DB struct {
	pool    *pgxpool.Pool
	queries atomic.Int64
}

func (d *DB) Query(ctx context.Context, sql string, args ...any) (pgx.Rows, error) {
	d.queries.Add(1)
	return d.pool.Query(ctx, sql, args...)
}

func (d *DB) QueryRow(ctx context.Context, sql string, args ...any) pgx.Row {
	d.queries.Add(1)
	return d.pool.QueryRow(ctx, sql, args...)
}

func (d *DB) Exec(ctx context.Context, sql string, args ...any) (pgconn.CommandTag, error) {
	d.queries.Add(1)
	return d.pool.Exec(ctx, sql, args...)
}

func (d *DB) Queries() int64 { return d.queries.Load() }
