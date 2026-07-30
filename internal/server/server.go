package server

import (
	"net/http"
	"strings"
	"time"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
	"go.uber.org/zap"

	"portalciot/backend/internal/auth"
	"portalciot/backend/internal/ciot"
	"portalciot/backend/internal/dashboard"
	"portalciot/backend/internal/database"
	"portalciot/backend/internal/logs"
	"portalciot/backend/internal/roadcard"
	"portalciot/backend/internal/tac"
	"portalciot/backend/internal/trip"
)

type App struct {
	engine *gin.Engine
}

func New() (*App, error) {
	logger, err := zap.NewProduction()
	if err != nil {
		return nil, err
	}

	gin.SetMode(gin.ReleaseMode)
	engine := gin.New()
	engine.Use(gin.Recovery())
	engine.Use(cors.New(cors.Config{
		AllowMethods:     []string{"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"},
		AllowHeaders:     []string{"Origin", "Content-Type", "Authorization"},
		ExposeHeaders:    []string{"Content-Length"},
		AllowCredentials: true,
		AllowOriginFunc: func(origin string) bool {
			return strings.HasPrefix(origin, "http://localhost:") ||
				strings.HasPrefix(origin, "http://127.0.0.1:")
		},
		MaxAge: 12 * time.Hour,
	}))

	var auditRepo logs.AuditRepository = logs.NewMemoryAuditRepository()
	var integrationRepo logs.IntegrationRepository = logs.NewMemoryIntegrationRepository()
	var tacRepo tac.Repository = tac.NewMemoryRepository()
	var tripRepo trip.Repository = trip.NewMemoryRepository()
	var ciotRepo ciot.Repository = ciot.NewMemoryRepository()

	store, err := database.Connect(logger)
	if err == nil {
		auditRepo = logs.NewPostgresAuditRepository(store)
		integrationRepo = logs.NewPostgresIntegrationRepository(store)
		tacRepo = tac.NewPostgresRepository(store)
		tripRepo = trip.NewPostgresRepository(store)
		ciotRepo = ciot.NewPostgresRepository(store)
	} else {
		logger.Warn("postgres disabled, using memory repositories", zap.Error(err))
	}

	roadcardClient := roadcard.NewSandboxClient(integrationRepo, logger)
	tacService := tac.NewService(tacRepo, roadcardClient)
	tripService := trip.NewService(tripRepo)
	ciotService := ciot.NewService(ciotRepo, tripService, roadcardClient, auditRepo)
	authService := auth.NewService(auditRepo)
	dashboardService := dashboard.NewService(ciotService, integrationRepo, auditRepo)

	api := engine.Group("/api/v1")
	auth.RegisterRoutes(api, authService)
	protected := api.Group("")
	protected.Use(authService.Middleware())
	tac.RegisterRoutes(protected, tacService)
	trip.RegisterRoutes(protected, tripService)
	ciot.RegisterRoutes(protected, ciotService)
	dashboard.RegisterRoutes(protected, dashboardService)
	logs.RegisterRoutes(protected, integrationRepo, auditRepo)

	engine.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"status": "ok", "service": "portal-ciot"})
	})
	engine.GET("/swagger/index.html", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Swagger placeholder preparado para gerar OpenAPI na etapa de documentação formal."})
	})

	return &App{engine: engine}, nil
}

func (a *App) Run(addr string) error {
	return a.engine.Run(addr)
}
