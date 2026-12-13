package main

import (
	"context"
)

// FeedItem は管理画面エクスポートの 1 行分。
type FeedItem struct {
	PostID       int64  `json:"post_id"`
	Title        string `json:"title"`
	AuthorName   string `json:"author_name"`
	CommentCount int64  `json:"comment_count"`
}

// LatestFeed は新しい順に limit 件の投稿を、著者名・コメント数つきで返す。
func LatestFeed(ctx context.Context, db *DB, limit int) ([]FeedItem, error) {
	rows, err := db.Query(ctx,
		`SELECT id, user_id, title FROM posts ORDER BY created_at DESC, id DESC LIMIT $1`, limit)
	if err != nil {
		return nil, err
	}
	type post struct {
		id     int64
		userID int64
		title  string
	}
	var posts []post
	for rows.Next() {
		var p post
		if err := rows.Scan(&p.id, &p.userID, &p.title); err != nil {
			rows.Close()
			return nil, err
		}
		posts = append(posts, p)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}

	items := make([]FeedItem, 0, len(posts))
	for _, p := range posts {
		var author string
		if err := db.QueryRow(ctx, `SELECT name FROM users WHERE id = $1`, p.userID).Scan(&author); err != nil {
			return nil, err
		}
		var comments int64
		if err := db.QueryRow(ctx, `SELECT count(*) FROM comments WHERE post_id = $1`, p.id).Scan(&comments); err != nil {
			return nil, err
		}
		items = append(items, FeedItem{
			PostID:       p.id,
			Title:        p.title,
			AuthorName:   author,
			CommentCount: comments,
		})
	}
	return items, nil
}
