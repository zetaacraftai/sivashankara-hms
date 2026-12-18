// Website behaviour: language switch, departments & doctors from the HMS, booking, live OPD tokens.
(function () {
  const C = window.SSH_CONFIG, TE = window.SSH_I18N.te;
  const API = (C.HMS_API_URL || '').replace(/\/$/, '');
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const EN = {};                                     // English = the HTML itself
  $$('[data-i18n]').forEach((el) => (EN[el.dataset.i18n] = el.textContent));
  const enMsg = { m_need: 'Please choose a department and enter the name, a 10-digit mobile number and a date.',
    m_ok: 'Request received. We will confirm on WhatsApp. Appointment no.', m_off: 'Online booking is not available right now. Please call',
    m_sending: 'Sending…', now: 'Now', free: 'Free' };
  let lang = C.DEFAULT_LANG || 'en';
  try { lang = localStorage.getItem('ssh_site_lang') || lang; } catch (e) {}
  const t = (k) => (lang === 'te' ? TE[k] : EN[k] || enMsg[k]) || EN[k] || enMsg[k] || k;

  // Fallback data so the site works without the HMS
  let depts = [
    { id: 1, code: 'ORTHO', name: 'Orthopaedics', name_te: 'ఎముకల వైద్యం' },
    { id: 2, code: 'IVF', name: 'IVF & Fertility', name_te: 'ఐవీఎఫ్ & సంతానం' },
    { id: 3, code: 'PAED', name: 'Paediatrics', name_te: 'పిల్లల వైద్యం' }];
  let doctors = [];
  let dept = 'ORTHO';
  const COLORS = { ORTHO: ['var(--sky)', 'var(--sky-deep)', 'var(--sky-tint)'], IVF: ['var(--blush)', 'var(--blush-deep)', 'var(--blush-tint)'], PAED: ['var(--lilac)', 'var(--lilac-deep)', 'var(--lilac-tint)'] };
  const paint = (el, code) => { const c = COLORS[code] || COLORS.ORTHO; el.style.setProperty('--c', c[0]); el.style.setProperty('--cd', c[1]); el.style.setProperty('--ct', c[2]); };

  function applyLang() {
    document.documentElement.lang = lang;
    $$('[data-i18n]').forEach((el) => { const v = lang === 'te' ? TE[el.dataset.i18n] : EN[el.dataset.i18n]; if (v) el.textContent = v; });
    $$('.lang button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.lang === lang)));
    $('[data-addr]').textContent = lang === 'te' ? C.ADDRESS_TE : C.ADDRESS_EN;
    $('[data-hours]').textContent = lang === 'te' ? C.OPD_HOURS_TE : C.OPD_HOURS_EN;
    renderDepts(); renderDoctors();
  }
  $$('.lang button').forEach((b) => b.addEventListener('click', () => { lang = b.dataset.lang; try { localStorage.setItem('ssh_site_lang', lang); } catch (e) {} applyLang(); }));

  // Static contact bits
  $$('[data-portal]').forEach((a) => (a.href = C.PATIENT_PORTAL_URL));
  const tel = (p) => 'tel:' + p.replace(/[^\d+]/g, '');
  $('[data-er-phone]').href = tel(C.EMERGENCY_PHONE); $('[data-er-number]').textContent = C.EMERGENCY_PHONE;
  const ph = $('[data-phone]'); ph.href = tel(C.PHONE); ph.textContent = C.PHONE;
  $('[data-wa]').href = 'https://wa.me/' + C.WHATSAPP;
  if (C.MAP_EMBED_URL) $('#map').innerHTML = `<iframe src="${C.MAP_EMBED_URL}" loading="lazy" title="Map"></iframe>`;
  $('#yr').textContent = new Date().getFullYear();
  const dateIn = $('[name=date]'); const today = new Date(Date.now() + 330 * 60000).toISOString().slice(0, 10);
  dateIn.min = today; dateIn.value = today;

  function renderDepts() {
    const box = $('#dept-pick');
    box.innerHTML = '';
    depts.forEach((d) => {
      const b = document.createElement('button');
      b.type = 'button'; b.setAttribute('role', 'radio'); b.setAttribute('aria-checked', String(d.code === dept));
      b.textContent = lang === 'te' && d.name_te ? d.name_te : d.name; paint(b, d.code);
      b.addEventListener('click', () => { dept = d.code; renderDepts(); fillDoctorSelect(); });
      box.appendChild(b);
    });
    fillDoctorSelect();
  }
  function fillDoctorSelect() {
    const sel = $('#doc-select'); const keep = sel.value;
    sel.innerHTML = `<option value="">${t('any_doc')}</option>` + doctors.filter((d) => d.dept_code === dept).map((d) => `<option value="${d.id}">${d.full_name}</option>`).join('');
    sel.value = [...sel.options].some((o) => o.value === keep) ? keep : '';
  }
  function renderDoctors() {
    const g = $('#doc-grid');
    if (!doctors.length) { $('#doctors').hidden = true; return; }
    $('#doctors').hidden = false;
    g.innerHTML = '';
    doctors.forEach((d) => {
      const el = document.createElement('article'); el.className = 'doc'; paint(el, d.dept_code);
      const initials = d.full_name.replace(/^Dr\.?\s*/, '').split(' ').map((w) => w[0]).slice(0, 2).join('');
      const dn = depts.find((x) => x.code === d.dept_code);
      el.innerHTML = `<div class="av">${initials}</div><h3></h3><small></small><p></p>`;
      el.querySelector('h3').textContent = d.full_name;
      el.querySelector('small').textContent = lang === 'te' && dn?.name_te ? dn.name_te : d.dept_name;
      el.querySelector('p').textContent = [d.qualification, d.designation].filter(Boolean).join(' · ');
      g.appendChild(el);
    });
  }
  $$('[data-book]').forEach((a) => a.addEventListener('click', () => { dept = a.dataset.book; renderDepts(); }));

  // Booking
  $('#book-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const f = new FormData(e.target), msg = $('#form-msg');
    const body = { name: f.get('name').trim(), phone: f.get('phone').replace(/\D/g, ''), dept_code: dept, doctor_id: f.get('doctor_id') || undefined,
      date: f.get('date'), slot: f.get('slot'), reason: f.get('reason'), lang };
    msg.className = 'form-msg';
    if (!body.name || body.phone.length !== 10 || !body.date) { msg.className = 'form-msg err'; msg.textContent = t('m_need'); return; }
    if (OFFLINE) { msg.className = 'form-msg err'; msg.textContent = `${t('m_off')} ${C.PHONE}`; return; }
    msg.textContent = t('m_sending');
    try {
      const r = await fetch(`${API}/api/public/appointments`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
      const d = await r.json().catch(() => ({}));
      if (!r.ok) throw new Error(d.error || 'offline');
      msg.className = 'form-msg ok'; msg.textContent = `${t('m_ok')} ${d.appointment.id}.`; e.target.reset(); dateIn.value = today;
    } catch (err) {
      msg.className = 'form-msg err';
      msg.textContent = err.message && err.message !== 'offline' && !/fetch/i.test(err.message) ? err.message : `${t('m_off')} ${C.PHONE}`;
    }
  });

  // Live OPD tokens (only if the HMS answers)
  async function live() {
    try {
      const r = await fetch(`${API}/api/public/display`); if (!r.ok) return;
      const rows = await r.json(); const byDoc = {};
      rows.forEach((x) => (byDoc[x.doctor] ||= []).push(x));
      const box = $('#live-list'); box.innerHTML = '';
      Object.entries(byDoc).forEach(([doc, list]) => {
        const cur = list.find((x) => x.stage === 'in_consult' || x.stage === 'in_revisit');
        const s = document.createElement('span'); s.textContent = `${doc} · ${cur ? t('now') : t('free')}`;
        if (cur) { const b = document.createElement('b'); b.textContent = cur.token_no; s.appendChild(b); }
        box.appendChild(s);
      });
      $('#live').hidden = !Object.keys(byDoc).length;
    } catch (e) { /* HMS not connected — strip stays hidden */ }
  }

  // No HMS reachable (opened from disk, a preview, or a host without the backend): show static content
  let OFFLINE = !API && location.protocol === 'file:';
  async function boot() {
    if (OFFLINE) { applyLang(); return; }
    try {
      const [d, docs] = await Promise.all([fetch(`${API}/api/public/departments`), fetch(`${API}/api/public/doctors`)]);
      const ct = d.headers.get('content-type') || '';
      if (d.ok && docs.ok && ct.includes('json')) { depts = await d.json(); doctors = await docs.json(); }
      else OFFLINE = true;
    } catch (e) { OFFLINE = true; /* standalone mode */ }
    applyLang(); live(); setInterval(live, 30000);
  }
  boot();
})();
