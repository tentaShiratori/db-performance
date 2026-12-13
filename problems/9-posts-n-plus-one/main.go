package main

import (
	"context"
	"crypto/sha256"
	"encoding/json"
	"fmt"
	"log"
	"os"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

const (
	defaultURL = "postgres://postgres:postgres@localhost:5432/9-posts-n-plus-one"
	limit      = 3000
	rounds     = 3
)

// 計測用ハーネス。編集するのは feed.go だけ。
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
	db := &DB{pool: pool}

	var items []FeedItem
	var elapsed []time.Duration
	for i := 0; i < rounds; i++ {
		before := db.Queries()
		start := time.Now()
		items, err = LatestFeed(ctx, db, limit)
		if err != nil {
			log.Fatal(err)
		}
		d := time.Since(start)
		elapsed = append(elapsed, d)
		fmt.Printf("round %d: %v, queries=%d\n", i+1, d.Round(time.Millisecond), db.Queries()-before)
	}

	b, _ := json.Marshal(items)
	fmt.Printf("items=%d\n", len(items))
	fmt.Printf("checksum=%x  （結果が変わっていないかの確認用。修正前後で一致すること）\n", sha256.Sum256(b))
	best := elapsed[0]
	for _, d := range elapsed {
		if d < best {
			best = d
		}
	}
	fmt.Printf("best=%v\n", best.Round(time.Millisecond))
}
