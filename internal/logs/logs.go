package logs

import (
	"encoding/json"
	"net/http"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
	"gorm.io/datatypes"
	"gorm.io/gorm"

	"portalciot/backend/internal/database"
)

type IntegrationLog struct {
	ID        string    `json:"id"`
	Endpoint  string    `json:"endpoint"`
	Method    string    `json:"method"`
	Request   string    `json:"request"`
	Response  string    `json:"response"`
	Status    int       `json:"status"`
	Duration  int64     `json:"duration_ms"`
	Error     string    `json:"error,omitempty"`
	CreatedAt time.Time `json:"created_at"`
}

type AuditLog struct {
	ID        string    `json:"id"`
	Action    string    `json:"action"`
	User      string    `json:"user"`
	Message   string    `json:"message"`
	CreatedAt time.Time `json:"created_at"`
}

type IntegrationRepository interface {
	Record(log IntegrationLog)
	List() []IntegrationLog
}

type AuditRepository interface {
	Record(action, user, message string)
	List() []AuditLog
}

type MemoryIntegrationRepository struct {
	mu   sync.RWMutex
	logs []IntegrationLog
}

func NewMemoryIntegrationRepository() *MemoryIntegrationRepository {
	return &MemoryIntegrationRepository{}
}

func (r *MemoryIntegrationRepository) Record(log IntegrationLog) {
	r.mu.Lock()
	defer r.mu.Unlock()
	log.ID = time.Now().Format("20060102150405.000000000")
	log.CreatedAt = time.Now()
	r.logs = append([]IntegrationLog{log}, r.logs...)
}

func (r *MemoryIntegrationRepository) List() []IntegrationLog {
	r.mu.RLock()
	defer r.mu.RUnlock()
	return append([]IntegrationLog(nil), r.logs...)
}

type MemoryAuditRepository struct {
	mu   sync.RWMutex
	logs []AuditLog
}

func NewMemoryAuditRepository() *MemoryAuditRepository { return &MemoryAuditRepository{} }

func (r *MemoryAuditRepository) Record(action, user, message string) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.logs = append([]AuditLog{{ID: time.Now().Format("20060102150405.000000000"), Action: action, User: user, Message: message, CreatedAt: time.Now()}}, r.logs...)
}

func (r *MemoryAuditRepository) List() []AuditLog {
	r.mu.RLock()
	defer r.mu.RUnlock()
	return append([]AuditLog(nil), r.logs...)
}

type PostgresIntegrationRepository struct {
	db       *gorm.DB
	tenantID string
}

func NewPostgresIntegrationRepository(store *database.Store) *PostgresIntegrationRepository {
	return &PostgresIntegrationRepository{db: store.DB, tenantID: store.TenantID}
}

func (r *PostgresIntegrationRepository) Record(log IntegrationLog) {
	model := database.IntegrationLogModel{
		TenantID:       r.tenantID,
		Endpoint:       log.Endpoint,
		Method:         log.Method,
		RequestBody:    toJSON(log.Request),
		ResponseBody:   toJSON(log.Response),
		ResponseTimeMS: int(log.Duration),
		HTTPStatus:     log.Status,
		Error:          log.Error,
	}
	_ = r.db.Create(&model).Error
}

func (r *PostgresIntegrationRepository) List() []IntegrationLog {
	var models []database.IntegrationLogModel
	r.db.Where("tenant_id = ?", r.tenantID).Order("created_at desc").Limit(200).Find(&models)
	items := make([]IntegrationLog, 0, len(models))
	for _, model := range models {
		items = append(items, IntegrationLog{
			ID:        model.ID,
			Endpoint:  model.Endpoint,
			Method:    model.Method,
			Request:   string(model.RequestBody),
			Response:  string(model.ResponseBody),
			Status:    model.HTTPStatus,
			Duration:  int64(model.ResponseTimeMS),
			Error:     model.Error,
			CreatedAt: model.CreatedAt,
		})
	}
	return items
}

type PostgresAuditRepository struct {
	db       *gorm.DB
	tenantID string
}

func NewPostgresAuditRepository(store *database.Store) *PostgresAuditRepository {
	return &PostgresAuditRepository{db: store.DB, tenantID: store.TenantID}
}

func (r *PostgresAuditRepository) Record(action, user, message string) {
	model := database.AuditLogModel{
		TenantID: r.tenantID,
		Action:   action,
		Entity:   user,
		Message:  message,
	}
	_ = r.db.Create(&model).Error
}

func (r *PostgresAuditRepository) List() []AuditLog {
	var models []database.AuditLogModel
	r.db.Where("tenant_id = ?", r.tenantID).Order("created_at desc").Limit(200).Find(&models)
	items := make([]AuditLog, 0, len(models))
	for _, model := range models {
		items = append(items, AuditLog{
			ID:        model.ID,
			Action:    model.Action,
			User:      model.Entity,
			Message:   model.Message,
			CreatedAt: model.CreatedAt,
		})
	}
	return items
}

func toJSON(value string) datatypes.JSON {
	if value == "" {
		return datatypes.JSON([]byte("{}"))
	}
	var probe any
	if err := json.Unmarshal([]byte(value), &probe); err == nil {
		return datatypes.JSON([]byte(value))
	}
	encoded, _ := json.Marshal(map[string]string{"raw": value})
	return datatypes.JSON(encoded)
}

func RegisterRoutes(r gin.IRouter, integrations IntegrationRepository, audits AuditRepository) {
	r.GET("/logs/integration", func(c *gin.Context) { c.JSON(http.StatusOK, integrations.List()) })
	r.GET("/logs/audit", func(c *gin.Context) { c.JSON(http.StatusOK, audits.List()) })
}
