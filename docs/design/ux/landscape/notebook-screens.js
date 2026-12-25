// The notebook, the finished summary, the Title and Best eras (08 §6.1, §6.10, §6.11, §6.15).
// Loaded by mockups.html, which gives it W, H, big, I, B, M, ES, abs(), dm(), hud(), header(), hw().
// Data is the real content; marks are the SVG masters in ../notebook/icons. Interface texts that
// aren't in the ARB files yet are placeholders for the writer (08 §10).
let ACH, GENES, EVENTS, ORIGINS, RIVALS, TRAITS, BOX;
const ICONS = '../notebook/icons/';
const inner = (t) => t.replace(/^[^>]*>/, '').replace(/<\/svg>\s*$/, '');
async function loadNotebook() {
  const j = (n) => fetch(`/assets/data/${n}.json`).then((r) => r.json());
  [ACH, GENES, EVENTS, ORIGINS, RIVALS, TRAITS] = await Promise.all(['achievements', 'genes', 'events', 'origins', 'rivals', 'traits'].map((n) => j(n).then((d) => d[n])));
  await Promise.all([...ACH.map((a) => a.id), 'ui-notebook', 'frame-earned'].map(async (n) => {
    const t = await fetch(ICONS + n + '.svg').then((r) => r.text());
    if (n === 'frame-earned') BOX = t.match(/ d="([^"]+)/)[1]; else ICON[n === 'ui-notebook' ? 'notebook' : n] = inner(t);
  }));
}
const T2 = (en, es) => (ES ? es : en), tr = (o) => (ES ? o.es : o.en), by = (l, id) => l.find((x) => x.id === id);

// The mark in its frame: earned = filled, not earned = hollow, hidden = dashed with «?», hard = six rays.
function mark(id, state, size = 44) {
  const a = by(ACH, id), on = state === 'earned', s = on ? C.accent : C.outline;
  const rays = a?.tier === 'hard' && state !== 'hidden' ? [0, 1, 2, 3, 4, 5].map((k) => { const t = (k * 60 - 90) * Math.PI / 180, c = Math.cos(t), n = Math.sin(t); return `M${24 + 21.6 * c},${24 + 21.6 * n}L${24 + 23 * c},${24 + 23 * n}`; }).join('') : '';
  return `<svg width="${size}" height="${size}" viewBox="0 0 48 48" fill="none" stroke="${s}" stroke-linejoin="round" stroke-linecap="round" style="flex:none;overflow:visible"><path d="${BOX}" stroke-width="${on ? 2 : 1.5}" fill="${on ? C.accent : C.canvas}" ${state === 'hidden' ? 'stroke-dasharray="4 4"' : ''}/><path d="${rays}" stroke-width="2"/>${state === 'hidden' ? `<text x="24" y="30.5" text-anchor="middle" font-size="19" font-weight="600" font-family="Space Grotesk" fill="${C.text2}" stroke="none">?</text>` : icon(id, 24, on ? C.onAccent : C.text2, [12, 12])}</svg>`;
}
// World entries: a circle for an origin, a triangle for a rival, a disc for an event.
function specimen(kind, id, on, size = 44) {
  const fill = on ? C.raised : 'none', dash = on ? '' : 'stroke-dasharray="4 4"', q = `<text x="24" y="${kind === 'rival' ? 33 : 30.5}" text-anchor="middle" font-size="19" font-weight="600" font-family="Space Grotesk" fill="${C.text2}" stroke="none">?</text>`;
  let b;
  if (kind === 'origin') b = `<circle cx="24" cy="24" r="19" fill="${on ? C.accent : 'none'}" stroke="${on ? C.accent : C.outline}" stroke-width="1.5"/>` + icon(id, 24, on ? C.onAccent : C.text2, [12, 12]);
  if (kind === 'rival') { const down = id === 'cinder_stalkers', col = down ? C.stalkers : C.drifters; b = `<path d="${down && on ? 'M24,43L4,9H44Z' : 'M24,5L44,39H4Z'}" fill="${on ? col : 'none'}" stroke="${on ? col : C.outline}" stroke-width="1.5" ${dash}/>` + (on ? '' : q); }
  if (kind === 'event') b = `<circle cx="24" cy="24" r="19" fill="${fill}" stroke="${on ? C.text2 : C.outline}" stroke-width="1.5" ${dash}/>` + (on ? icon(id, 24, C.text, [12, 12]) : q);
  return `<svg width="${size}" height="${size}" viewBox="0 0 48 48" fill="none" stroke-linejoin="round" stroke-linecap="round" style="flex:none">${b}</svg>`;
}
const newDot = (st = 'top:-1px;right:-1px') => `<span class="abs" style="${st};width:10px;height:10px;border-radius:5px;background:${C.accent};box-shadow:0 0 0 2.5px ${C.canvas}"></span>`;

// ── The notebook ────────────────────────────────────────────────────────────
const EARNED = ['complex_life', 'after_the_winter', 'grown_together', 'first_society', 'whole_era', 'carried_by_wind', 'every_region', 'still_here', 'stubborn_life'], NEW = ['every_region', 'still_here'];
const DEV = ['ember_skin', 'heat_vents', 'frost_lattice', 'slow_burn', 'thrift_cells', 'tempered_hide', 'rowing_cilia', 'stone_sinew', 'spark_nodes', 'kin_bonds', 'signal_glow'];
const par = (g) => g.requires ?? g.parents ?? [];
const paneW = () => (big ? 300 : 264), pageL = () => (big ? I : 4), pageW = () => W - paneW() - (big ? I : 0) - pageL() - (big ? 8 : 4);
const nbTab = (name, a, b, on, dot) => `<div class="${on ? 'on' : ''}" style="flex:none;position:relative;white-space:nowrap">${name}<span class="nums" style="font-size:13px;color:${on ? C.text2 : 'inherit'};font-weight:500">${a}/${b}</span>${dot ? `<span style="width:8px;height:8px;border-radius:4px;background:${C.accent};padding:0;flex:none"></span>` : ''}</div>`;
function nbFrame(tab, page, pane, o = {}) {
  const n = o.empty ? [0, 0, 0] : [EARNED.length, DEV.length, 10];
  // The page: the chart grid of the map's sea, one square per column.
  const cw = pageW() / 6, g = []; for (let i = 0; i <= (o.lines ? 6 : 40); i++) g.push(o.lines ? `M${pageL() + i * cw},51V${H}` : `M${i * 44},51V${H}M0,${51 + i * 44}H${W - paneW() - (big ? I : 0)}`);
  for (const y of o.lines ?? []) g.push(`M0,${y}H${W - paneW() - (big ? I : 0)}`);
  return abs('inset:0', `<svg width="${W}" height="${H}"><path d="${g.join('')}" stroke="${C.outline}" stroke-opacity=".13"/></svg>`) +
    header(T2('Notebook', 'Cuaderno'), `<div class="tabs row">${nbTab(T2('Achievements', 'Logros'), n[0], 24, tab === 0, !o.empty && tab !== 0)}${nbTab('Genes', n[1], 26, tab === 1, !o.empty && tab !== 1)}${nbTab(T2('World', 'Mundo'), n[2], 16, tab === 2)}</div>`) + page +
    abs(`right:0;top:51px;bottom:0;width:${paneW() + (big ? I : 0)}px;padding:${big ? 18 : 14}px ${big ? I : 14}px ${B}px ${big ? 18 : 14}px;overflow:hidden`, pane, 'panel') + hw();
}
// A name over ten letters breaks into its two most even lines, so neighbors never touch.
const twoLines = (n) => { const w = n.split(' '); if (n.length <= 10 || w.length < 2) return n; const cut = w.map((_, i) => i).slice(1).sort((a, b) => Math.max(w.slice(0, a).join(' ').length, w.slice(a).join(' ').length) - Math.max(w.slice(0, b).join(' ').length, w.slice(b).join(' ').length))[0]; return w.slice(0, cut).join(' ') + '<br>' + w.slice(cut).join(' '); };
const cell = (x, y, w, h, body, name, o = {}) => abs(`left:${x}px;top:${y}px;width:${w}px;height:${h}px;border-radius:12px;padding-top:${o.pt ?? 4}px;align-items:center;${o.sel ? `background:${C.raised};box-shadow:0 0 0 2px ${C.accent};` : ''}`, `<div style="position:relative;height:${o.m ?? 44}px">${body}${o.new ? newDot() : ''}</div><div style="font:${o.on ? 600 : 500} ${big ? '12px/14px' : '11px/13px'} Inter;color:${o.on ? C.text : C.text2};text-align:center;margin:3px -3px 0;white-space:nowrap;align-self:stretch">${twoLines(name)}</div>`, 'col');
const label = (rows) => `<div style="margin-top:14px;border-top:1px solid #3a3f63;padding-top:8px">${rows.map(([a, b]) => `<div class="row" style="min-height:22px;gap:8px"><span class="cap" style="width:${ES ? 74 : 66}px;flex:none">${a}</span><span class="label row" style="gap:6px">${b}</span></div>`).join('')}</div>`;
const paneHead = (m, name, sub, on) => `<div class="row" style="gap:12px">${m}<div><div class="head" style="line-height:22px">${name}</div><div class="label ${on ? 'acc' : 't2'} strong row" style="gap:4px;margin-top:2px">${sub}</div></div></div>`;
const tick = (on) => (on ? icon('check', 14, C.accent) : `<svg width="12" height="12"><circle cx="6" cy="6" r="4.5" fill="none" stroke="${C.text2}" stroke-width="1.5"/></svg>`);
const orow = (o) => `${icon(o, 16)}${tr(by(ORIGINS, o).name)}`;
function achPane(id, st) {
  const a = by(ACH, id), when = { every_region: ['23 Dec 2026', 'air', T2('Normal', 'Normal'), 17] }[id] ?? ['20 Dec 2026', 'water', 'Normal', 5];
  if (st === 'hidden') return paneHead(mark(id, 'hidden', 56), T2('Hidden', 'Oculto'), '', 0) + `<div style="margin-top:12px">${T2('Hidden until it happens.', 'Oculto hasta que ocurra.')}</div>`;
  let h = paneHead(mark(id, st, 56), tr(a.name), tick(st === 'earned') + (st === 'earned' ? T2('Noted', 'Anotado') + (NEW.includes(id) ? ` · ${T2('new', 'nuevo')}` : '') : T2('Not yet', 'Todavía no')) + (a.tier === 'hard' ? ` · ${T2('hard', 'difícil')}` : ''), st === 'earned') + `<div style="margin-top:12px">${tr(a.description)}</div>`;
  if (st === 'earned') h += label([[T2('Date', 'Fecha'), ES ? when[0].replace('Dec', 'dic') : when[0]], [T2('Origin', 'Origen'), orow(when[1])], [T2('Difficulty', 'Dificultad'), when[2]], [T2('Epoch', 'Época'), `<span class="nums">${when[3]}</span>`]]);
  if (id === 'four_beginnings') h += `<div class="row sp label" style="margin-top:14px"><span class="t2">${T2('3 of 4 origins', '3 de 4 orígenes')}</span></div><div class="row" style="gap:8px;margin-top:8px">${['air', 'fire', 'earth', 'water'].map((o, i) => `<div style="position:relative">${specimen('origin', o, i !== 2, 36)}</div>`).join('')}</div>`;
  if (id === 'full_notebook') h += `<div class="label t2" style="margin:14px 0 6px">${T2('11 of 26 genes', '11 de 26 genes')}</div><div class="bar"><i style="width:42%"></i></div>`;
  return h;
}
const achRows = (top) => (big ? [88, top + 4] : [80, top + 3]), lines = (y, h, n) => Array.from({ length: n + 1 }, (_, i) => y + i * h);
const achLines = (top = 51) => { const [h, y] = achRows(top); return lines(y, h, 4); };
function achPage(sel, o = {}) {
  const top = 51 + (o.notice ? 54 : 0), n = 6, cw = pageW() / n, [rh, y0] = achRows(top), ms = big ? 46 : 42;
  return ACH.map((a, i) => { const st = o.empty ? (a.hidden ? 'hidden' : 'not') : EARNED.includes(a.id) ? 'earned' : a.hidden ? 'hidden' : 'not';
    return cell(pageL() + (i % n) * cw + 2, y0 + Math.floor(i / n) * rh + 1, cw - 4, rh - 2, mark(a.id, st, ms), st === 'hidden' ? '' : tr(a.name), { sel: a.id === sel, on: st === 'earned', new: !o.empty && NEW.includes(a.id), m: ms }); }).join('');
}
function geneState(g) {
  const seen = (id) => DEV.includes(id) || !par(by(GENES, id)).length || par(by(GENES, id)).every((p) => DEV.includes(p));
  return DEV.includes(g.id) ? 'own' : seen(g.id) ? 'seen' : par(g).some(seen) ? 'unk' : 'hidden';
}
const ROWS = {
  survival: { ember_skin: [0, 0], heat_vents: [1, 0], furnace_core: [2, 0], tempered_hide: [1, 1], frost_lattice: [0, 2], ice_mantle: [1, 2], glacier_core: [2, 2], slow_burn: [0, 3], thrift_cells: [1, 3], quiet_metabolism: [2, 3] },
  body: { rowing_cilia: [0, 0], stride_frame: [1, 0], cliff_grip: [2, 0], trail_song: [2, 1], stone_sinew: [0, 2], basalt_bulk: [1, 2], crag_plates: [2, 2] },
  mind: { spark_nodes: [0, 1.5], echo_loops: [1, 0], thought_web: [2, 0], far_mind: [3, 0], kin_bonds: [1, 1], rooted_kin: [2, 1], common_larder: [2, 2], signal_glow: [1, 3], chorus: [3, 3] },
};
function genesPage(tree, sel, o = {}) {
  const pos = ROWS[tree], cols = tree === 'mind' ? 4 : 3, gx = tree === 'mind' && !big ? 12 : 18, pw = pageW() - (big ? 8 : 12), nw = Math.min(144, (pw - (cols - 1) * gx) / cols), nh = big ? 68 : 59, gy = big ? 10 : 8, y0 = 51 + 8 + 40 + (big ? 12 : 9), L0 = pageL() + (big ? 4 : 8);
  const X = (c) => L0 + c * (nw + gx), Y = (r) => y0 + r * (nh + gy), names = { survival: T2('Survival', 'Supervivencia'), body: T2('Body', 'Cuerpo'), mind: T2('Mind', 'Mente') };
  const tabs = abs(`left:${L0}px;width:${big ? pw : pw}px;top:59px`, ['survival', 'body', 'mind'].map((t) => { const l = GENES.filter((g) => g.tree === t); return `<div class="${t === tree ? 'on' : ''}" style="flex:1 1 auto">${names[t]}<span class="nums" style="font-size:13px;color:${C.text2}">${l.filter((g) => DEV.includes(g.id)).length}/${l.length}</span></div>`; }).join(''), 'tabs row');
  const G = Object.keys(pos).map((id) => by(GENES, id)), vis = G.filter((g) => geneState(g) !== 'hidden');
  let ln = ''; for (const g of vis) for (const p of par(g)) { if (!pos[p] || geneState(by(GENES, p)) === 'hidden') continue; const a = pos[p], b = pos[g.id], on = DEV.includes(p) && DEV.includes(g.id), x1 = X(a[0]) + nw, x2 = X(b[0]), y1 = Y(a[1]) + nh / 2, y2 = Y(b[1]) + nh / 2, xm = x1 + gx / 2;
    ln += `<path d="M${x1},${y1}H${xm}V${y2}H${x2}" stroke="${on ? C.accent : C.outline}" stroke-width="2" fill="none" stroke-linejoin="round"/>`; }
  return tabs + `<svg class="abs" style="inset:0" width="${W}" height="${H}">${ln}</svg>` + vis.map((g) => { const st = geneState(g), p = pos[g.id], combo = par(g).length > 1;
    const s = `left:${X(p[0])}px;top:${Y(p[1])}px;width:${nw}px;height:${nh}px;${big ? '' : 'font-size:12px;line-height:14px;padding:6px 7px;'}${g.id === sel ? `box-shadow:0 0 0 ${combo ? 4.5 : 2}px ${C.canvas},0 0 0 ${combo ? 6.5 : 4}px ${C.accent};` : ''}${combo ? `outline:1.5px solid ${st === 'own' ? C.accent : C.outline};outline-offset:2px;` : ''}`;
    if (st === 'unk') return abs(s + `background:${C.canvas};font-size:20px`, '?', 'node unk');
    return abs(s + (st === 'own' ? 'background:#17383E' : `background:${C.canvas};color:${C.text2}`), `<span>${tr(g.name)}</span><div class="row sp">${st === 'own' ? icon('check', 14, C.accent) : tick(0)}${icon(TICON[g.levels?.[0]?.trait ?? g.trait ?? g.effects?.[0]?.trait] ?? 'genes', 15, st === 'own' ? C.text : C.text2)}</div>${g.id === 'thrift_cells' && !o.empty ? newDot('top:-4px;right:-4px') : ''}`, 'node ' + (st === 'own' ? 'own' : '')); }).join('');
}
const TICON = { heat_resistance: 'heat', cold_resistance: 'cold', mobility: 'mobility', efficiency: 'efficiency', strength: 'strength', intelligence: 'intelligence', cooperation: 'cooperation', communication: 'communication' };
function genePane(id) {
  const g = by(GENES, id), st = geneState(g), over = (t) => `<div class="over" style="margin-top:12px">${t}</div>`;
  if (st === 'unk') { const s = par(g).filter((p) => geneState(by(GENES, p)) !== 'unk' && geneState(by(GENES, p)) !== 'hidden').map((p) => tr(by(GENES, p).name)), more = par(g).length > s.length;
    return `<div class="head">${T2('Not found yet', 'Aún sin descubrir')}</div><div style="margin-top:8px">${T2('Grows from', 'Nace de')} <b>${s.join(T2(' and ', ' y '))}</b>${more ? T2(' and another gene', ' y de otro gen') : ''}.</div>`; }
  const t = g.levels?.[0]?.trait ?? g.trait ?? g.effects?.[0]?.trait, tn = by(TRAITS, t);
  return `<div class="head">${tr(g.name)}</div><div class="label row t2" style="gap:6px;margin-top:4px">${icon(TICON[t] ?? 'genes', 16)}${tn ? tr(tn.name) : T2('Combination gene', 'Gen combinado')}</div>` + (st === 'seen' ? `<div class="label strong t2 row" style="gap:5px;margin-top:12px">${tick(0)}${T2('Not developed yet', 'Aún sin desarrollar')}</div>` :
    `<div class="t2" style="font:italic 400 13px/18px Inter,system-ui;margin-top:10px">${tr(g.flavor)}</div>${over(T2('Good when', 'Bueno cuando'))}<div class="label">${tr(g.goodWhen)}</div>${over(T2('Bad when', 'Malo cuando'))}<div class="label">${tr(g.badWhen)}</div>` + label([[T2('First', 'Primera vez'), T2('20 Dec 2026', '20 dic 2026')], [T2('Origin', 'Origen'), orow('water')]]));
}
const CAT = { climate: ['Climate', 'Clima'], food: ['Food', 'Alimento'], disaster: ['Disaster', 'Desastre'], route: ['Route', 'Ruta'], disease: ['Disease', 'Enfermedad'], cosmic: ['Cosmic', 'Cósmico'] };
function worldPage(sel, o = {}) {
  const cw = pageW() / 6, x = (i) => pageL() + i * cw + 2, seenE = o.empty ? [] : ['long_winter', 'land_bridge', 'drought', 'mineral_bloom', 'eruption', 'uplift'], ms = big ? 46 : 42, rh = big ? 84 : 74;
  const y1 = 51 + (big ? 34 : 28), y2 = y1 + rh + (big ? 34 : 28), gap = big ? 6 : 4, hd = (l, y, t, a, b) => abs(`left:${l + 4}px;top:${y - (big ? 24 : 21)}px`, `${t} <span class="nums" style="font-size:12px">${a}/${b}</span>`, 'over');
  return hd(x(0), y1, T2('Origins', 'Orígenes'), o.empty ? 0 : 3, 4) + hd(x(4), y1, T2('Rivals', 'Rivales'), o.empty ? 0 : 1, 2) + hd(x(0), y2, T2('Events', 'Eventos'), seenE.length, 10) +
    ORIGINS.map((e, i) => cell(x(i), y1, cw - 4, rh, specimen('origin', e.id, !o.empty && e.id !== 'earth', ms), tr(e.name), { on: !o.empty && e.id !== 'earth', sel: e.id === sel, m: ms })).join('') +
    RIVALS.map((e, i) => { const on = !o.empty && i === 0; return cell(x(4 + i), y1, cw - 4, rh, specimen('rival', e.id, on, ms), on ? tr(e.name) : T2('Rival', 'Rival'), { on, sel: e.id === sel, m: ms }); }).join('') +
    EVENTS.map((e, i) => { const on = seenE.includes(e.id), ew = pageW() / 5; return cell(pageL() + (i % 5) * ew + 2, y2 + Math.floor(i / 5) * (rh + gap), ew - 4, rh, specimen('event', e.id, on, ms), on ? tr(e.name) : T2(...CAT[e.category]), { on, sel: e.id === sel, m: ms }); }).join('');
}
function worldPane(id) {
  const o = by(ORIGINS, id), r = by(RIVALS, id), e = by(EVENTS, id);
  if (o) return paneHead(specimen('origin', id, 1, 56), tr(o.name), T2('Origin', 'Origen'), 0) + `<div class="t2" style="font:italic 400 13px/18px Inter,system-ui;margin-top:10px">${tr(o.flavor)}</div><div class="over" style="margin-top:12px">${T2('Farthest stage', 'Etapa más lejana')}</div>` +
    [[T2('Gentle', 'Apacible'), T2('Civilization', 'Civilización'), 1], ['Normal', T2('Society', 'Sociedad'), 1], [T2('Harsh', 'Hostil'), T2('Not yet', 'Todavía no'), 0]].map((x) => `<div class="row sp label" style="height:28px;border-bottom:1px solid #2c3152"><span class="t2">${x[0]}</span><span class="row" style="gap:6px;${x[2] ? '' : `color:${C.text2}`}">${x[1]}${tick(x[2])}</span></div>`).join('');
  if (r) return paneHead(specimen('rival', id, 1, 56), tr(r.name), T2('Rival', 'Rival'), 0) + `<div style="margin-top:12px">${tr(r.description)}</div>` + label([[T2('First', 'Primera vez'), T2('20 Dec 2026', '20 dic 2026')], [T2('Origin', 'Origen'), orow('water')]]);
  return paneHead(specimen('event', id, 1, 56), tr(e.name), T2(...CAT[e.category]), 0) + `<div style="margin-top:12px">${tr(e.description)}</div>` + label([[T2('First', 'Primera vez'), T2('20 Dec 2026', '20 dic 2026')], [T2('Origin', 'Origen'), orow('water')]]);
}
const introPane = () => `<div class="col" style="height:100%;justify-content:center">${icon('notebook', 32, C.accent)}<div class="head" style="margin-top:12px">${T2('Nothing noted yet', 'Aún no hay nada anotado')}</div><div class="t2" style="margin-top:6px">${T2('What your species meets and does is kept here, era after era. Tap a mark to see what it asks for.', 'Aquí queda lo que tu especie encuentra y consigue, era tras era. Toca una marca para ver qué pide.')}</div></div>`;
const notice = () => abs(`left:${pageL()}px;width:${pageW()}px;top:58px;height:48px;border-left:4px solid ${C.warning}`, `${icon('warning', 20, C.warning)}<span class="grow">${T2("Your notebook couldn't be read. This is what we could recover.", 'No se pudo leer tu cuaderno. Esto es lo que se ha recuperado.')}</span>${icon('close', 20)}`, 'news row');

// ── Summary ─────────────────────────────────────────────────────────────────
function eraRecord(e) { // the era line, grown into the record of the era
  const m = big ? I : 16, w = W - 2 * m, c = w / 24, y = big ? 14 : 8, TC = { cold: '#5EA6F0', hot: '#F2B24C' };
  return abs(`left:${m}px;top:${y}px;width:${w}px;height:32px`, `<svg width="${w}" height="32">${Array.from({ length: 24 }, (_, i) => { const t = e.climate?.[i + 1], lived = i < e.end; return `<rect x="${i * c + 1}" y="20" width="${c - 2}" height="8" rx="2.5" fill="${!lived ? C.raised : e.dead && i === e.end - 1 ? C.danger : t ? TC[t] : C.accent}" ${lived && !t && !(e.dead && i === e.end - 1) ? 'fill-opacity=".75"' : ''}/>`; }).join('')}${e.marks.map(([ep, ic, col]) => ic === 'rivalUp' ? `<path d="M${(ep - .5) * c},3l6,11h-12z" fill="${C.drifters}"/>` : ic === 'rivalDown' ? `<path d="M${(ep - .5) * c},14l6,-11h-12z" fill="${C.stalkers}"/>` : icon(ic, 16, col ?? C.text, [(ep - .5) * c - 8, 1])).join('')}</svg>`);
}
function summaryScreen(e) {
  const news0 = !(e.fresh?.length || e.entries), m = big ? I : 16, top = big ? 58 : 46, rw = big ? 420 : 318, act = (t, w, c, ic) => `<div class="btn ${c}" style="flex:none;${w ? `width:${w}px;padding:0 10px` : 'padding:0'}">${ic ?? ''}${t}</div>`;
  const row = (a) => `<div class="row" style="gap:12px;align-items:flex-start;margin-top:${big ? 12 : 9}px">${mark(a, 'earned', 40)}<div class="grow"><div class="strong" style="line-height:19px">${tr(by(ACH, a).name)}</div><div class="cap">${tr(by(ACH, a).description)}</div></div></div>`;
  const pt = (a, b, c) => `<div class="row sp" style="height:${news0 ? (big ? 40 : 38) : big ? 32 : 30}px;border-bottom:1px solid #2c3152"><span class="label">${a} <span class="t2">· ${b}</span></span><span class="nums strong">${c}</span></div>`;
  const news = e.fresh?.length || e.entries ? `<div class="over">${T2('New in this era', 'Nuevo en esta era')}</div>${(e.fresh ?? []).map(row).join('')}${e.entries ? `<div class="row sp label" style="height:44px;gap:8px"><span class="row strong" style="gap:10px">${icon('notebook', 20, C.accent)}${e.entries}</span>${icon('chevron', 16, C.text2)}</div>` : ''}` : '';
  const score = `<div class="over" style="${news ? `margin-top:${big ? 6 : 6}px` : ''}">${T2('How the score adds up', 'De dónde sale la puntuación')}</div>${e.parts.map((x) => pt(...x)).join('')}<div class="cap" style="margin-top:8px">${e.facts}</div>`;
  const n = e.nudge && by(ACH, e.nudge);
  const nudgeH = n ? 56 : 0, over = e.scroll?.[big ? 1 : 0];
  return `<div class="abs" style="inset:0;opacity:.16">${dm({ bare: 1, regions: {} })}</div>` + abs('inset:0;background:linear-gradient(90deg,rgba(14,16,32,.7) 45%,rgba(14,16,32,0) 60%)', '') + abs(`left:0;right:0;bottom:0;height:150px;background:linear-gradient(rgba(14,16,32,0),rgba(14,16,32,.92) 45%)`, '') + eraRecord(e) +
    abs(`left:${m}px;width:${W - 2 * m - rw - (big ? 40 : 20)}px;top:${top}px;bottom:${64 + B}px;justify-content:center`, `<div class="row" style="gap:10px">${icon(e.icon, 30, e.dead ? C.danger : C.accent)}<span style="font:600 ${big ? '32px/40px' : '28px/36px'} 'Space Grotesk';color:${e.dead ? C.danger : C.accent}">${e.tier}</span></div><div style="margin-top:4px">${e.story}</div>${e.missing ? `<div class="label t2" style="margin-top:6px">${e.missing}</div>` : ''}<div class="row" style="gap:14px;margin-top:${big ? 18 : 10}px"><div style="font:600 48px/54px 'Space Grotesk';font-variant-numeric:tabular-nums">${e.score}</div><div class="grow"><div class="cap">${T2('Score', 'Puntuación')}</div><div class="label ${e.short ? 't2' : 'acc strong'}">${e.rank}</div></div></div>`, 'col') +
    abs(`right:${m}px;width:${rw}px;top:${top + 4}px;bottom:${64 + B + nudgeH + (n ? 0 : 4)}px;background:${C.surface};border-radius:14px;padding:${big ? 14 : 10}px 14px;overflow:hidden`, news + score + (over ? `<div class="abs" style="left:0;right:0;bottom:0;height:24px;background:linear-gradient(rgba(23,26,46,0),${C.surface})"></div>` : '')) +
    (n ? abs(`right:${m}px;width:${rw}px;bottom:${64 + B}px;height:52px;gap:8px`, `${mark(e.nudge, 'not', 36)}<div class="grow cap"><span class="strong" style="color:${C.text}">${T2('Still to do', 'Por hacer')}: ${tr(n.name)}.</span> ${tr(n.description)}${e.progress ? ` <span style="color:${C.text}">${e.progress}</span>` : ''}</div>${icon('chevron', 16, C.text2)}`, 'row') : '') +
    abs(`left:${m}px;right:${m}px;bottom:${B}px;height:64px;gap:12px`, act(T2('Back to title', 'Volver al inicio'), 0, '') + act(T2('Best eras', 'Mejores eras'), 0, '', icon('leaderboard', 20)).replace('padding:0', `padding:0;margin-left:${big ? 20 : 8}px`) + '<div class="grow"></div>' + act(e.again, ES ? (big ? 200 : 176) : big ? 190 : 156, 'sec', icon(e.origin, 20)) + act(T2('New era', 'Nueva era'), big ? 190 : 140, 'pri'), 'row') + hw();
}
const civ = () => ({ end: 24, climate: { 10: 'cold', 11: 'cold', 12: 'cold', 13: 'cold', 18: 'hot', 19: 'hot', 20: 'hot' }, marks: [[4, 'stage'], [8, 'rivalUp'], [10, 'long_winter'], [12, 'rivalDown'], [15, 'society'], [18, 'warm_pulse'], [21, 'stage', C.accent]], icon: 'stage', tier: T2('Civilization', 'Civilización'), origin: 'water',
  story: T2('Your Water species built a civilization in epoch 21 and lasted to the end of the era.', 'Tu especie de Agua construyó una civilización en la época 21 y aguantó hasta el final de la era.'), score: T2('4,862', '4862'), rank: T2('Your best Normal era yet.', 'Tu mejor era en Normal hasta ahora.'), fresh: ['first_civilization', 'far_voices'], entries: T2('5 new entries in your notebook', '5 entradas nuevas en tu cuaderno'),
  parts: [[T2('Stage reached', 'Etapa alcanzada'), T2('Civilization', 'Civilización'), T2('4,500', '4500')], [T2('Epochs survived', 'Épocas sobrevividas'), '24', '240'], [T2('Peak population', 'Población máxima'), T2('812k', '812 mil'), '122']], facts: T2('Water · Normal · seed 2841 · 15 genes', 'Agua · Normal · semilla 2841 · 15 genes'), nudge: 'four_beginnings', progress: T2('3 of 4 origins', '3 de 4 orígenes'), again: T2('Water again', 'Otra vez Agua'), scroll: [1, 1] });
const society = () => ({ ...civ(), marks: civ().marks.slice(0, 6), icon: 'society', tier: T2('Society', 'Sociedad'), origin: 'earth', story: T2('Your Earth species formed a society and lived to the end of the era.', 'Tu especie de Tierra formó una sociedad y vivió hasta el final de la era.'), missing: T2('Knowledge reached 82% of what a civilization needs.', 'El conocimiento llegó al 82 % de lo que necesita una civilización.'), score: T2('3,342', '3342'), rank: T2('Number 3 in Best eras, Normal.', 'Puesto 3 en Mejores eras, Normal.'), fresh: ['whole_era', 'first_society', 'after_the_winter', 'complex_life'], nudge: 'lighter_again', progress: '', again: T2('Earth again', 'Otra vez Tierra'),
  parts: [[T2('Stage reached', 'Etapa alcanzada'), T2('Society', 'Sociedad'), T2('3,000', '3000')], [T2('Epochs survived', 'Épocas sobrevividas'), '24', '240'], [T2('Peak population', 'Población máxima'), T2('575k', '575 mil'), '102']], facts: T2('Earth · Normal · seed 9127 · 13 genes', 'Tierra · Normal · semilla 9127 · 13 genes') });
const extinct = () => ({ end: 11, dead: 1, climate: { 10: 'cold', 11: 'cold' }, marks: [[4, 'stage'], [8, 'rivalUp'], [10, 'long_winter'], [11, 'close', C.danger]], icon: 'close', tier: T2('Extinct', 'Extinta'), origin: 'fire', story: T2('Your Fire species died out in epoch 11: the cold took its last population.', 'Tu especie de Fuego se extinguió en la época 11: el frío acabó con su última población.'), missing: T2('Missing for a society: Intelligence 3 (you had 2) and Communication 1.', 'Lo que faltó para una sociedad: Inteligencia 3 (tenías 2) y Comunicación 1.'), score: T2('1,652', '1652'), rank: T2('Number 7 in Best eras, Harsh.', 'Puesto 7 en Mejores eras, Hostil.'), parts: [[T2('Stage reached', 'Etapa alcanzada'), T2('Complex life', 'Vida compleja'), T2('1,500', '1500')], [T2('Epochs survived', 'Épocas sobrevividas'), '11', '110'], [T2('Peak population', 'Población máxima'), T2('96k', '96 mil'), '42']], facts: T2('Fire · Harsh · seed 5530 · 6 genes', 'Fuego · Hostil · semilla 5530 · 6 genes'), nudge: 'embers_in_the_snow', again: T2('Fire again', 'Otra vez Fuego') });
const tooShort = () => ({ ...extinct(), dead: 0, end: 2, climate: {}, marks: [], icon: 'check', tier: T2('Survivor', 'Superviviente'), origin: 'air', story: T2('You closed the era in epoch 2, with your Air species still alive.', 'Cerraste la era en la época 2, con tu especie de Aire aún viva.'), missing: T2('Complex life needs 350k across 2 regions. Your peak was 21k.', 'La vida compleja necesita 350 mil en 2 regiones. Tu máximo fue 21 mil.'), score: '30', short: 1, rank: T2('Too short for Best eras: an era counts from epoch 4.', 'Demasiado corta para Mejores eras: una era cuenta desde la época 4.'), parts: [[T2('Stage reached', 'Etapa alcanzada'), T2('Cells', 'Células'), '0'], [T2('Epochs survived', 'Épocas sobrevividas'), '1', '10'], [T2('Peak population', 'Población máxima'), T2('21k', '21 mil'), '20']], facts: T2('Air · Normal · seed 118 · 1 gene', 'Aire · Normal · semilla 118 · 1 gen'), nudge: 'complex_life', again: T2('Air again', 'Otra vez Aire') });

// ── Best eras ───────────────────────────────────────────────────────────────
function erasScreen(empty) {
  const m = big ? I : 12, lv = [T2('Gentle', 'Apacible'), 'Normal', T2('Harsh', 'Hostil')], d = (s) => (ES ? s.replace('Dec', 'dic') : s);
  const f = `<div class="row" style="gap:${big ? 8 : 6}px">${['All', 'air', 'fire', 'earth', 'water'].map((t, i) => { const on = empty ? i === 3 : !i, name = i ? tr(by(ORIGINS, t).name) : T2('All', 'Todas'); return `<div class="chip row" style="height:36px;justify-content:center;${i && !(big && on) ? 'width:36px;padding:0' : ''}${on ? `;border-color:${C.accent};color:${C.accent}` : ''}">${i ? icon(t, 16) : ''}${!i || (big && on) ? name : ''}</div>`; }).join('')}</div>`;
  const sw = `<div class="tabs row" style="margin-left:${big ? 16 : 4}px">${lv.map((l, i) => `<div class="${i === (empty ? 2 : 1) ? 'on' : ''}" style="padding:0 ${big ? 14 : 9}px">${l}</div>`).join('')}</div>`;
  const rows = [['1', 'stage', `${T2('4,862', '4862')} · ${T2('Civilization', 'Civilización')}`, T2('Epoch 24 · peak 812k', 'Época 24 · máx. 812 mil'), 'water', '23 Dec'], ['2', 'stage', `${T2('4,848', '4848')} · ${T2('Civilization', 'Civilización')}`, T2('Epoch 24 · peak 640k', 'Época 24 · máx. 640 mil'), 'earth', '21 Dec'], ['3', 'society', `${T2('3,342', '3342')} · ${T2('Society', 'Sociedad')}`, T2('Epoch 24 · peak 575k', 'Época 24 · máx. 575 mil'), 'earth', '20 Dec'], ['4', 'check', `${T2('1,827', '1827')} · ${T2('Survivor', 'Superviviente')}`, T2('Epoch 24 · peak 410k', 'Época 24 · máx. 410 mil'), 'air', '18 Dec'], ['5', 'close', `${T2('1,632', '1632')} · ${T2('Extinct', 'Extinta')}`, T2('Epoch 9 · peak 96k', 'Época 9 · máx. 96 mil'), 'fire', '12 Dec']];
  return (empty ? '' : abs(`left:${m}px;right:${m}px;top:60px;gap:8px`, rows.map((r) => `<div class="card row" style="height:60px;gap:14px;padding:0 14px;flex:none"><span class="num t2" style="width:22px">${r[0]}</span>${icon(r[1], 24, r[1] === 'close' ? C.danger : C.accent)}<div class="grow"><div class="strong g">${r[2]}</div><div class="cap">${r[3]}</div></div><div class="row label" style="gap:6px;width:${big ? 110 : 80}px">${icon(r[4], 18)}${tr(by(ORIGINS, r[4]).name)}</div><span class="cap" style="width:52px;text-align:right">${d(r[5])}</span>${icon('chevron', 16, C.text2)}</div>`).join(''), 'col')) +
    (empty ? abs(`left:50%;top:${51 + (H - 51) / 2}px;transform:translate(-50%,-50%);width:360px;text-align:center`, `${icon('leaderboard', 32, C.text2)}<div style="margin:10px 0 16px">${T2('No Earth eras on Harsh yet. Finish one and it will appear here.', 'Aún no hay eras de Tierra en Hostil. Termina una y aparecerá aquí.')}</div><div class="btn pri" style="width:200px;margin:0 auto">${T2('Start an era', 'Empezar una era')}</div>`) : '') + header(T2('Best eras', 'Mejores eras'), f, sw) + hw();
}

// ── Title ───────────────────────────────────────────────────────────────────
function titleScreen(o = {}) {
  const c = fit(), s = c.s * 1.15, l = big ? I + 8 : 20, tile = (ic, t, dot) => `<div class="col" style="flex:1;height:52px;align-items:center;justify-content:center;gap:3px;border-radius:12px;background:rgba(23,26,46,.8)"><span style="position:relative;height:20px">${icon(ic, 20)}${dot ? newDot('top:-3px;right:-7px') : ''}</span><span class="label" style="line-height:16px">${t}</span></div>`;
  return dm({ cam: { s, x: W * (big ? .27 : .3), y: H / 2 - 225 * s }, bare: 1, regions: {} }) + abs('inset:0;background:linear-gradient(90deg,#0E1020 0%,rgba(14,16,32,.96) 38%,rgba(14,16,32,.25) 68%,rgba(14,16,32,.15))', '') +
    abs(`left:${l}px;width:${big ? 320 : 292}px;top:0;bottom:${B}px;justify-content:center`, `<div style="font:600 32px/40px 'Space Grotesk'">Evolution Inc<span class="acc">.</span></div><div class="t2">${T2('Seed a world. Guide its genes. Let nature decide.', 'Siembra un mundo. Guía sus genes. Deja que decida la naturaleza.')}</div>` +
      `<div class="card row" style="gap:12px;margin:${big ? 16 : 10}px 0 ${big ? 10 : 8}px;padding:${big ? 12 : 10}px 12px">${icon('water', 28, C.accent)}<span class="label" style="line-height:19px">${T2('Saved era · Water · Epoch 9 of 24 · Complex life', 'Era guardada · Agua · Época 9 de 24 · Vida compleja')}</span></div><div class="btn pri" style="flex:none">${T2('Continue', 'Continuar')}</div><div class="btn sec" style="flex:none;margin-top:8px">${T2('New era', 'Nueva era')}</div>` +
      `<div class="row" style="gap:8px;margin-top:${big ? 12 : 8}px">${tile('notebook', T2('Notebook', 'Cuaderno'), 1)}${tile('leaderboard', T2('Best eras', 'Mejores eras'))}${tile('settings', T2('Settings', 'Ajustes'))}</div>`, 'col') + hw();
}
const noted = () => abs(`left:50%;transform:translateX(-50%);bottom:${6 + B}px;width:max-content;max-width:${big ? 420 : 403}px;padding-left:6px`, `${mark('first_society', 'earned', 28)}<span class="grow">${T2('Noted: ', 'Anotado: ')}<b>${tr(by(ACH, 'first_society').name)}</b></span>`, 'news row');

// ── Reference sheets ────────────────────────────────────────────────────────
const marksSheet = () => abs(`left:20px;top:16px`, 'The 24 marks', 'title') + abs('left:20px;right:20px;top:52px;flex-wrap:wrap', ACH.map((a) => `<div class="col" style="width:${(W - 40) / 8}px;height:104px;align-items:center">${mark(a.id, 'earned', 56)}<div class="label" style="margin-top:4px;text-align:center;line-height:15px">${tr(a.name)}</div></div>`).join(''), 'row');
const statesSheet = () => abs('left:20px;top:16px', 'A mark: states and sizes', 'title') + abs('left:20px;right:20px;top:56px;gap:0;align-items:flex-start', [['complex_life', 'earned', 'Earned', 'Filled'], ['quiet_corner', 'not', 'Not earned', 'Hollow, thin'], ['back_from_little', 'hidden', 'Hidden', 'Dashed, «?»'], ['every_region', 'earned', 'New', 'Dot', 1], ['stubborn_life', 'earned', 'Hard, earned', 'Six rays'], ['few_and_enough', 'not', 'Hard, not yet', 'Six rays, hollow']].map((x) => `<div class="col" style="flex:1;align-items:center"><div style="position:relative">${mark(x[0], x[1], 64)}${x[4] ? newDot('top:2px;right:4px') : ''}</div><div class="label strong" style="margin-top:8px">${x[2]}</div><div class="cap">${x[3]}</div></div>`).join(''), 'row') +
  abs('left:20px;right:20px;top:196px;gap:28px', [56, 44, 40, 36, 28].map((s) => `<div class="col" style="align-items:center;gap:6px">${mark('first_civilization', 'earned', s)}<span class="cap">${s}</span></div>`).join('') + `<span class="cap grow">Pane 56 · page 42–46 · summary 40 · nudge 36 · news 28. The frame is a 48 grid; the mark sits in it at 24 units.</span>`, 'row');

const notebookScreens = () => ({
  title: titleScreen, eras: () => erasScreen(0), erasempty: () => erasScreen(1),
  summary: () => summaryScreen(civ()), summarysociety: () => summaryScreen(society()), summaryextinct: () => summaryScreen(extinct()), summaryshort: () => summaryScreen(tooShort()),
  nbach: () => nbFrame(0, achPage('every_region'), achPane('every_region', 'earned'), { lines: achLines() }), nbnot: () => nbFrame(0, achPage('four_beginnings'), achPane('four_beginnings', 'not'), { lines: achLines() }),
  nbempty: () => nbFrame(0, achPage('', { empty: 1 }), introPane(), { empty: 1, lines: achLines() }), nbnotice: () => nbFrame(0, achPage('complex_life', { notice: 1 }), achPane('complex_life', 'earned'), { lines: achLines(105) }) + notice(),
  nbgenes: () => nbFrame(1, genesPage('survival', 'thrift_cells'), genePane('thrift_cells')), nbmind: () => nbFrame(1, genesPage('mind', 'common_larder'), genePane('common_larder')), nbbody: () => nbFrame(1, genesPage('body', 'trail_song'), genePane('trail_song')),
  nbworld: () => nbFrame(2, worldPage('water'), worldPane('water')), nbevent: () => nbFrame(2, worldPage('long_winter'), worldPane('long_winter')),
  noted: () => dm({ regions: mid, migrations: mig }) + hud({ ep: 14, soc: 1, stage: T2('Society', 'Sociedad'), trend: 'up' }) + corners() + noted() + hw(),
  marks: marksSheet, markstates: statesSheet,
});
