package main

import (
	"context"
	"fmt"
	"log"
	"math/rand"
	"os"
	"sync"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

const defaultURL = "postgres://postgres:postgres@localhost:5432/29-counters-long-transaction"

const (
	workers  = 4
	duration = 20 * time.Second
)

// 計測用ハーネス。編集するのは report.go だけ。
func main() {
	url := os.Getenv("DATABASE_URL")
	if url == "" {
		url = defaultURL
	}
	ctx := context.Background()
	pool, err := pgxpool.New(ctx, url+"?pool_max_conns=16")
	if err != nil {
		log.Fatal(err)
	}
	defer pool.Close()

	// 計測条件をそろえるため、counters を詰め直してから始める
	if _, err := pool.Exec(ctx, "VACUUM FULL counters"); err != nil {
		log.Fatal(err)
	}

	start := time.Now()
	var wg sync.WaitGroup

	// 日次レポート（月に一度ではなく、毎時動いている）
	wg.Add(1)
	go func() {
		defer wg.Done()
		if err := RunReport(ctx, pool); err != nil {
			log.Fatal(err)
		}
	}()

	// アプリの通常トラフィック（いいね数などのカウンタ更新）
	for w := 0; w < workers; w++ {
		wg.Add(1)
		go func(seed int64) {
			defer wg.Done()
			r := rand.New(rand.NewSource(seed))
			for time.Since(start) < duration {
				if _, err := pool.Exec(ctx, "UPDATE counters SET value = value + 1 WHERE id = $1", 1+r.Intn(1000)); err != nil {
					log.Fatal(err)
				}
			}
		}(int64(w + 1))
	}

	// autovacuum の代わりに、数秒おきに VACUUM してテーブルの状態を見る
	for time.Since(start) < duration {
		time.Sleep(4 * time.Second)
		report(ctx, pool, fmt.Sprintf("t=%2ds", int(time.Since(start).Seconds())))
	}
	wg.Wait()
	report(ctx, pool, "final")
}

func report(ctx context.Context, pool *pgxpool.Pool, label string) {
	if _, err := pool.Exec(ctx, "VACUUM counters"); err != nil {
		log.Fatal(err)
	}
	var dead int64
	var size string
	if err := pool.QueryRow(ctx, `SELECT n_dead_tup, pg_size_pretty(pg_table_size('counters'))
		FROM pg_stat_user_tables WHERE relname = 'counters'`).Scan(&dead, &size); err != nil {
		log.Fatal(err)
	}
	t := time.Now()
	var sum int64
	if err := pool.QueryRow(ctx, "SELECT sum(value) FROM counters").Scan(&sum); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("%-6s dead_tuples_after_vacuum=%-7d table_size=%-8s sum_query=%v\n",
		label, dead, size, time.Since(t).Round(time.Microsecond))
}
