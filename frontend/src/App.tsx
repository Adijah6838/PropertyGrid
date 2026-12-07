import { useState } from 'react';
import Dashboard from './components/Dashboard';
import LeaseValidator from './components/LeaseValidator';

function App() {
  const [activeTab, setActiveTab] = useState('dashboard');

  return (
    <div className="min-h-screen flex flex-col">
      <nav className="bg-slate-800 text-white shadow-md">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex items-center justify-between h-16">
            <div className="flex items-center">
              <span className="font-bold text-xl tracking-wider text-emerald-400">PROPERTYGRID</span>
            </div>
            <div className="flex space-x-4">
              <button 
                onClick={() => setActiveTab('dashboard')}
                className={`px-3 py-2 rounded-md text-sm font-medium ${activeTab === 'dashboard' ? 'bg-slate-900 text-white' : 'text-gray-300 hover:bg-slate-700 hover:text-white'}`}
              >
                Dashboard
              </button>
              <button 
                onClick={() => setActiveTab('validator')}
                className={`px-3 py-2 rounded-md text-sm font-medium ${activeTab === 'validator' ? 'bg-slate-900 text-white' : 'text-gray-300 hover:bg-slate-700 hover:text-white'}`}
              >
                Lease Validator
              </button>
            </div>
          </div>
        </div>
      </nav>

      <main className="flex-1 max-w-7xl w-full mx-auto">
        {activeTab === 'dashboard' && <Dashboard />}
        {activeTab === 'validator' && <LeaseValidator />}
      </main>
    </div>
  );
}

export default App;