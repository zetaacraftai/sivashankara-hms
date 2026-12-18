// ─────────────────────────────────────────────────────────────
//  Website settings. Edit here, then run  python3 build.py  to refresh index.html
//  (or edit the same block near the end of index.html directly).
//  HMS_API_URL: address of the HMS server. Leave '' when the HMS server itself
//  serves this site (http://your-server:4000/site) — booking then works as is.
// ─────────────────────────────────────────────────────────────
window.SSH_CONFIG = {
  HMS_API_URL: '',                       // e.g. 'https://hms.shivashankarahospital.in'
  PATIENT_PORTAL_URL: '/portal',         // e.g. 'https://hms.shivashankarahospital.in/portal'
  PHONE: '+91 00000 00000',              // TODO: front desk number
  EMERGENCY_PHONE: '+91 00000 00000',    // TODO: 24×7 emergency number
  WHATSAPP: '910000000000',              // TODO: WhatsApp number, digits only
  ADDRESS_EN: '[Hospital address, City, PIN]',     // TODO
  ADDRESS_TE: '[ఆసుపత్రి చిరునామా]',                // TODO
  OPD_HOURS_EN: 'OPD: Monday to Saturday, 9 am – 8 pm',   // TODO: confirm timings
  OPD_HOURS_TE: 'ఓపీడీ: సోమవారం నుండి శనివారం, ఉ. 9 – రా. 8', // TODO
  MAP_EMBED_URL: '',                     // optional Google Maps embed URL
  DEFAULT_LANG: 'en',                    // 'en' or 'te'
};
