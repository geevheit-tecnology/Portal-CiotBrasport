package ciot

import (
	"errors"
	"net/http"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"

	"portalciot/backend/internal/database"
	"portalciot/backend/internal/logs"
	"portalciot/backend/internal/roadcard"
	"portalciot/backend/internal/trip"
)

type CIOT struct {
	ID        string    `json:"id"`
	TripID    string    `json:"trip_id"`
	Number    string    `json:"number"`
	Protocol  string    `json:"protocol"`
	Status    string    `json:"status"`
	Message   string    `json:"message"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type Repository interface {
	Save(CIOT) CIOT
	List() []CIOT
	Find(id string) (CIOT, bool)
	FindByTripID(tripID string) (CIOT, bool)
}

type MemoryRepository struct {
	mu   sync.RWMutex
	data []CIOT
}

func NewMemoryRepository() *MemoryRepository { return &MemoryRepository{} }

func (r *MemoryRepository) Save(c CIOT) CIOT {
	r.mu.Lock()
	defer r.mu.Unlock()
	if c.ID == "" {
		c.ID = time.Now().Format("20060102150405")
		c.CreatedAt = time.Now()
	}
	c.UpdatedAt = time.Now()
	for i, item := range r.data {
		if item.ID == c.ID {
			r.data[i] = c
			return c
		}
	}
	r.data = append([]CIOT{c}, r.data...)
	return c
}

func (r *MemoryRepository) List() []CIOT {
	r.mu.RLock()
	defer r.mu.RUnlock()
	return append([]CIOT(nil), r.data...)
}

func (r *MemoryRepository) Find(id string) (CIOT, bool) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	for _, c := range r.data {
		if c.ID == id {
			return c, true
		}
	}
	return CIOT{}, false
}

func (r *MemoryRepository) FindByTripID(tripID string) (CIOT, bool) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	for _, c := range r.data {
		if c.TripID == tripID && c.Status != "CANCELADO" {
			return c, true
		}
	}
	return CIOT{}, false
}

type PostgresRepository struct {
	db       *gorm.DB
	tenantID string
}

func NewPostgresRepository(store *database.Store) *PostgresRepository {
	return &PostgresRepository{db: store.DB, tenantID: store.TenantID}
}

func (r *PostgresRepository) Save(c CIOT) CIOT {
	now := time.Now()
	model := database.CIOTModel{
		ID:            c.ID,
		TenantID:      r.tenantID,
		TripID:        c.TripID,
		Number:        c.Number,
		Protocol:      c.Protocol,
		Status:        c.Status,
		ReturnMessage: c.Message,
	}
	switch c.Status {
	case "EMITIDO":
		model.IssuedAt = &now
	case "ENCERRADO":
		model.ClosedAt = &now
	case "CANCELADO":
		model.CanceledAt = &now
	}
	if model.ID == "" {
		if err := r.db.Create(&model).Error; err != nil {
			return c
		}
		return ciotFromModel(model)
	}
	err := r.db.Model(&database.CIOTModel{}).
		Where("tenant_id = ? and id = ?", r.tenantID, model.ID).
		Updates(map[string]any{
			"protocol":       model.Protocol,
			"status":         model.Status,
			"return_message": model.ReturnMessage,
			"closed_at":      model.ClosedAt,
			"canceled_at":    model.CanceledAt,
			"updated_at":     now,
		}).Error
	if err != nil {
		return c
	}
	var saved database.CIOTModel
	r.db.Where("tenant_id = ? and id = ?", r.tenantID, model.ID).First(&saved)
	return ciotFromModel(saved)
}

func (r *PostgresRepository) List() []CIOT {
	var models []database.CIOTModel
	r.db.Where("tenant_id = ? and deleted_at is null", r.tenantID).Order("created_at desc").Find(&models)
	items := make([]CIOT, 0, len(models))
	for _, model := range models {
		items = append(items, ciotFromModel(model))
	}
	return items
}

func (r *PostgresRepository) Find(id string) (CIOT, bool) {
	var model database.CIOTModel
	err := r.db.Where("tenant_id = ? and id = ? and deleted_at is null", r.tenantID, id).First(&model).Error
	if err != nil {
		return CIOT{}, false
	}
	return ciotFromModel(model), true
}

func (r *PostgresRepository) FindByTripID(tripID string) (CIOT, bool) {
	var model database.CIOTModel
	err := r.db.Where("tenant_id = ? and trip_id = ? and status <> ? and deleted_at is null", r.tenantID, tripID, "CANCELADO").First(&model).Error
	if err != nil {
		return CIOT{}, false
	}
	return ciotFromModel(model), true
}

func ciotFromModel(model database.CIOTModel) CIOT {
	return CIOT{
		ID:        model.ID,
		TripID:    model.TripID,
		Number:    model.Number,
		Protocol:  model.Protocol,
		Status:    model.Status,
		Message:   model.ReturnMessage,
		CreatedAt: model.CreatedAt,
		UpdatedAt: model.UpdatedAt,
	}
}

type Service struct {
	repo  Repository
	trips *trip.Service
	rc    roadcard.Client
	audit logs.AuditRepository
}

func NewService(repo Repository, trips *trip.Service, rc roadcard.Client, audit logs.AuditRepository) *Service {
	return &Service{repo: repo, trips: trips, rc: rc, audit: audit}
}

func (s *Service) List() []CIOT { return s.repo.List() }

func RegisterRoutes(r gin.IRouter, s *Service) {
	r.GET("/ciots", func(c *gin.Context) { c.JSON(http.StatusOK, s.repo.List()) })
	r.POST("/ciots/emit", s.emit)
	r.POST("/ciots/:id/cancel", s.cancel)
	r.POST("/ciots/:id/close", s.close)
}

func (s *Service) emit(c *gin.Context) {
	var req struct {
		TripID string `json:"trip_id" binding:"required"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	t, ok := s.trips.Find(req.TripID)
	if !ok {
		c.JSON(http.StatusNotFound, gin.H{"error": "viagem nao encontrada"})
		return
	}
	if t.Status != "RASCUNHO" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "somente viagens em rascunho podem emitir ciot"})
		return
	}
	if existing, ok := s.repo.FindByTripID(t.ID); ok {
		c.JSON(http.StatusConflict, gin.H{"error": "viagem ja possui ciot emitido", "ciot": existing})
		return
	}
	resp, err := s.rc.InsertTacFreightContract(t)
	if err != nil {
		c.JSON(http.StatusBadGateway, gin.H{"error": err.Error()})
		return
	}
	item := s.repo.Save(CIOT{TripID: t.ID, Number: resp.CIOT, Protocol: resp.Protocol, Status: "EMITIDO", Message: resp.Message})
	s.trips.UpdateStatus(t.ID, "EM_EXECUCAO")
	s.audit.Record("ciot_emitido", c.GetString("user"), "CIOT "+item.Number+" emitido")
	c.JSON(http.StatusCreated, item)
}

func (s *Service) cancel(c *gin.Context) {
	item, err := s.transition(c.Param("id"), "CANCELADO")
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	resp, _ := s.rc.CancelTrip(item.Number)
	item.Protocol = resp.Protocol
	item.Message = resp.Message
	s.audit.Record("ciot_cancelado", c.GetString("user"), "CIOT "+item.Number+" cancelado")
	c.JSON(http.StatusOK, s.repo.Save(item))
}

func (s *Service) close(c *gin.Context) {
	item, err := s.transition(c.Param("id"), "ENCERRADO")
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	t, ok := s.trips.Find(item.TripID)
	if !ok {
		c.JSON(http.StatusNotFound, gin.H{"error": "viagem vinculada ao ciot nao encontrada"})
		return
	}
	startDate, err := time.Parse(time.RFC3339, t.StartDate)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "data inicio da viagem invalida"})
		return
	}
	if time.Since(startDate) < 10*24*time.Hour {
		c.JSON(http.StatusBadRequest, gin.H{"error": "contrato TAC agregado deve permanecer aberto por pelo menos 10 dias antes do encerramento"})
		return
	}
	resp, _ := s.rc.CloseTACFreightContract(item.Number)
	item.Protocol = resp.Protocol
	item.Message = resp.Message
	s.trips.UpdateStatus(item.TripID, "ENCERRADO")
	s.audit.Record("ciot_encerrado", c.GetString("user"), "CIOT "+item.Number+" encerrado")
	c.JSON(http.StatusOK, s.repo.Save(item))
}

func (s *Service) transition(id, status string) (CIOT, error) {
	item, ok := s.repo.Find(id)
	if !ok {
		return CIOT{}, errors.New("ciot nao encontrado")
	}
	if item.Status == "ENCERRADO" || item.Status == "CANCELADO" {
		return CIOT{}, errors.New("ciot ja finalizado")
	}
	item.Status = status
	return item, nil
}
