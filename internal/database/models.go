package database

import (
	"time"

	"gorm.io/datatypes"
)

type TACModel struct {
	ID                string     `gorm:"column:id;default:gen_random_uuid()"`
	TenantID          string     `gorm:"column:tenant_id"`
	RoadcardFavoredID string     `gorm:"column:roadcard_favored_id"`
	Name              string     `gorm:"column:name"`
	CPF               string     `gorm:"column:cpf"`
	RNTRC             string     `gorm:"column:rntrc"`
	Phone             string     `gorm:"column:phone"`
	Email             string     `gorm:"column:email"`
	CEP               string     `gorm:"column:cep"`
	Address           string     `gorm:"column:address"`
	City              string     `gorm:"column:city"`
	UF                string     `gorm:"column:uf"`
	IBGE              string     `gorm:"column:ibge"`
	Status            string     `gorm:"column:status"`
	CreatedAt         time.Time  `gorm:"column:created_at"`
	UpdatedAt         time.Time  `gorm:"column:updated_at"`
	DeletedAt         *time.Time `gorm:"column:deleted_at"`
}

func (TACModel) TableName() string { return "tac" }

type TripModel struct {
	ID              string     `gorm:"column:id;default:gen_random_uuid()"`
	TenantID        string     `gorm:"column:tenant_id"`
	TACID           string     `gorm:"column:tac_id"`
	Plate           string     `gorm:"column:plate"`
	TrailerPlate    string     `gorm:"column:trailer_plate"`
	Axles           int        `gorm:"column:axles"`
	Origin          string     `gorm:"column:origin"`
	Destination     string     `gorm:"column:destination"`
	OriginCEP       string     `gorm:"column:origin_cep"`
	DestinationCEP  string     `gorm:"column:destination_cep"`
	OriginCity      string     `gorm:"column:origin_city"`
	DestinationCity string     `gorm:"column:destination_city"`
	DistanceKM      float64    `gorm:"column:distance_km"`
	FreightValue    float64    `gorm:"column:freight_value"`
	StartDate       time.Time  `gorm:"column:start_date"`
	ExpectedEndDate time.Time  `gorm:"column:expected_end_date"`
	PaymentMethod   string     `gorm:"column:payment_method"`
	Notes           string     `gorm:"column:notes"`
	Status          string     `gorm:"column:status"`
	CreatedAt       time.Time  `gorm:"column:created_at"`
	UpdatedAt       time.Time  `gorm:"column:updated_at"`
	DeletedAt       *time.Time `gorm:"column:deleted_at"`
}

func (TripModel) TableName() string { return "trips" }

type CIOTModel struct {
	ID             string         `gorm:"column:id;default:gen_random_uuid()"`
	TenantID       string         `gorm:"column:tenant_id"`
	TripID         string         `gorm:"column:trip_id"`
	Number         string         `gorm:"column:number"`
	Protocol       string         `gorm:"column:protocol"`
	Status         string         `gorm:"column:status"`
	RequestJSON    datatypes.JSON `gorm:"column:request_json"`
	ResponseJSON   datatypes.JSON `gorm:"column:response_json"`
	ResponseTimeMS int            `gorm:"column:response_time_ms"`
	ReturnCode     string         `gorm:"column:return_code"`
	ReturnMessage  string         `gorm:"column:return_message"`
	IssuedAt       *time.Time     `gorm:"column:issued_at"`
	ClosedAt       *time.Time     `gorm:"column:closed_at"`
	CanceledAt     *time.Time     `gorm:"column:canceled_at"`
	CreatedAt      time.Time      `gorm:"column:created_at"`
	UpdatedAt      time.Time      `gorm:"column:updated_at"`
	DeletedAt      *time.Time     `gorm:"column:deleted_at"`
}

func (CIOTModel) TableName() string { return "ciots" }

type IntegrationLogModel struct {
	ID             string         `gorm:"column:id;default:gen_random_uuid()"`
	TenantID       string         `gorm:"column:tenant_id"`
	Endpoint       string         `gorm:"column:endpoint"`
	Method         string         `gorm:"column:method"`
	HeadersJSON    datatypes.JSON `gorm:"column:headers_json"`
	RequestBody    datatypes.JSON `gorm:"column:request_body"`
	ResponseBody   datatypes.JSON `gorm:"column:response_body"`
	ResponseTimeMS int            `gorm:"column:response_time_ms"`
	HTTPStatus     int            `gorm:"column:http_status"`
	Error          string         `gorm:"column:error"`
	CreatedAt      time.Time      `gorm:"column:created_at"`
}

func (IntegrationLogModel) TableName() string { return "integration_logs" }

type AuditLogModel struct {
	ID        string     `gorm:"column:id;default:gen_random_uuid()"`
	TenantID  string     `gorm:"column:tenant_id"`
	Action    string     `gorm:"column:action"`
	Entity    string     `gorm:"column:entity"`
	Message   string     `gorm:"column:message"`
	CreatedAt time.Time  `gorm:"column:created_at"`
	DeletedAt *time.Time `gorm:"-"`
}

func (AuditLogModel) TableName() string { return "audit_logs" }
