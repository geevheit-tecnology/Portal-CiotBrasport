package tac

import (
	"net/http"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"

	"portalciot/backend/internal/database"
	"portalciot/backend/internal/roadcard"
)

type TAC struct {
	ID         string    `json:"id"`
	Name       string    `json:"name"`
	CPF        string    `json:"cpf"`
	RNTRC      string    `json:"rntrc"`
	Phone      string    `json:"phone"`
	Email      string    `json:"email"`
	CEP        string    `json:"cep"`
	Address    string    `json:"address"`
	City       string    `json:"city"`
	UF         string    `json:"uf"`
	IBGE       string    `json:"ibge"`
	Status     string    `json:"status"`
	RoadcardID string    `json:"roadcard_id"`
	CreatedAt  time.Time `json:"created_at"`
}

type Repository interface {
	Save(t TAC) TAC
	List() []TAC
}

type MemoryRepository struct {
	mu   sync.RWMutex
	data []TAC
}

func NewMemoryRepository() *MemoryRepository { return &MemoryRepository{} }

func (r *MemoryRepository) Save(t TAC) TAC {
	r.mu.Lock()
	defer r.mu.Unlock()
	if t.ID == "" {
		t.ID = time.Now().Format("20060102150405")
		t.CreatedAt = time.Now()
	}
	r.data = append([]TAC{t}, r.data...)
	return t
}

func (r *MemoryRepository) List() []TAC {
	r.mu.RLock()
	defer r.mu.RUnlock()
	return append([]TAC(nil), r.data...)
}

type PostgresRepository struct {
	db       *gorm.DB
	tenantID string
}

func NewPostgresRepository(store *database.Store) *PostgresRepository {
	return &PostgresRepository{db: store.DB, tenantID: store.TenantID}
}

func (r *PostgresRepository) Save(t TAC) TAC {
	model := database.TACModel{
		ID:                t.ID,
		TenantID:          r.tenantID,
		RoadcardFavoredID: t.RoadcardID,
		Name:              t.Name,
		CPF:               t.CPF,
		RNTRC:             t.RNTRC,
		Phone:             t.Phone,
		Email:             t.Email,
		CEP:               t.CEP,
		Address:           t.Address,
		City:              t.City,
		UF:                t.UF,
		IBGE:              t.IBGE,
		Status:            t.Status,
	}
	if err := r.db.Create(&model).Error; err != nil {
		return t
	}
	return fromModel(model)
}

func (r *PostgresRepository) List() []TAC {
	var models []database.TACModel
	r.db.Where("tenant_id = ? and deleted_at is null", r.tenantID).Order("created_at desc").Find(&models)
	items := make([]TAC, 0, len(models))
	for _, model := range models {
		items = append(items, fromModel(model))
	}
	return items
}

func fromModel(model database.TACModel) TAC {
	return TAC{
		ID:         model.ID,
		Name:       model.Name,
		CPF:        model.CPF,
		RNTRC:      model.RNTRC,
		Phone:      model.Phone,
		Email:      model.Email,
		CEP:        model.CEP,
		Address:    model.Address,
		City:       model.City,
		UF:         model.UF,
		IBGE:       model.IBGE,
		Status:     model.Status,
		RoadcardID: model.RoadcardFavoredID,
		CreatedAt:  model.CreatedAt,
	}
}

type Service struct {
	repo Repository
	rc   roadcard.Client
}

func NewService(repo Repository, rc roadcard.Client) *Service { return &Service{repo: repo, rc: rc} }

func RegisterRoutes(r gin.IRouter, s *Service) {
	r.GET("/tacs", func(c *gin.Context) { c.JSON(http.StatusOK, s.repo.List()) })
	r.POST("/tacs", s.create)
}

func (s *Service) create(c *gin.Context) {
	var t TAC
	if err := c.ShouldBindJSON(&t); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	if err := s.rc.ValidateRNTRC(t.RNTRC); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	if id, exists, _ := s.rc.FindFavored(t.CPF); exists {
		t.RoadcardID = id
	} else {
		id, _ := s.rc.InsertFavored(t)
		t.RoadcardID = id
	}
	t.Status = "ATIVO"
	c.JSON(http.StatusCreated, s.repo.Save(t))
}
