// Live alarms: plays sound, vibrates, raises a system notification, and offers snooze.
import { useEffect, useRef, useState } from 'react';
import { api } from '../api.js';
import { Icon, useSocket, useToast } from './ui.jsx';

let ctx = null;
const unlock = () => { try { ctx = ctx || new (window.AudioContext || window.webkitAudioContext)(); ctx.resume(); } catch {} };
if (typeof window !== 'undefined') ['pointerdown', 'keydown'].forEach((e) => window.addEventListener(e, unlock, { once: false, passive: true }));

const PATTERNS = {
  chime: [[880, 0, .25], [1175, .22, .35]],
  bell:  [[660, 0, .6], [660, .7, .6]],
  alarm: [[988, 0, .15], [784, .18, .15], [988, .36, .15], [784, .54, .15], [988, .72, .15], [784, .9, .15]],
};
export function playSound(kind = 'chime') {
  if (kind === 'none') return;
  unlock(); if (!ctx) return;
  const t0 = ctx.currentTime + .02;
  for (const [f, at, dur] of PATTERNS[kind] || PATTERNS.chime) {
    const o = ctx.createOscillator(), g = ctx.createGain();
    o.type = kind === 'alarm' ? 'square' : 'sine'; o.frequency.value = f;
    g.gain.setValueAtTime(0, t0 + at); g.gain.linearRampToValueAtTime(kind === 'alarm' ? .12 : .25, t0 + at + .02);
    g.gain.exponentialRampToValueAtTime(.0001, t0 + at + dur);
    o.connect(g).connect(ctx.destination); o.start(t0 + at); o.stop(t0 + at + dur + .05);
  }
}

const SNOOZE = [[15, '15 min'], [30, '30 min'], [60, '1 hour'], [120, '2 hours'], ['tomorrow', 'Tomorrow, same time']];

export default function AlarmCenter() {
  const [list, setList] = useState([]);
  const [custom, setCustom] = useState('');
  const toast = useToast();
  const cur = list[0];
  const loop = useRef();

  useEffect(() => {
    api.get('/reminders/inbox/open').then((rows) => setList(rows.filter((r) => r.status === 'delivered'))).catch(() => {});
    if ('Notification' in window && Notification.permission === 'default') Notification.requestPermission().catch(() => {});
  }, []);

  useSocket('reminder:fire', (d) => {
    setList((x) => (x.some((y) => y.deliveryId === d.deliveryId) ? x : [d, ...x]));
    if (document.hidden && 'Notification' in window && Notification.permission === 'granted')
      new Notification(`⏰ ${d.title}`, { body: d.message || '', tag: `rem-${d.deliveryId}`, requireInteraction: d.priority > 1 });
  });
  useSocket('reminder:closed', (d) => setList((x) => x.filter((y) => y.deliveryId !== d.deliveryId)));

  // Keep ringing until acted on: alarms every 3 s, others every 12 s
  useEffect(() => {
    clearInterval(loop.current);
    if (!cur) return;
    const ring = () => { playSound(cur.sound); if (cur.vibrate && navigator.vibrate) navigator.vibrate([400, 150, 400]); };
    ring();
    loop.current = setInterval(ring, cur.sound === 'alarm' || cur.priority > 1 ? 3000 : 12000);
    return () => clearInterval(loop.current);
  }, [cur?.deliveryId]); // eslint-disable-line

  if (!cur) return null;
  const act = async (path, body, msg) => {
    try { await api.post(`/reminders/deliveries/${cur.deliveryId}/${path}`, body); setList((x) => x.slice(1)); setCustom(''); if (msg) toast(msg); }
    catch (e) { toast(e.message, 'error'); }
  };
  return (
    <div className="alarm" role="alertdialog" aria-labelledby="alarm-t">
      <div className="alarm-card">
        <div className="alarm-top">
          <Icon name="bell" />
          <div><h2 id="alarm-t" style={{ color: '#fff' }}>{cur.title}</h2>
            <span style={{ opacity: .85, fontSize: 14 }}>{new Date(cur.fireAt).toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' })}
              {cur.snoozeCount ? ` · snoozed ${cur.snoozeCount}×` : ''}</span></div>
        </div>
        <div className="alarm-body">
          {cur.message && <p style={{ fontSize: 16 }}>{cur.message}</p>}
          <button className="btn primary lg" onClick={() => act('ack', {}, 'Marked as done')}><Icon name="check" />Done</button>
          <div>
            <div className="small muted" style={{ marginBottom: 6 }}>Remind me again in</div>
            <div className="chip-pick">{SNOOZE.map(([v, l]) => <button key={v} onClick={() => act('snooze', { preset: v }, `Snoozed – ${l}`)}>{l}</button>)}</div>
          </div>
          <div className="row">
            <input type="datetime-local" className="input" value={custom} onChange={(e) => setCustom(e.target.value)} aria-label="Custom snooze time" />
            <button className="btn" disabled={!custom} onClick={() => act('snooze', { until: new Date(custom).toISOString() }, 'Snoozed')}>Snooze</button>
          </div>
          <button className="btn ghost sm" onClick={() => act('dismiss')}>Dismiss without doing</button>
          {list.length > 1 && <p className="small muted">{list.length - 1} more alarm{list.length > 2 ? 's' : ''} waiting</p>}
        </div>
      </div>
    </div>
  );
}
