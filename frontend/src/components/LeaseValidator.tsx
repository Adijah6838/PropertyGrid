import { useState } from 'react';
import { api } from '../services/api';
import type { LeaseCheckResult } from '../services/api';

export default function LeaseValidator() {
  const [startDate, setStartDate] = useState('2026-01-01');
  const [endDate, setEndDate] = useState('2027-01-01');
  const [rent, setRent] = useState(1500);
  const [flagged, setFlagged] = useState(false);
  const [result, setResult] = useState<LeaseCheckResult | null>(null);

  const handleValidate = async () => {
    try {
      const res = await api.validateLease(startDate, endDate, rent, flagged);
      setResult(res);
    } catch (err) {
      alert("Failed to reach Rust API. Is it running on port 8093?");
    }
  };

  return (
    <div className="p-8 max-w-2xl">
      <h1 className="text-3xl font-bold text-gray-800 mb-6">Lease Validation Tool</h1>
      
      <div className="bg-white p-6 rounded-lg shadow space-y-4 mb-6">
        <div>
          <label className="block text-sm font-medium text-gray-700">Start Date</label>
          <input type="date" value={startDate} onChange={(e) => setStartDate(e.target.value)} className="mt-1 block w-full border border-gray-300 rounded-md p-2" />
        </div>
        <div>
          <label className="block text-sm font-medium text-gray-700">End Date</label>
          <input type="date" value={endDate} onChange={(e) => setEndDate(e.target.value)} className="mt-1 block w-full border border-gray-300 rounded-md p-2" />
        </div>
        <div>
          <label className="block text-sm font-medium text-gray-700">Monthly Rent ($)</label>
          <input type="number" value={rent} onChange={(e) => setRent(Number(e.target.value))} className="mt-1 block w-full border border-gray-300 rounded-md p-2" />
        </div>
        <div className="flex items-center">
          <input type="checkbox" checked={flagged} onChange={(e) => setFlagged(e.target.checked)} className="h-4 w-4 text-blue-600" />
          <label className="ml-2 block text-sm text-gray-900">Tenant flagged (bad credit / bankruptcy)</label>
        </div>
        <button onClick={handleValidate} className="bg-blue-600 text-white px-4 py-2 rounded shadow hover:bg-blue-700 transition">
          Validate Lease
        </button>
      </div>

      {result && (
        <div className={`p-6 rounded-lg shadow ${result.is_valid ? 'bg-green-50 border border-green-200' : 'bg-red-50 border border-red-200'}`}>
          <h2 className="text-xl font-bold mb-2">
            {result.is_valid ? '✅ Lease is Valid' : '❌ Invalid Lease'}
          </h2>
          <p className="text-sm text-gray-700 mb-2"><strong>Renewal Eligible:</strong> {result.is_eligible_for_renewal ? 'Yes' : 'No'}</p>
          {result.notice_deadline && (
            <p className="text-sm text-gray-700 mb-2"><strong>Notice Deadline:</strong> {result.notice_deadline}</p>
          )}
          {!result.is_valid && (
            <ul className="list-disc pl-5 space-y-1 text-red-700">
              {result.errors.map((e, i) => (
                <li key={i}>{e}</li>
              ))}
            </ul>
          )}
        </div>
      )}
    </div>
  );
}