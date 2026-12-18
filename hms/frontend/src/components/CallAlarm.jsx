// "Call inside" alarm: when a doctor calls a token, the front desk and that department's nurses
// get a ringing card (sound + vibration + system notification) until someone presses "Sent inside".
import { useEffect, useRef, useState } from 'react';
import { api, deptCls } from '../api.js';
import { useAuth } from '../auth.jsx';
import { Icon, useSocket, useToast } from './ui.jsx';
import { playSound } from './AlarmCenter.jsx';

const ROLES = ['receptionist', 'nurse', 'admin'];

export default function CallAlarm() {
  const { user } = useAuth();
  const [calls, setCalls] = useState([]);
  const toast = useToast();
  const loop = useRef();
  const on = ROLES.includes(user?.role);

  useSocket('patient:called', (c) => {
    if (!on) return;
    setCalls((x) => [c, ...x.filter((y) => y.encounterId !== c.encounterId)]);
    if (document.hidden && 'Notification' in window && Notification.permission === 'granted')
      new Notification(`Token ${c.token} — please send in`, { body: `${c.name} to ${c.doctor}`, tag: `call-${c.encounterId}`, requireInteraction: true });
  });
  useSocket('patient:call-closed', (d) => setCalls((x) => x.filter((y) => y.encounterId !== d.encounterId)));

  // ring every 4 s while any call is open
  useEffect(() => {
    clearInterval(loop.current);
    if (!calls.length) return;
    const ring = () => { playSound('alarm'); if (navigator.vibrate) navigator.vibrate([300, 120, 300, 120, 300]); };
    ring();
    loop.current = setInterval(ring, 4000);
    return () => clearInterval(loop.current);
  }, [calls.length, calls[0]?.at]); // eslint-disable-line

  if (!on || !calls.length) return null;
  const sentIn = async (c) => {
    setCalls((x) => x.filter((y) => y.encounterId !== c.encounterId));
    try { await api.post(`/encounters/${c.encounterId}/sent-in`); toast(`Token ${c.token} sent inside`); } catch (e) { toast(e.message, 'error'); }
  };
  return (
    <div className="call-stack" role="alertdialog" aria-live="assertive" aria-label="Doctor is calling a patient">
      {calls.map((c) => (
        <div key={c.encounterId} className={`call-card ${deptCls(c.deptCode)}`}>
          <div className="call-ring"><Icon name="bell" /></div>
          <div className="token big">{c.token}</div>
          <div className="grow">
            <div className="small call-head">{c.recall ? 'Calling again' : 'Calling now'} · {c.doctor}</div>
            <b className="call-name">{c.name}</b>
            <div className="small muted">{c.uhid} · please send the patient inside</div>
          </div>
          <div className="call-actions">
            <button className="btn primary" onClick={() => sentIn(c)}><Icon name="check" />Sent inside</button>
            <button className="btn sm ghost" onClick={() => setCalls((x) => x.filter((y) => y !== c))}>Silence</button>
          </div>
        </div>))}
    </div>
  );
}
