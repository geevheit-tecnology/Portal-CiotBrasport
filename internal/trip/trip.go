package trip

import (
	"errors"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"

	"portalciot/backend/internal/database"
)

type Trip struct {
	ID              string    `json:"id"`
	TACID           string    `json:"tac_id"`
	Plate           string    `json:"plate"`
	TrailerPlate    string    `json:"trailer_plate"`
	Axles           int       `json:"axles"`
	Origin          string    `json:"origin"`
	Destination     string    `json:"destination"`
	OriginCEP       string    `json:"origin_cep"`
	DestinationCEP  string    `json:"destination_cep"`
	DistanceKM      float64   `json:"distance_km"`
	FreightValue    float64   `json:"freight_value"`
	StartDate       string    `json:"start_date"`
	ExpectedEndDate string    `json:"expected_end_date"`
	PaymentMethod   string    `json:"payment_method"`
	Notes           string    `json:"notes"`
	Status          string    `json:"status"`
	CreatedAt       time.Time `json:"created_at"`
}

type Repository interface {
	Save(Trip) Trip
	List() []Trip
	Find(id string) (Trip, bool)
	UpdateStatus(id, status string) bool
}

type MemoryRepository struct {
	mu   sync.RWMutex
	data []Trip
}

func NewMemoryRepository() *MemoryRepository { return &MemoryRepository{} }

func (r *MemoryRepository) Save(t Trip) Trip {
	r.mu.Lock()
	defer r.mu.Unlock()
	if t.ID == "" {
		t.ID = time.Now().Format("20060102150405")
		t.CreatedAt = time.Now()
	}
	r.data = append([]Trip{t}, r.data...)
	return t
}

func (r *MemoryRepository) List() []Trip {
	r.mu.RLock()
	defer r.mu.RUnlock()
	return append([]Trip(nil), r.data...)
}

func (r *MemoryRepository) Find(id string) (Trip, bool) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	for _, t := range r.data {
		if t.ID == id {
			return t, true
		}
	}
	return Trip{}, false
}

func (r *MemoryRepository) UpdateStatus(id, status string) bool {
	r.mu.Lock()
	defer r.mu.Unlock()
	for i, t := range r.data {
		if t.ID == id {
			r.data[i].Status = status
			return true
		}
	}
	return false
}

type PostgresRepository struct {
	db       *gorm.DB
	tenantID string
}

func NewPostgresRepository(store *database.Store) *PostgresRepository {
	return &PostgresRepository{db: store.DB, tenantID: store.TenantID}
}

func (r *PostgresRepository) Save(t Trip) Trip {
	tacID := r.resolveTACID(t.TACID)
	startDate := parseTimeOrNow(t.StartDate, time.Now())
	expectedEnd := parseTimeOrNow(t.ExpectedEndDate, startDate.Add(48*time.Hour))
	model := database.TripModel{
		ID:              t.ID,
		TenantID:        r.tenantID,
		TACID:           tacID,
		Plate:           t.Plate,
		TrailerPlate:    t.TrailerPlate,
		Axles:           t.Axles,
		Origin:          t.Origin,
		Destination:     t.Destination,
		OriginCEP:       t.OriginCEP,
		DestinationCEP:  t.DestinationCEP,
		OriginCity:      t.Origin,
		DestinationCity: t.Destination,
		DistanceKM:      t.DistanceKM,
		FreightValue:    t.FreightValue,
		StartDate:       startDate,
		ExpectedEndDate: expectedEnd,
		PaymentMethod:   t.PaymentMethod,
		Notes:           t.Notes,
		Status:          t.Status,
	}
	if err := r.db.Create(&model).Error; err != nil {
		return t
	}
	return tripFromModel(model)
}

func (r *PostgresRepository) List() []Trip {
	var models []database.TripModel
	r.db.Where("tenant_id = ? and deleted_at is null", r.tenantID).Order("created_at desc").Find(&models)
	items := make([]Trip, 0, len(models))
	for _, model := range models {
		items = append(items, tripFromModel(model))
	}
	return items
}

func (r *PostgresRepository) Find(id string) (Trip, bool) {
	var model database.TripModel
	err := r.db.Where("tenant_id = ? and id = ? and deleted_at is null", r.tenantID, id).First(&model).Error
	if err != nil {
		return Trip{}, false
	}
	return tripFromModel(model), true
}

func (r *PostgresRepository) UpdateStatus(id, status string) bool {
	err := r.db.Table("trips").
		Where("tenant_id = ? and id = ? and deleted_at is null", r.tenantID, id).
		Updates(map[string]any{"status": status, "updated_at": time.Now()}).
		Error
	return err == nil
}

func (r *PostgresRepository) resolveTACID(input string) string {
	if looksLikeUUID(input) {
		var count int64
		r.db.Model(&database.TACModel{}).Where("tenant_id = ? and id = ? and deleted_at is null", r.tenantID, input).Count(&count)
		if count > 0 {
			return input
		}
	}
	var model database.TACModel
	err := r.db.Where("tenant_id = ? and deleted_at is null", r.tenantID).Order("created_at desc").First(&model).Error
	if err == nil {
		return model.ID
	}
	model = database.TACModel{
		TenantID: r.tenantID,
		Name:     "Motorista TAC Demo",
		CPF:      "12345678909",
		RNTRC:    "12345678",
		Status:   "ATIVO",
	}
	r.db.Create(&model)
	return model.ID
}

func tripFromModel(model database.TripModel) Trip {
	return Trip{
		ID:              model.ID,
		TACID:           model.TACID,
		Plate:           model.Plate,
		TrailerPlate:    model.TrailerPlate,
		Axles:           model.Axles,
		Origin:          model.Origin,
		Destination:     model.Destination,
		OriginCEP:       model.OriginCEP,
		DestinationCEP:  model.DestinationCEP,
		DistanceKM:      model.DistanceKM,
		FreightValue:    model.FreightValue,
		StartDate:       model.StartDate.Format(time.RFC3339),
		ExpectedEndDate: model.ExpectedEndDate.Format(time.RFC3339),
		PaymentMethod:   model.PaymentMethod,
		Notes:           model.Notes,
		Status:          model.Status,
		CreatedAt:       model.CreatedAt,
	}
}

func parseTimeOrNow(value string, fallback time.Time) time.Time {
	if value == "" {
		return fallback
	}
	parsed, err := time.Parse(time.RFC3339, value)
	if err != nil {
		return fallback
	}
	return parsed
}

func looksLikeUUID(value string) bool {
	return len(value) == 36 && strings.Count(value, "-") == 4
}

type Service struct{ repo Repository }

func NewService(repo Repository) *Service { return &Service{repo: repo} }

func (s *Service) List() []Trip                { return s.repo.List() }
func (s *Service) Find(id string) (Trip, bool) { return s.repo.Find(id) }
func (s *Service) UpdateStatus(id, status string) bool {
	return s.repo.UpdateStatus(id, status)
}

func RegisterRoutes(r gin.IRouter, s *Service) {
	r.GET("/trips", func(c *gin.Context) { c.JSON(http.StatusOK, s.repo.List()) })
	r.POST("/trips", s.create)
}

func (s *Service) create(c *gin.Context) {
	var t Trip
	if err := c.ShouldBindJSON(&t); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	if err := validate(t); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	t.Status = "RASCUNHO"
	c.JSON(http.StatusCreated, s.repo.Save(t))
}

func validate(t Trip) error {
	if t.TACID == "" || t.Plate == "" || t.Origin == "" || t.Destination == "" {
		return errors.New("tac, placa, origem e destino sao obrigatorios")
	}
	if t.DistanceKM <= 0 || t.FreightValue <= 0 || t.Axles <= 0 {
		return errors.New("km, frete e eixos devem ser maiores que zero")
	}
	startDate := parseTimeOrNow(t.StartDate, time.Time{})
	expectedEnd := parseTimeOrNow(t.ExpectedEndDate, time.Time{})
	if startDate.IsZero() || expectedEnd.IsZero() {
		return errors.New("data inicio e data final prevista sao obrigatorias")
	}
	durationDays := int(expectedEnd.Sub(startDate).Hours() / 24)
	if durationDays < 10 || durationDays > 30 {
		return errors.New("contrato TAC agregado deve ficar aberto entre 10 e 30 dias")
	}
	return nil
}
