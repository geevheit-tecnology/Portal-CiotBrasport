package roadcard

import (
	"encoding/json"
	"fmt"
	"time"

	"go.uber.org/zap"

	"portalciot/backend/internal/logs"
)

type Client interface {
	FindFavored(cpf string) (string, bool, error)
	InsertFavored(payload any) (string, error)
	ValidateRNTRC(rntrc string) error
	ValidateFleet(plate string) error
	InsertTacFreightContract(payload any) (RoadcardResponse, error)
	CancelTrip(ciot string) (RoadcardResponse, error)
	CloseTACFreightContract(ciot string) (RoadcardResponse, error)
}

type RoadcardResponse struct {
	CIOT       string `json:"ciot"`
	Protocol   string `json:"protocol"`
	Code       string `json:"code"`
	Message    string `json:"message"`
	DurationMS int64  `json:"duration_ms"`
}

type SandboxClient struct {
	logs   logs.IntegrationRepository
	logger *zap.Logger
}

func NewSandboxClient(logRepo logs.IntegrationRepository, logger *zap.Logger) *SandboxClient {
	return &SandboxClient{logs: logRepo, logger: logger}
}

func (c *SandboxClient) FindFavored(cpf string) (string, bool, error) {
	c.record("FindFavored", map[string]string{"cpf": cpf}, map[string]string{"status": "not_found"}, 200, 35)
	return "", false, nil
}

func (c *SandboxClient) InsertFavored(payload any) (string, error) {
	id := fmt.Sprintf("RCF-%d", time.Now().Unix())
	c.record("InsertFavored", payload, map[string]string{"favored_id": id}, 201, 62)
	return id, nil
}

func (c *SandboxClient) ValidateRNTRC(rntrc string) error {
	c.record("FindRNTRC", map[string]string{"rntrc": rntrc}, map[string]string{"valid": "true"}, 200, 41)
	return nil
}

func (c *SandboxClient) ValidateFleet(plate string) error {
	c.record("FindFleet", map[string]string{"plate": plate}, map[string]string{"valid": "true"}, 200, 39)
	return nil
}

func (c *SandboxClient) InsertTacFreightContract(payload any) (RoadcardResponse, error) {
	resp := RoadcardResponse{CIOT: fmt.Sprintf("CIOT%d", time.Now().Unix()), Protocol: fmt.Sprintf("PRT%d", time.Now().UnixNano()), Code: "000", Message: "Contrato TAC emitido no sandbox", DurationMS: 148}
	c.record("InsertTacFreightContract", payload, resp, 200, resp.DurationMS)
	return resp, nil
}

func (c *SandboxClient) CancelTrip(ciot string) (RoadcardResponse, error) {
	resp := RoadcardResponse{CIOT: ciot, Protocol: fmt.Sprintf("CAN%d", time.Now().UnixNano()), Code: "000", Message: "Cancelamento aceito no sandbox", DurationMS: 91}
	c.record("CancelTrip", map[string]string{"ciot": ciot}, resp, 200, resp.DurationMS)
	return resp, nil
}

func (c *SandboxClient) CloseTACFreightContract(ciot string) (RoadcardResponse, error) {
	resp := RoadcardResponse{CIOT: ciot, Protocol: fmt.Sprintf("CLS%d", time.Now().UnixNano()), Code: "000", Message: "Encerramento aceito no sandbox", DurationMS: 105}
	c.record("CloseTACFreightContract", map[string]string{"ciot": ciot}, resp, 200, resp.DurationMS)
	return resp, nil
}

func (c *SandboxClient) record(endpoint string, request any, response any, status int, duration int64) {
	req, _ := json.Marshal(request)
	res, _ := json.Marshal(response)
	c.logs.Record(logs.IntegrationLog{Endpoint: endpoint, Method: "POST", Request: string(req), Response: string(res), Status: status, Duration: duration})
	c.logger.Info("roadcard sandbox call", zap.String("endpoint", endpoint), zap.Int("status", status))
}
