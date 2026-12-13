package main

import (
	"context"

	"github.com/jackc/pgx/v5/pgxpool"
)

// Migrate はリリース時のマイグレーション。products に割引率の列を足す。
func Migrate(ctx context.Context, pool *pgxpool.Pool) error {
	_, err := pool.Exec(ctx, `ALTER TABLE products ADD COLUMN discount_rate numeric`)
	return err
}
