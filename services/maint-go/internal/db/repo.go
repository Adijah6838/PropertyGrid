package db

import (
	"context"
	"fmt"

	"propertygrid/maintenance/internal/model"

	"github.com/jackc/pgx/v5/pgxpool"
)

type Repo struct {
	pool *pgxpool.Pool
}

func NewRepo(pool *pgxpool.Pool) *Repo {
	return &Repo{pool: pool}
}

func (r *Repo) CreateRequest(ctx context.Context, req model.MaintenanceRequest) (int, error) {
	var id int
	err := r.pool.QueryRow(ctx,
		`INSERT INTO maintenance_requests (unit_id, tenant_id, title, description, urgency, status)
		 VALUES ($1, $2, $3, $4, $5, 'open') RETURNING id`,
		req.UnitID, req.TenantID, req.Title, req.Description, req.Urgency,
	).Scan(&id)

	return id, err
}

func (r *Repo) AssignContractor(ctx context.Context, requestID int, contractorID int) error {
	tx, err := r.pool.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)

	cmdTag, err := tx.Exec(ctx,
		`UPDATE maintenance_requests SET status = 'assigned' WHERE id = $1 AND status = 'open'`,
		requestID,
	)
	if err != nil {
		return err
	}
	if cmdTag.RowsAffected() == 0 {
		return fmt.Errorf("request not found or not in 'open' status")
	}

	_, err = tx.Exec(ctx,
		`INSERT INTO work_assignments (request_id, contractor_id) VALUES ($1, $2)`,
		requestID, contractorID,
	)
	if err != nil {
		return err
	}

	return tx.Commit(ctx)
}
