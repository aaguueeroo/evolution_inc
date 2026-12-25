// Renders the mockups to PNG: node docs/design/ux/landscape/render.cjs [name …]
// A tiny local server at the repository's root lets the page read the real data and font.
const http = require('http'), fs = require('fs'), path = require('path'), { chromium } = require('playwright');
const root = path.resolve(__dirname, '../../../..');
const S = [667, 375], L = [932, 430];
const shots = [['01-game-667', 'game', S], ['02-game-932', 'gamelarge', L], ['03-game-zoomed-667', 'zoom', S], ['04-region-panel-667', 'region', S], ['05-region-panel-932', 'region', L],
  ['06-genes-667', 'genes', S], ['07-genes-932', 'genesmid', L], ['08-origin-667', 'origin', S], ['09-origin-932', 'origin', L], ['10-placement-932', 'placeempty', L], ['11-placement-selected-667', 'place', S],
  ['12-warning-card-667', 'warning', S], ['13-warning-card-932', 'warning', L], ['14-offer-card-667', 'offer', S], ['15-world-panel-society-667', 'world', S], ['16-world-panel-log-932', 'log', L], ['17-title-667', 'title', S], ['18-title-932', 'title', L],
  ['19-summary-667', 'summary', S], ['20-summary-932', 'summary', L], ['21-pause-667', 'pause', S], ['22-best-eras-667', 'eras', S], ['23-tutorial-667', 'coach', S], ['24-pickup-states', 'pickups', [667, 260]],
  ['25-game-spanish-667', 'game&lang=es', S], ['26-difficulty-667', 'difficulty', S], ['27-event-effects-932', 'events', L], ['28-stage-moment-667', 'moment', S],
  ['29-notebook-achievements-667', 'nbach', S], ['30-notebook-achievements-932', 'nbnot', L], ['31-notebook-achievements-spanish-667', 'nbach&lang=es', S], ['32-notebook-genes-667', 'nbgenes', S], ['33-notebook-genes-mind-667', 'nbmind', S], ['34-notebook-genes-spanish-932', 'nbgenes&lang=es', L],
  ['35-notebook-world-667', 'nbworld', S], ['36-notebook-world-932', 'nbevent', L], ['37-notebook-empty-spanish-667', 'nbempty&lang=es', S], ['38-notebook-recovered-667', 'nbnotice', S], ['39-news-noted-667', 'noted', S],
  ['40-summary-society-667', 'summarysociety', S], ['41-summary-society-spanish-932', 'summarysociety&lang=es', L], ['42-summary-extinct-spanish-667', 'summaryextinct&lang=es', S], ['43-summary-too-short-667', 'summaryshort', S], ['44-title-spanish-667', 'title&lang=es', S],
  ['45-best-eras-spanish-932', 'eras&lang=es', L], ['46-best-eras-empty-spanish-667', 'erasempty&lang=es', S], ['47-achievement-marks-932', 'marks', L], ['48-mark-states-667', 'markstates', [667, 300]],
  ['49-origin-spanish-667', 'origin&lang=es', S], ['50-origin-later-667', 'originlater', S], ['51-placement-spanish-667', 'placeair&lang=es', S], ['52-genes-spanish-667', 'genesmidopen&lang=es', S], ['53-genes-opens-spanish-667', 'genesopens&lang=es', S], ['54-genes-nothing-667', 'genesnone', S], ['55-genes-picks-932', 'genesmidopen', L], ['56-genes-mind-spanish-667', 'genesmind&lang=es', S],
  ['57-genes-large-text-spanish-667', 'genesmidopen&lang=es&t=1.3', S], ['58-genes-mind-large-text-spanish-667', 'genesmind&lang=es&t=1.3', S], ['59-origin-large-text-spanish-667', 'origin&lang=es&t=1.3', S], ['60-placement-large-text-spanish-667', 'placeair&lang=es&t=1.3', S]];
const type = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.ttf': 'font/ttf', '.svg': 'image/svg+xml' };
const srv = http.createServer((q, r) => { const f = path.join(root, decodeURIComponent(q.url.split('?')[0])); if (!f.startsWith(root) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': type[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r); });
srv.listen(0, '127.0.0.1', async () => {
  const b = await chromium.launch(), only = process.argv.slice(2);
  for (const [name, s, [w, h]] of shots) { if (only.length && !only.some((o) => name.includes(o))) continue;
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
    p.on('pageerror', (e) => console.error(name, e.message));
    await p.goto(`http://127.0.0.1:${srv.address().port}/docs/design/ux/landscape/mockups.html?s=${s}&w=${w}&h=${h}`);
    await p.waitForFunction('window.ready', null, { timeout: 8000 }).catch(() => console.error('not ready', name));
    await p.screenshot({ path: path.join(__dirname, name + '.png') }); await p.close(); }
  await b.close(); srv.close();
});
