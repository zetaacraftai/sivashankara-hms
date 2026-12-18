import { Navigate, Route, Routes } from 'react-router-dom';
import { useAuth } from './auth.jsx';
import Layout from './components/Layout.jsx';
import Login from './pages/Login.jsx';
import Dashboard from './pages/Dashboard.jsx';
import FrontDesk from './pages/FrontDesk.jsx';
import OpdToday from './pages/OpdToday.jsx';
import Appointments from './pages/Appointments.jsx';
import DoctorQueue from './pages/DoctorQueue.jsx';
import Inpatients from './pages/Inpatients.jsx';
import Beds from './pages/Beds.jsx';
import OtSchedule from './pages/OtSchedule.jsx';
import Worklist from './pages/Worklist.jsx';
import Pharmacy from './pages/Pharmacy.jsx';
import Billing from './pages/Billing.jsx';
import Ivf from './pages/Ivf.jsx';
import History from './pages/History.jsx';
import Reminders from './pages/Reminders.jsx';
import Admin from './pages/Admin.jsx';
import Display from './pages/Display.jsx';
import Portal from './portal/Portal.jsx';

export default function App() {
  const { user } = useAuth();
  return (
    <Routes>
      <Route path="/display" element={<Display />} />
      <Route path="/portal/*" element={<Portal />} />
      {!user ? <Route path="*" element={<Login />} /> : (
        <Route element={<Layout />}>
          <Route index element={<Dashboard />} />
          <Route path="desk" element={<FrontDesk />} />
          <Route path="opd" element={<OpdToday />} />
          <Route path="appointments" element={<Appointments />} />
          <Route path="queue" element={<DoctorQueue />} />
          <Route path="ip" element={<Inpatients />} />
          <Route path="ip/:id" element={<Inpatients />} />
          <Route path="beds" element={<Beds />} />
          <Route path="ot" element={<OtSchedule />} />
          <Route path="worklist" element={<Worklist />} />
          <Route path="pharmacy" element={<Pharmacy />} />
          <Route path="billing" element={<Billing />} />
          <Route path="ivf" element={<Ivf />} />
          <Route path="history" element={<History />} />
          <Route path="history/:key" element={<History />} />
          <Route path="reminders" element={<Reminders />} />
          <Route path="admin" element={<Admin />} />
          <Route path="*" element={<Navigate to="/" />} />
        </Route>
      )}
    </Routes>
  );
}
