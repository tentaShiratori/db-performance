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

const defaultURL = "postgres://postgres:postgres@localhost:5432/31-orders-generic-plan"

// 計測用ハーネス。編集するのは report.go だけ。
func main() {
	url := os.Getenv("DATABASE_URL")
	if url == "" {
		url = defaultURL
	}
	ctx := context.Background()
	// コネクションは1本だけ（本番のワーカーと同じ条件）
	pool, err := pgxpool.New(ctx, url+"?pool_max_conns=1")
	if err != nil {
		log.Fatal(err)
	}
	defer pool.Close()

	h := sha256.New()
	run := func(label string, tenant int64) {
		t := time.Now()
		rows, err := TenantReport(ctx, pool, tenant)
		if err != nil {
			log.Fatal(err)
		}
		b, _ := json.Marshal(rows)
		h.Write(b)
		fmt.Printf("%-10s tenant=%-5d rows=%d  %v\n", label, tenant, len(rows), time.Since(t).Round(time.Millisecond))
	}

	// 朝いちばんは小さいテナントのアクセスが続く
	for i := int64(0); i < 10; i++ {
		run("small", 3+i*98)
	}
	// そこに大口テナント（全注文の半分を持つ）のアクセスが来る
	for i := 0; i < 3; i++ {
		run("BIG", 1)
	}
	fmt.Printf("checksum=%x  （修正前後で一致すること）\n", h.Sum(nil))
}
