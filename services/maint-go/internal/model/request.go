package model

type MaintenanceRequest struct {
	ID          int    `json:"id,omitempty"`
	UnitID      int    `json:"unit_id"`
	TenantID    int    `json:"tenant_id"`
	Title       string `json:"title"`
	Description string `json:"description"`
	Urgency     string `json:"urgency"`
}

type AssignRequest struct {
	ContractorID int `json:"contractor_id"`
}
