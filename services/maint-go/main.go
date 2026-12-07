package main

import (
	"context"
	"fmt"
	"log"
	"net/http"
	"os"

	"propertygrid/maintenance/internal/api"
	"propertygrid/maintenance/internal/db"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/joho/godotenv"
)

func main() {
	_ = godotenv.Load(".env")

	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		dbURL = "postgres://postgres:postgres@localhost:5432/propertygrid?sslmode=disable"
	}

	ctx := context.Background()
	pool, err := pgxpool.New(ctx, dbURL)
	if err != nil {
		log.Fatalf("Failed to connect to db: %v", err)
	}
	defer pool.Close()

	repo := db.NewRepo(pool)
	handler := api.NewHandler(repo)

	mux := http.NewServeMux()
	mux.HandleFunc("/api/maintenance", handler.HandleCreateRequest)
	mux.HandleFunc("/api/maintenance/", handler.HandleAssign)

	addr := ":8094"
	fmt.Printf("maintenance-go listening on %s\n", addr)
	log.Fatal(http.ListenAndServe(addr, mux))
}
