package main

import (
	"context"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

// Order は CSV から読み込んだ注文 1 行分。
type Order struct {
	ID         int64
	CustomerID int64
	Amount     int64
	Note       string
	CreatedAt  time.Time
}

// Import は注文をまとめて imported_orders に入れる。
func Import(ctx context.Context, pool *pgxpool.Pool, rows []Order) error {
	for _, r := range rows {
		if _, err := pool.Exec(ctx,
			`INSERT INTO imported_orders (id, customer_id, amount, note, created_at)
			 VALUES ($1, $2, $3, $4, $5)`,
			r.ID, r.CustomerID, r.Amount, r.Note, r.CreatedAt); err != nil {
			return err
		}
	}
	return nil
}
