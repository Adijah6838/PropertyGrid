from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from .db import get_db_connection

app = FastAPI(title="PropertyGrid Reporting API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/api/reports/occupancy")
def get_occupancy_report():
    conn = get_db_connection()
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT count(*) FROM units")
            total_units = cur.fetchone()[0]
            
            cur.execute("SELECT count(*) FROM leases WHERE status = 'active'")
            active_leases = cur.fetchone()[0]
            
        occupancy_rate = (active_leases / total_units * 100) if total_units > 0 else 0.0
        
        return {
            "total_units": total_units,
            "active_leases": active_leases,
            "occupancy_rate_percent": round(occupancy_rate, 2)
        }
    finally:
        conn.close()

@app.get("/api/reports/maintenance")
def get_maintenance_report():
    conn = get_db_connection()
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT status, count(*) FROM maintenance_requests GROUP BY status")
            rows = cur.fetchall()
            
        stats = {row[0]: row[1] for row in rows}
        
        return {
            "open_requests": stats.get("open", 0),
            "assigned_requests": stats.get("assigned", 0),
            "in_progress_requests": stats.get("in_progress", 0),
            "resolved_requests": stats.get("resolved", 0)
        }
    finally:
        conn.close()