package database

import (
	"errors"
	"os"
	"time"

	"go.uber.org/zap"
	"gorm.io/driver/postgres"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

const defaultTenantDocument = "00000000000000"

type Store struct {
	DB       *gorm.DB
	TenantID string
}

func Connect(log *zap.Logger) (*Store, error) {
	dsn := os.Getenv("DATABASE_URL")
	if dsn == "" {
		return nil, errors.New("DATABASE_URL not configured")
	}

	db, err := gorm.Open(postgres.Open(dsn), &gorm.Config{
		Logger: logger.Default.LogMode(logger.Warn),
	})
	if err != nil {
		return nil, err
	}

	sqlDB, err := db.DB()
	if err != nil {
		return nil, err
	}
	sqlDB.SetMaxOpenConns(8)
	sqlDB.SetMaxIdleConns(4)
	sqlDB.SetConnMaxLifetime(30 * time.Minute)

	tenantID, err := ensureDefaultTenant(db)
	if err != nil {
		return nil, err
	}
	log.Info("postgres connected", zap.String("tenant_id", tenantID))
	return &Store{DB: db, TenantID: tenantID}, nil
}

func ensureDefaultTenant(db *gorm.DB) (string, error) {
	var id string
	err := db.Raw("select id::text from tenants where document = ? and deleted_at is null limit 1", defaultTenantDocument).Scan(&id).Error
	if err != nil {
		return "", err
	}
	if id != "" {
		return id, nil
	}
	err = db.Raw(`
		insert into tenants (name, document, status)
		values ('Portal CIOT Demo', ?, 'active')
		returning id::text
	`, defaultTenantDocument).Scan(&id).Error
	return id, err
}
