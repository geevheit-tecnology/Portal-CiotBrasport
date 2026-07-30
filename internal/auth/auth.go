package auth

import (
	"net/http"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
	"golang.org/x/crypto/bcrypt"

	"portalciot/backend/internal/logs"
)

const jwtSecret = "dev-secret-change-before-production"

type Service struct {
	passwordHash []byte
	audit        logs.AuditRepository
}

type LoginRequest struct {
	Email    string `json:"email" binding:"required,email"`
	Password string `json:"password" binding:"required"`
}

func NewService(audit logs.AuditRepository) *Service {
	hash, _ := bcrypt.GenerateFromPassword([]byte("admin123"), bcrypt.DefaultCost)
	return &Service{passwordHash: hash, audit: audit}
}

func RegisterRoutes(r gin.IRouter, s *Service) {
	r.POST("/auth/login", s.login)
	r.POST("/auth/refresh", s.refresh)
	r.GET("/auth/profile", s.Middleware(), s.profile)
}

func (s *Service) login(c *gin.Context) {
	var req LoginRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	if req.Email != "admin@portalciot.local" || bcrypt.CompareHashAndPassword(s.passwordHash, []byte(req.Password)) != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "credenciais invalidas"})
		return
	}
	token := sign(req.Email, 20*time.Minute)
	refresh := sign(req.Email, 24*time.Hour)
	s.audit.Record("login", req.Email, "Sessao iniciada")
	c.JSON(http.StatusOK, gin.H{"access_token": token, "refresh_token": refresh, "user": profilePayload(req.Email)})
}

func (s *Service) refresh(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"access_token": sign("admin@portalciot.local", 20*time.Minute)})
}

func (s *Service) profile(c *gin.Context) {
	c.JSON(http.StatusOK, profilePayload(c.GetString("user")))
}

func (s *Service) Middleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		raw := strings.TrimPrefix(c.GetHeader("Authorization"), "Bearer ")
		token, err := jwt.Parse(raw, func(token *jwt.Token) (interface{}, error) { return []byte(jwtSecret), nil })
		if err != nil || !token.Valid {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "token invalido"})
			return
		}
		sub, _ := token.Claims.GetSubject()
		c.Set("user", sub)
		c.Next()
	}
}

func sign(sub string, ttl time.Duration) string {
	claims := jwt.RegisteredClaims{Subject: sub, ExpiresAt: jwt.NewNumericDate(time.Now().Add(ttl)), IssuedAt: jwt.NewNumericDate(time.Now())}
	token, _ := jwt.NewWithClaims(jwt.SigningMethodHS256, claims).SignedString([]byte(jwtSecret))
	return token
}

func profilePayload(email string) gin.H {
	return gin.H{"id": "user-admin", "name": "Administrador CIOT", "email": email, "role": "admin", "permissions": []string{"ciot:create", "ciot:close", "logs:read"}}
}
