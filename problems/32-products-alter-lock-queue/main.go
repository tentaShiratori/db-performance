package main

import (
	"context"
	"fmt"
	"log"
	"os"
	"sort"
	"sync"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

const defaultURL = "postgres://postgres:postgres@localhost:5432/32-products-alter-lock-queue"

const (
	appWorkers = 8
	duration   = 12 * time.Second
)

// 計測用ハーネス。編集するのは migrate.go だけ。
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

	// 前回の実行で足した列を消して、計測条件をそろえる
	if _, err := pool.Exec(ctx, "ALTER TABLE products DROP COLUMN IF EXISTS discount_rate"); err != nil {
		log.Fatal(err)
	}

	start := time.Now()
	var wg sync.WaitGroup

	// 分析チームの重い集計（8秒かかる）。これは止められない
	wg.Add(1)
	go func() {
		defer wg.Done()
		if _, err := pool.Exec(ctx, "SELECT count(*), pg_sleep(8) FROM products"); err != nil {
			log.Fatal(err)
		}
	}()

	// アプリの通常トラフィック（商品ページの表示）
	var mu sync.Mutex
	var lat []time.Duration
	for w := 0; w < appWorkers; w++ {
		wg.Add(1)
		go func(w int) {
			defer wg.Done()
			for i := 0; time.Since(start) < duration; i++ {
				id := 1 + (w*100003+i*7919)%100000
				t := time.Now()
				var name string
				var price int64
				if err := pool.QueryRow(ctx, "SELECT name, price FROM products WHERE id = $1", id).Scan(&name, &price); err != nil {
					log.Fatal(err)
				}
				d := time.Since(t)
				mu.Lock()
				lat = append(lat, d)
				mu.Unlock()
				time.Sleep(10 * time.Millisecond)
			}
		}(w)
	}

	// 1秒後にリリースのマイグレーションが走る
	time.Sleep(1 * time.Second)
	migStart := time.Now()
	if err := Migrate(ctx, pool); err != nil {
		log.Fatal(err)
	}
	migElapsed := time.Since(migStart)
	wg.Wait()

	var exists bool
	if err := pool.QueryRow(ctx, "SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'products' AND column_name = 'discount_rate')").Scan(&exists); err != nil {
		log.Fatal(err)
	}
	sort.Slice(lat, func(i, j int) bool { return lat[i] < lat[j] })
	slow := 0
	for _, d := range lat {
		if d > 200*time.Millisecond {
			slow++
		}
	}
	p := func(q float64) time.Duration { return lat[int(q*float64(len(lat)-1))].Round(time.Millisecond) }
	fmt.Printf("requests=%d\n", len(lat))
	fmt.Printf("p50=%v p99=%v max=%v\n", p(0.50), p(0.99), lat[len(lat)-1].Round(time.Millisecond))
	fmt.Printf("slow_requests(>200ms)=%d\n", slow)
	fmt.Printf("migration=%v column_added=%v\n", migElapsed.Round(time.Millisecond), exists)
}
