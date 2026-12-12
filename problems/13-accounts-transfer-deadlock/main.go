package main

import (
	"context"
	"errors"
	"fmt"
	"log"
	"math/rand"
	"os"
	"sync"
	"sync/atomic"
	"time"

	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

const (
	defaultURL   = "postgres://postgres:postgres@localhost:5432/13-accounts-transfer-deadlock"
	workers      = 16
	perWorker    = 25
	accountCount = 10
)

// 計測用ハーネス。編集するのは transfer.go だけ。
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

	var deadlocks, done atomic.Int64
	var wg sync.WaitGroup
	start := time.Now()
	for w := 0; w < workers; w++ {
		wg.Add(1)
		go func(seed int64) {
			defer wg.Done()
			r := rand.New(rand.NewSource(seed))
			for i := 0; i < perWorker; i++ {
				from := int64(1 + r.Intn(accountCount))
				to := int64(1 + r.Intn(accountCount-1))
				if to >= from {
					to++
				}
				amount := int64(1 + r.Intn(100))
				for {
					err := Transfer(ctx, pool, from, to, amount)
					if err == nil {
						done.Add(1)
						break
					}
					var pgErr *pgconn.PgError
					if errors.As(err, &pgErr) && pgErr.Code == "40P01" { // deadlock_detected
						deadlocks.Add(1)
						continue // リトライ
					}
					log.Fatal(err)
				}
			}
		}(int64(w + 1))
	}
	wg.Wait()
	elapsed := time.Since(start)

	var total int64
	if err := pool.QueryRow(ctx, `SELECT sum(balance) FROM accounts`).Scan(&total); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("transfers=%d (expected %d)\n", done.Load(), workers*perWorker)
	fmt.Printf("deadlocks=%d\n", deadlocks.Load())
	fmt.Printf("elapsed=%v\n", elapsed.Round(time.Millisecond))
	fmt.Printf("throughput=%.1f transfers/sec\n", float64(done.Load())/elapsed.Seconds())
	fmt.Printf("total_balance=%d （初期値 10000000 のままであること）\n", total)
}
