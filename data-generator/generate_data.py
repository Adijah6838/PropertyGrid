import os
import random
from datetime import datetime, timedelta
import psycopg2
from psycopg2.extras import execute_values
from dotenv import load_dotenv
from faker import Faker

load_dotenv()

PG = dict(
    host=os.getenv("PGHOST", "localhost"),
    port=int(os.getenv("PGPORT", "5432")),
    dbname=os.getenv("PGDATABASE", "propertygrid"),
    user=os.getenv("PGUSER", "postgres"),
    password=os.getenv("PGPASSWORD", ""),
)

RNG = random.Random(42)
FAKE = Faker()
FAKE.seed_instance(42)

NUM_PROPERTIES = 10
BUILDINGS_PER_PROP = 2
UNITS_PER_BUILDING = 50
TENANTS = 2000
MAINTENANCE = 5000

def connect():
    return psycopg2.connect(**PG)

def wipe(conn):
    tables = [
        "audit_logs", "bookings", "facilities", "inspections",
        "work_assignments", "maintenance_requests", "contractors",
        "account_entries", "charge_schedules", "lease_versions", "leases",
        "tenants", "units", "buildings", "properties"
    ]
    with conn.cursor() as cur:
        cur.execute("TRUNCATE " + ", ".join(tables) + " RESTART IDENTITY CASCADE")
    conn.commit()
    print("[wipe] all tables truncated")

def seed_properties(conn):
    props = [(f"Property-{i+1}", FAKE.address()) for i in range(NUM_PROPERTIES)]
    with conn.cursor() as cur:
        execute_values(cur, "INSERT INTO properties(name, address) VALUES %s RETURNING id", props)
        ids = [r[0] for r in cur.fetchall()]
    conn.commit()
    print(f"[properties] {len(ids)} inserted")
    return ids

def seed_buildings(conn, prop_ids):
    rows = []
    for pid in prop_ids:
        for b in range(BUILDINGS_PER_PROP):
            rows.append((pid, f"Building {b+1}", RNG.randint(2, 10)))
    with conn.cursor() as cur:
        execute_values(cur, "INSERT INTO buildings(property_id, name, floors) VALUES %s RETURNING id", rows)
        ids = [r[0] for r in cur.fetchall()]
    conn.commit()
    print(f"[buildings] {len(ids)} inserted")
    return ids

def seed_units(conn, building_ids):
    rows = []
    for bid in building_ids:
        for u in range(UNITS_PER_BUILDING):
            rows.append((
                bid, f"Unit-{u+1:03d}", RNG.randint(1, 4), RNG.choice([1.0, 1.5, 2.0]),
                RNG.randint(500, 2000)
            ))
    with conn.cursor() as cur:
        execute_values(cur, "INSERT INTO units(building_id, unit_number, bedrooms, bathrooms, sq_footage) VALUES %s RETURNING id", rows)
        ids = [r[0] for r in cur.fetchall()]
    conn.commit()
    print(f"[units] {len(ids)} inserted")
    return ids

def seed_tenants(conn):
    rows = []
    for _ in range(TENANTS):
        rows.append((FAKE.name(), FAKE.unique.email(), FAKE.phone_number()[:20]))
    with conn.cursor() as cur:
        execute_values(cur, "INSERT INTO tenants(full_name, email, phone) VALUES %s RETURNING id", rows)
        ids = [r[0] for r in cur.fetchall()]
    conn.commit()
    print(f"[tenants] {len(ids)} inserted")
    return ids

def seed_leases(conn, unit_ids, tenant_ids):
    rows = []
    leased_units = RNG.sample(unit_ids, min(len(unit_ids), len(tenant_ids)))
    
    for uid, tid in zip(leased_units, tenant_ids):
        start = datetime.now().date() - timedelta(days=RNG.randint(0, 365))
        end = start + timedelta(days=365)
        rows.append((uid, tid, start, end, RNG.randint(1000, 5000), "active"))
        
    with conn.cursor() as cur:
        execute_values(cur, "INSERT INTO leases(unit_id, tenant_id, start_date, end_date, monthly_rent, status) VALUES %s RETURNING id", rows)
        ids = [r[0] for r in cur.fetchall()]
    conn.commit()
    print(f"[leases] {len(ids)} inserted")
    return ids

def seed_contractors(conn):
    rows = [(FAKE.company(), RNG.choice(["plumbing", "electrical", "hvac", "general"]), FAKE.phone_number()[:20]) for _ in range(20)]
    with conn.cursor() as cur:
        execute_values(cur, "INSERT INTO contractors(name, specialty, phone) VALUES %s RETURNING id", rows)
        ids = [r[0] for r in cur.fetchall()]
    conn.commit()
    print(f"[contractors] {len(ids)} inserted")
    return ids

def seed_maintenance(conn, unit_ids, tenant_ids):
    rows = []
    for _ in range(MAINTENANCE):
        uid = RNG.choice(unit_ids)
        tid = RNG.choice(tenant_ids)
        rows.append((
            uid, tid, FAKE.sentence(nb_words=4), FAKE.paragraph(),
            RNG.choice(["low", "medium", "high", "emergency"]),
            RNG.choice(["open", "assigned", "in_progress", "resolved"])
        ))
    with conn.cursor() as cur:
        execute_values(cur, "INSERT INTO maintenance_requests(unit_id, tenant_id, title, description, urgency, status) VALUES %s RETURNING id", rows)
        ids = [r[0] for r in cur.fetchall()]
    conn.commit()
    print(f"[maintenance_requests] {len(ids)} inserted")
    return ids

def main():
    print("PropertyGrid Data Generator")
    conn = connect()
    try:
        wipe(conn)
        prop_ids = seed_properties(conn)
        building_ids = seed_buildings(conn, prop_ids)
        unit_ids = seed_units(conn, building_ids)
        tenant_ids = seed_tenants(conn)
        
        lease_ids = seed_leases(conn, unit_ids, tenant_ids)
        
        seed_contractors(conn)
        seed_maintenance(conn, unit_ids, tenant_ids)
        
        with conn.cursor() as cur:
            cur.execute("SELECT count(*) FROM units")
            n_units = cur.fetchone()[0]
            cur.execute("SELECT count(*) FROM leases")
            n_leases = cur.fetchone()[0]
            cur.execute("SELECT count(*) FROM maintenance_requests")
            n_maint = cur.fetchone()[0]
            
        print(f"\n=== SUMMARY ===")
        print(f"units: {n_units}")
        print(f"leases: {n_leases}")
        print(f"maintenance requests: {n_maint}")
    finally:
        conn.close()

if __name__ == "__main__":
    main()