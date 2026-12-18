// Alerts sent to one doctor: reports ready, emergency admissions, patient on the way in, and procedure steps.
// "Pre-op completed" rings for 15 seconds; every alert stays until it is closed or opened.
import { useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../auth.jsx';
import { Icon, useSocket } from './ui.jsx';
import { playSound } from './AlarmCenter.jsx';

let seq = 0;
export default function DoctorAlerts() {
  const { user } = useAuth();
  const nav = useNavigate();
  const [items, setItems] = useState([]);
  const ringing = useRef(null);
  const on = user?.role === 'doctor';
  const add = (a) => {
    const it = { ...a, key: ++seq, until: a.alarm ? Date.now() + a.alarm * 1000 : 0 };
    setItems((x) => [it, ...x].slice(0, 6));
    if ('Notification' in window && Notification.permission === 'granted' && document.hidden)
      new Notification(a.title, { body: a.body, tag: `alert-${it.key}`, requireInteraction: !!a.alarm });
    if (a.alarm) {
      clearInterval(ringing.current);
      const ring = () => { playSound('alarm'); if (navigator.vibrate) navigator.vibrate([400, 150, 400]); };
      ring();
      ringing.current = setInterval(() => (Date.now() < it.until ? ring() : clearInterval(ringing.current)), 2500);
    } else { playSound('chime'); setTimeout(() => setItems((x) => x.filter((y) => y.key !== it.key)), 12000); }   // updates close by themselves
  };
  useSocket('procedure:alert', (a) => on && add(a));
  useSocket('alert', (a) => on && add({ title: a.level === 'high' ? 'Urgent' : 'Update', body: a.text, encounterId: a.encounterId }));
  useEffect(() => () => clearInterval(ringing.current), []);
  if (!on || !items.length) return null;
  const close = (k) => { setItems((x) => x.filter((y) => y.key !== k)); if (items.length <= 1) clearInterval(ringing.current); };
  return (
    <div className="call-stack doc-alerts" role="alert" aria-live="assertive">
      {items.map((a) => (
        <div key={a.key} className={`call-card ${a.alarm ? 'is-alarm' : 'is-info'}`}>
          <div className="call-ring"><Icon name={a.alarm ? 'bell' : 'check'} /></div>
          <div className="grow"><b className="call-name">{a.title}</b><div className="small muted">{a.body}</div></div>
          <div className="call-actions">
            {a.encounterId && a.procedureId && <button className="btn sm primary" onClick={() => { close(a.key); nav(`/ip/${a.encounterId}`); }}>Open</button>}
            <button className="btn sm ghost" onClick={() => close(a.key)}>{a.alarm ? 'Stop' : 'Close'}</button>
          </div>
        </div>))}
    </div>
  );
}
