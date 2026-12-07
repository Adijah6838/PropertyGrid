import { useEffect, useState } from 'react';
import { api } from '../services/api';
import type { OccupancyReport } from '../services/api';

export default function Dashboard() {
  const [report, setReport] = useState<OccupancyReport | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    api.getOccupancyReport()
      .then(data => setReport(data))
      .catch(err => {
        console.error(err);
        alert('Failed to fetch report. Is the Python API running on 8095?');
      })
      .finally(() => setLoading(false));
  }, []);

  if (loading) return <div className="p-8 text-xl">Loading report...</div>;

  return (
    <div className="p-8 space-y-8">
      <h1 className="text-3xl font-bold text-gray-800">Property Operations Dashboard</h1>
      
      <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
        <div className="bg-white p-6 rounded-lg shadow">
          <h2 className="text-sm font-semibold text-gray-500 uppercase">Total Units</h2>
          <p className="text-4xl font-bold text-blue-600 mt-2">{report?.total_units}</p>
        </div>

        <div className="bg-white p-6 rounded-lg shadow">
          <h2 className="text-sm font-semibold text-gray-500 uppercase">Active Leases</h2>
          <p className="text-4xl font-bold text-green-600 mt-2">{report?.active_leases}</p>
        </div>

        <div className="bg-white p-6 rounded-lg shadow">
          <h2 className="text-sm font-semibold text-gray-500 uppercase">Occupancy Rate</h2>
          <p className="text-4xl font-bold text-indigo-600 mt-2">{report?.occupancy_rate_percent}%</p>
        </div>
      </div>
    </div>
  );
}