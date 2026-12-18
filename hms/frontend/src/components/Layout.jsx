import { useEffect, useState } from 'react';
import { Link, NavLink, Outlet, useLocation } from 'react-router-dom';
import { api, ROLE_LABEL, tvLinkProps, figureLink, loadDeptColors, deptCls } from '../api.js';
import { useAuth } from '../auth.jsx';
import { Icon, Cross, useSocket } from './ui.jsx';
import AlarmCenter from './AlarmCenter.jsx';
import CallAlarm from './CallAlarm.jsx';
import DoctorAlerts from './DoctorAlerts.jsx';

// Navigation per role. Admin sees everything.
const NAV = [
  { to: '/', icon: 'home', label: 'Overview', roles: '*' },
  { group: 'Patient flow' },
  { to: '/desk', icon: 'desk', label: 'Front desk', roles: 'receptionist' },
  { to: '/opd', icon: 'queue', label: "Today's OPD", roles: 'receptionist,doctor,nurse' },
  { to: '/queue', icon: 'users', label: 'My queue', roles: 'doctor' },
  { to: '/appointments', icon: 'cal', label: 'Appointments', roles: 'receptionist' },
  { to: '/ip', icon: 'bed', label: 'In-patients', roles: 'doctor,nurse,receptionist' },
  { to: '/beds', icon: 'bed', label: 'Bed board', roles: 'receptionist,nurse,doctor,admin' },
  { to: '/ot', icon: 'scalpel', label: 'OT schedule', roles: 'doctor,nurse' },
  { group: 'Departments' },
  { to: '/worklist', icon: 'flask', label: 'Lab & imaging', roles: 'lab_tech,radiology_tech' },
  { to: '/pharmacy', icon: 'pill', label: 'Pharmacy', roles: 'pharmacist' },
  { to: '/billing', icon: 'bill', label: 'Billing', roles: 'receptionist,billing' },
  { to: '/ivf', icon: 'heart', label: 'IVF & embryology', roles: 'doctor,nurse,lab_tech,receptionist', dept: 'IVF' },
  { group: 'Tools' },
  { to: '/history', icon: 'history', label: 'Patient history', roles: 'doctor,nurse,receptionist,billing,lab_tech,radiology_tech,pharmacist' },
  { to: '/reminders', icon: 'bell', label: 'Reminders', roles: '*' },
  { to: '/admin', icon: 'chart', label: 'Admin & reports', roles: 'admin' },
];

function allowed(item, user) {
  if (item.group) return true;
  if (user.role === 'admin') return true;
  if (item.roles !== '*' && !item.roles.split(',').includes(user.role)) return false;
  if (item.dept && user.dept_code && user.dept_code !== item.dept) return false;
  if (item.dept && !user.dept_code && user.role !== 'receptionist') return false;
  return true;
}

export default function Layout() {
  useEffect(() => { loadDeptColors(); }, []);
  const { user, logout } = useAuth();
  const [counts, setCounts] = useState(null);
  const [open, setOpen] = useState(false);
  const loc = useLocation();
  useEffect(() => setOpen(false), [loc.pathname]);
  useEffect(() => { api.get('/dashboard/counts').then(setCounts).catch(() => {}); }, []);
  useSocket('counts:update', setCounts);

  // the sidebar and accents follow the department: Ortho sky blue, IVF pink, Paediatrics lilac; other roles keep navy
  const theme = user.dept_code === 'IVF' ? 'theme-ivf rail-tinted' : user.dept_code === 'PAED' ? 'theme-paed rail-tinted' : user.dept_code === 'ORTHO' ? 'theme-ortho rail-tinted'
    : user.dept_code ? `theme-custom rail-tinted ${deptCls(user.dept_code)}` : '';   // departments added later use their own colour
  useEffect(() => { document.body.className = theme; }, [theme]);
  const items = NAV.filter((i) => allowed(i, user)).filter((i, k, arr) => !i.group || (arr[k + 1] && !arr[k + 1].group));

  return (
    <div className={`shell ${open ? 'nav-open' : ''}`}>
      <aside className="rail-nav">
        <div className="brand"><div className="brand-mark"><Cross /></div><div><b>Shivashankara</b><span>Hospital · HMS</span></div></div>
        <nav className="nav" aria-label="Main">
          {items.map((i, k) => i.group
            ? <div key={k} className="nav-group">{i.group}</div>
            : <NavLink key={i.to} to={i.to} end={i.to === '/'}><Icon name={i.icon} />{i.label}
                {i.to === '/worklist' && counts?.pending_investigations > 0 && <span className="badge-n">{counts.pending_investigations}</span>}
                {i.to === '/pharmacy' && counts?.pending_prescriptions > 0 && <span className="badge-n">{counts.pending_prescriptions}</span>}
              </NavLink>)}
          <Link to="/display" {...tvLinkProps}><Icon name="tv" />Waiting-room TV</Link>
        </nav>
        <div className="me">
          <b>{user.full_name}</b>{ROLE_LABEL[user.role]}{user.dept_name ? ` · ${user.dept_name}` : ''}
          <div><button onClick={logout}>Sign out</button></div>
        </div>
      </aside>
      <div className="main">
        <header className="topbar">
          <button className="btn ghost sm menu-btn" onClick={() => setOpen(!open)} aria-label="Menu"><Icon name="menu" /></button>
          <div className="census" aria-live="polite">
            <div className="live">Live</div>
            {counts && <>{[
              ['opd', counts.op_today, 'OPD today'], ['waiting', counts.waiting + counts.revisit, 'waiting'], ['doctor', counts.in_consult, 'with doctor'],
              ['tests', counts.investigations, 'at tests'], ['admitted', counts.ip_current, 'admitted'], ['beds', counts.beds.free, `beds free of ${counts.beds.total}`],
              ['emergency', counts.emergency_today, 'emergency'],
            ].map(([k, n, l]) => { const to = figureLink(k, user.role); return to
              ? <Link key={k} to={to} className="census-link" title={`Open: ${l}`}><b>{n}</b>{l}</Link>
              : <div key={k}><b>{n}</b>{l}</div>; })}
            </>}
          </div>
        </header>
        <main className="page"><Outlet context={{ counts }} /></main>
      </div>
      <AlarmCenter />
      <CallAlarm />
      <DoctorAlerts />
    </div>
  );
}
