package main

import (
	"context"
	"fmt"
	"log"
	"os"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

const defaultURL = "postgres://postgres:postgres@localhost:5432/34-orders-bulk-insert"

const rowCount = 50000

// 計測用ハーネス。編集するのは importer.go だけ。
func main() {
	url := os.Getenv("DATABASE_URL")
	if url == "" {
		url = defaultURL
	}
	ctx := context.Background()
	pool, err := pgxpool.New(ctx, url)
	if err != nil {
		log.Fatal(err)
	}
	defer pool.Close()

	rows := make([]Order, rowCount)
	base := time.Date(2024, 1, 1, 0, 0, 0, 0, time.UTC)
	for i := range rows {
		id := int64(i + 1)
		rows[i] = Order{
			ID:         id,
			CustomerID: 1 + (id*7919)%100000,
			Amount:     100 + (id*31)%9900,
			Note:       fmt.Sprintf("imported from csv line %d", id),
			CreatedAt:  base.Add(time.Duration(id) * time.Minute),
		}
	}

	if _, err := pool.Exec(ctx, "TRUNCATE imported_orders"); err != nil {
		log.Fatal(err)
	}
	start := time.Now()
	if err := Import(ctx, pool, rows); err != nil {
		log.Fatal(err)
	}
	elapsed := time.Since(start)

	var n, sum int64
	if err := pool.QueryRow(ctx, "SELECT count(*), coalesce(sum(amount + customer_id + length(note)), 0) FROM imported_orders").Scan(&n, &sum); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("rows=%d (expected %d)\n", n, rowCount)
	fmt.Printf("checksum=%d （修正前後で一致すること）\n", sum)
	fmt.Printf("elapsed=%v\n", elapsed.Round(time.Millisecond))
	fmt.Printf("throughput=%.0f rows/sec\n", float64(n)/elapsed.Seconds())
}
