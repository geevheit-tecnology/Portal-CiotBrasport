package main

import (
	"log"
	"os"

	"portalciot/backend/internal/server"
)

func main() {
	app, err := server.New()
	if err != nil {
		log.Fatal(err)
	}

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	if err := app.Run(":" + port); err != nil {
		log.Fatal(err)
	}
}
