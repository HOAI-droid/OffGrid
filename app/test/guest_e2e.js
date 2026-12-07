// Browser-Gast von Ende zu Ende (gestartet aus test/share_test.dart):
// Seite vom "Handy" laden, Namen eingeben, verbinden, Nachricht schicken,
// Antwort abwarten, "ich bin in sicherheit" senden.
const { chromium } = require('playwright');
(async () => {
  const url = process.argv[2];
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 390, height: 800 } });
  const errors = [];
  p.on('pageerror', (e) => errors.push(e.message));
  p.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
  // wie im Hotspot: nichts ausser dem Handy erreichbar
  const origin = new URL(url).origin;
  await p.route('**/*', (r) => (r.request().url().startsWith(origin) ? r.continue() : r.abort()));
  const t0 = Date.now();
  await p.goto(url);
  await p.fill('#n0', 'gast');
  await p.click('#n0go');
  await p.waitForSelector('#st.ok', { timeout: 15000 });
  const ready = Date.now() - t0;
  await p.fill('#msg', 'hallo vom browser');
  await p.click('#go');
  await p.waitForSelector('.msg:not(.out):has-text("hallo gast")', { timeout: 15000 });
  await p.waitForSelector('.msg.out:has-text(">>")', { timeout: 15000 }); // gelesen
  await p.screenshot({ path: process.argv[3] + '/guest_chat.png' });
  await p.click('nav button:nth-child(3)');
  await p.click('#safego');
  await p.waitForSelector('text=12', { timeout: 1 }).catch(() => {});
  await p.screenshot({ path: process.argv[3] + '/guest_safe.png' });
  console.log(JSON.stringify({ ok: true, ready, errors, status: await p.textContent('#st') }));
  await b.close();
})().catch((e) => { console.log(JSON.stringify({ ok: false, error: String(e) })); process.exit(1); });
