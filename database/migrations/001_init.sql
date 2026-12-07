-- ============================================================
-- PropertyGrid — Initial Schema
-- Migration: 001_init
-- ============================================================

BEGIN;

-- Enable btree_gist for EXCLUDE constraints (prevents overlapping leases)
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- ---------- 1. properties ----------
CREATE TABLE properties (
    id              SERIAL PRIMARY KEY,
    name            VARCHAR(120) NOT NULL UNIQUE,
    address         TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------- 2. buildings ----------
CREATE TABLE buildings (
    id              SERIAL PRIMARY KEY,
    property_id     INTEGER NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
    name            VARCHAR(120) NOT NULL,
    floors          INTEGER NOT NULL DEFAULT 1
);

-- ---------- 3. units ----------
CREATE TABLE units (
    id              SERIAL PRIMARY KEY,
    building_id     INTEGER NOT NULL REFERENCES buildings(id) ON DELETE CASCADE,
    unit_number     VARCHAR(40) NOT NULL,
    bedrooms        INTEGER NOT NULL,
    bathrooms       NUMERIC(3,1) NOT NULL,
    sq_footage      INTEGER NOT NULL,
    UNIQUE(building_id, unit_number)
);
CREATE INDEX idx_units_building ON units(building_id);

-- ---------- 4. tenants ----------
CREATE TABLE tenants (
    id              SERIAL PRIMARY KEY,
    full_name       VARCHAR(120) NOT NULL,
    email           VARCHAR(160) NOT NULL UNIQUE,
    phone           VARCHAR(40),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------- 5. leases ----------
CREATE TABLE leases (
    id              SERIAL PRIMARY KEY,
    unit_id         INTEGER NOT NULL REFERENCES units(id) ON DELETE RESTRICT,
    tenant_id       INTEGER NOT NULL REFERENCES tenants(id) ON DELETE RESTRICT,
    start_date      DATE NOT NULL,
    end_date        DATE NOT NULL,
    monthly_rent    NUMERIC(12,2) NOT NULL CHECK (monthly_rent > 0),
    status          VARCHAR(20) NOT NULL DEFAULT 'active'
                    CHECK (status IN ('draft', 'active', 'expired', 'terminated')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    
    -- Prevent overlapping active leases for the same unit
    CONSTRAINT no_overlapping_leases EXCLUDE USING gist (
        unit_id WITH =,
        daterange(start_date, end_date, '[]') WITH &&
    ) WHERE (status = 'active')
);
CREATE INDEX idx_leases_unit ON leases(unit_id);
CREATE INDEX idx_leases_tenant ON leases(tenant_id);

-- ---------- 6. lease_versions ----------
-- Immutable audit trail of lease changes
CREATE TABLE lease_versions (
    id              BIGSERIAL PRIMARY KEY,
    lease_id        INTEGER NOT NULL REFERENCES leases(id) ON DELETE CASCADE,
    version_number  INTEGER NOT NULL,
    terms_snapshot  JSONB NOT NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE(lease_id, version_number)
);

-- ---------- 7. charge_schedules ----------
CREATE TABLE charge_schedules (
    id              SERIAL PRIMARY KEY,
    lease_id        INTEGER NOT NULL REFERENCES leases(id) ON DELETE CASCADE,
    charge_type     VARCHAR(40) NOT NULL, -- 'rent', 'utilities', 'parking', 'late_fee'
    amount          NUMERIC(12,2) NOT NULL,
    due_day_of_month INTEGER NOT NULL CHECK (due_day_of_month BETWEEN 1 AND 31)
);

-- ---------- 8. account_entries ----------
-- Immutable financial ledger. Entries are NEVER updated or deleted.
CREATE TABLE account_entries (
    id              BIGSERIAL PRIMARY KEY,
    tenant_id       INTEGER NOT NULL REFERENCES tenants(id) ON DELETE RESTRICT,
    lease_id        INTEGER REFERENCES leases(id),
    entry_type      VARCHAR(20) NOT NULL CHECK (entry_type IN ('charge', 'payment', 'credit', 'adjustment')),
    amount          NUMERIC(12,2) NOT NULL CHECK (amount <> 0),
    description     TEXT,
    idempotency_key VARCHAR(64) NOT NULL UNIQUE, -- Prevents duplicate charges
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_account_tenant ON account_entries(tenant_id);

-- ---------- 9. contractors ----------
CREATE TABLE contractors (
    id              SERIAL PRIMARY KEY,
    name            VARCHAR(120) NOT NULL,
    specialty       VARCHAR(60) NOT NULL,
    phone           VARCHAR(40)
);

-- ---------- 10. maintenance_requests ----------
CREATE TABLE maintenance_requests (
    id              SERIAL PRIMARY KEY,
    unit_id         INTEGER NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    tenant_id       INTEGER REFERENCES tenants(id),
    title           VARCHAR(120) NOT NULL,
    description     TEXT,
    urgency         VARCHAR(20) NOT NULL DEFAULT 'medium'
                    CHECK (urgency IN ('low', 'medium', 'high', 'emergency')),
    status          VARCHAR(20) NOT NULL DEFAULT 'open'
                    CHECK (status IN ('open', 'assigned', 'in_progress', 'resolved', 'cancelled')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    resolved_at     TIMESTAMPTZ
);
CREATE INDEX idx_maint_unit ON maintenance_requests(unit_id);

-- ---------- 11. work_assignments ----------
CREATE TABLE work_assignments (
    id              BIGSERIAL PRIMARY KEY,
    request_id      INTEGER NOT NULL REFERENCES maintenance_requests(id) ON DELETE CASCADE,
    contractor_id   INTEGER NOT NULL REFERENCES contractors(id) ON DELETE RESTRICT,
    assigned_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    completed_at    TIMESTAMPTZ,
    completion_notes TEXT
);

-- ---------- 12. inspections ----------
CREATE TABLE inspections (
    id              BIGSERIAL PRIMARY KEY,
    unit_id         INTEGER NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    inspector_name  VARCHAR(120) NOT NULL,
    scheduled_date  DATE NOT NULL,
    passed          BOOLEAN,
    notes           TEXT
);

-- ---------- 13. facilities ----------
CREATE TABLE facilities (
    id              SERIAL PRIMARY KEY,
    property_id     INTEGER NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
    name            VARCHAR(120) NOT NULL,
    capacity        INTEGER NOT NULL
);

-- ---------- 14. bookings ----------
CREATE TABLE bookings (
    id              SERIAL PRIMARY KEY,
    facility_id     INTEGER NOT NULL REFERENCES facilities(id) ON DELETE CASCADE,
    tenant_id       INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    booking_date    DATE NOT NULL,
    start_time      TIME NOT NULL,
    end_time        TIME NOT NULL
);

-- ---------- 15. audit_logs ----------
CREATE TABLE audit_logs (
    id              BIGSERIAL PRIMARY KEY,
    occurred_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    actor_id        INTEGER REFERENCES tenants(id) ON DELETE SET NULL,
    action          VARCHAR(80) NOT NULL,
    entity_type     VARCHAR(60) NOT NULL,
    entity_id       VARCHAR(60) NOT NULL,
    details         JSONB NOT NULL DEFAULT '{}'::jsonb
);
CREATE INDEX idx_audit_entity ON audit_logs(entity_type, entity_id);

COMMIT;