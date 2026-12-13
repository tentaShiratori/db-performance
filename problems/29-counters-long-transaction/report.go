package main

import (
	"context"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

// RunReport は売上の集計結果を外部のレポート配信 API に送る。
// 実行履歴は report_runs に残す。
func RunReport(ctx context.Context, pool *pgxpool.Pool) error {
	tx, err := pool.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)

	var runID int64
	if err := tx.QueryRow(ctx,
		`INSERT INTO report_runs (started_at) VALUES (now()) RETURNING id`).Scan(&runID); err != nil {
		return err
	}

	var total int64
	if err := tx.QueryRow(ctx, `SELECT sum(amount) FROM sales`).Scan(&total); err != nil {
		return err
	}

	time.Sleep(18 * time.Second) // 外部のレポート配信 API（遅い）

	if _, err := tx.Exec(ctx,
		`UPDATE report_runs SET finished_at = now(), total = $1 WHERE id = $2`, total, runID); err != nil {
		return err
	}
	return tx.Commit(ctx)
}
