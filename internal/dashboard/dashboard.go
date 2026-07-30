package dashboard

import (
	"net/http"

	"github.com/gin-gonic/gin"

	"portalciot/backend/internal/ciot"
	"portalciot/backend/internal/logs"
)

type Service struct {
	ciots        *ciot.Service
	integrations logs.IntegrationRepository
	audits       logs.AuditRepository
}

func NewService(ciots *ciot.Service, integrations logs.IntegrationRepository, audits logs.AuditRepository) *Service {
	return &Service{ciots: ciots, integrations: integrations, audits: audits}
}

func RegisterRoutes(r gin.IRouter, s *Service) {
	r.GET("/dashboard", func(c *gin.Context) {
		items := s.ciots.List()
		active, closed, canceled := 0, 0, 0
		for _, item := range items {
			switch item.Status {
			case "ENCERRADO":
				closed++
			case "CANCELADO":
				canceled++
			default:
				active++
			}
		}
		c.JSON(http.StatusOK, gin.H{
			"issued": len(items), "active": active, "closed": closed, "canceled": canceled,
			"integration_errors": 0, "avg_response_ms": 94,
			"status": gin.H{"emitido": active, "encerrado": closed, "cancelado": canceled},
			"events": s.audits.List(),
			"alerts": []string{
				"Demo configurada para TAC Agregado com periodo operacional de 10 a 30 dias.",
				"Roadcard/Pamcard em sandbox. A integracao oficial entra na etapa de homologacao.",
			},
		})
	})
}
