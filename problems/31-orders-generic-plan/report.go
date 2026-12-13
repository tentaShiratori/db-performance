package main

import (
	"context"

	"github.com/jackc/pgx/v5/pgxpool"
)

// RegionSales はテナントの地域別売上の 1 行。
type RegionSales struct {
	Region string `json:"region"`
	Orders int64  `json:"orders"`
	Amount int64  `json:"amount"`
}

// TenantReport はテナントの地域別売上を返す（管理画面のダッシュボード）。
func TenantReport(ctx context.Context, pool *pgxpool.Pool, tenantID int64) ([]RegionSales, error) {
	rows, err := pool.Query(ctx, `
		SELECT c.region, count(*), sum(o.amount)
		FROM orders o
		JOIN customers c ON c.id = o.customer_id
		WHERE o.tenant_id = $1
		GROUP BY c.region
		ORDER BY c.region`, tenantID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var out []RegionSales
	for rows.Next() {
		var r RegionSales
		if err := rows.Scan(&r.Region, &r.Orders, &r.Amount); err != nil {
			return nil, err
		}
		out = append(out, r)
	}
	return out, rows.Err()
}
