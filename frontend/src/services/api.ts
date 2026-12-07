import axios from 'axios';

const PYTHON_API = 'http://localhost:8095';
const RUST_API = 'http://localhost:8093';

export interface OccupancyReport {
  total_units: number;
  active_leases: number;
  occupancy_rate_percent: number;
}

export interface LeaseCheckResult {
  is_valid: boolean;
  notice_deadline: string | null;
  is_eligible_for_renewal: boolean;
  errors: string[];
}

export const api = {
  getOccupancyReport: async (): Promise<OccupancyReport> => {
    const res = await axios.get(`${PYTHON_API}/api/reports/occupancy`);
    return res.data;
  },

  validateLease: async (start_date: string, end_date: string, monthly_rent: number, is_tenant_flagged: boolean): Promise<LeaseCheckResult> => {
    const res = await axios.post(`${RUST_API}/api/lease/validate`, {
      start_date,
      end_date,
      monthly_rent,
      is_tenant_flagged
    });
    return res.data;
  }
};