// WhatsApp Cloud API (Meta). Without WHATSAPP_TOKEN the message is simulated:
// printed to the console and written to notification_log with status='simulated'.
// Each key below must exist as an approved template in Meta Business Manager
// in both 'te' (Telugu) and 'en' — see docs/WHATSAPP_TEMPLATES.md.
import { config, pool } from '../core.js';

const preview = {
  otp:              (p) => `OTP ${p[0]}`,
  token_issued:     (p) => `${p[0]}: token ${p[1]} with ${p[2]}`,
  reports_ready:    (p) => `${p[0]}: reports ready, please return to ${p[1]}`,
  your_turn:        (p) => `${p[0]}: token ${p[1]} — please go to ${p[2]}`,
  appointment:      (p) => `Appointment ${p[0]} on ${p[1]} (${p[2]})`,
  admitted:         (p) => `${p[0]} admitted, bed ${p[1]}`,
  discharged:       (p) => `${p[0]} discharged`,
  bill:             (p) => `Bill ${p[0]}: ₹${p[1]}`,
  reminder:         (p) => `⏰ ${p[0]} — ${p[1] || ''}`,
  follow_up:        (p) => `${p[0]}: next visit booked on ${p[1]} with ${p[2]}`,
  follow_up_reminder: (p) => `${p[0]}: reminder — your visit is tomorrow, ${p[1]}, with ${p[2]}`,
};

export function sendWhatsApp(phone, template, params = [], lang = 'te') {
  // Never block the caller; failures are logged only.
  _send(phone, template, params.map(String), lang).catch(e => console.error('whatsapp', e.message));
}

async function _send(phone, template, params, lang) {
  const to = normalise(phone);
  let status = 'simulated', providerId = null;
  if (config.whatsapp.token && config.whatsapp.phoneId) {
    const res = await fetch(`https://graph.facebook.com/${config.whatsapp.apiVersion}/${config.whatsapp.phoneId}/messages`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${config.whatsapp.token}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        messaging_product: 'whatsapp', to, type: 'template',
        template: {
          name: `ssh_${template}`, language: { code: lang === 'te' ? 'te' : 'en' },
          components: [{ type: 'body', parameters: params.map(t => ({ type: 'text', text: t })) }],
        },
      }),
    });
    const body = await res.json().catch(() => ({}));
    status = res.ok ? 'sent' : 'failed';
    providerId = body?.messages?.[0]?.id || body?.error?.message?.slice(0, 80) || null;
  } else {
    console.log(`[whatsapp:simulated] → ${to} [${template}/${lang}] ${(preview[template] || (() => params.join(' | ')))(params)}`);
  }
  await pool.query('INSERT INTO notification_log(to_phone,template,payload,status,provider_id) VALUES ($1,$2,$3,$4,$5)',
    [to, template, JSON.stringify({ params, lang }), status, providerId]);
}

const normalise = (p) => {
  const d = String(p).replace(/\D/g, '');
  return d.length === 10 ? `91${d}` : d;
};
