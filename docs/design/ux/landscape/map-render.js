// Draws the world map from the real assets/data/map.json and world.json.
// Shared by every mockup; the drawing rules are docs/design/08-landscape-ux.md §4.
const TEMP = ['#DDEEFF', '#9CCBFF', '#5EA6F0', '#6CCB8E', '#F2B24C', '#F07A3E', '#E0475A'];
const TNAME = ['Glacial', 'Frozen', 'Cold', 'Mild', 'Hot', 'Scorching', 'Infernal'];
const C = { canvas: '#0E1020', surface: '#171A2E', raised: '#20243D', outline: '#646C9C', text: '#F2F3F8', text2: '#A9AEC8',
  accent: '#3DDBB7', onAccent: '#062A22', warning: '#FFC857', danger: '#FF6B78', drifters: '#B8A6FF', stalkers: '#FF7A9A' };
const hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
const mix = (a, b, t) => { const A = hex(a), B = hex(b); return 'rgb(' + A.map((v, i) => Math.round(v * t + B[i] * (1 - t))).join(',') + ')'; };

// Closed smooth shape: uniform Catmull–Rom through the points, as cubic Béziers.
function smooth(P, f, closed = true) {
  const N = P.length, q = P.map(f), at = (i) => closed ? q[(i + N) % N] : q[Math.max(0, Math.min(N - 1, i))];
  let d = `M${q[0].map((v) => v.toFixed(2))}`;
  for (let i = 0; i < (closed ? N : N - 1); i++) {
    const [a, b, c, e] = [at(i - 1), at(i), at(i + 1), at(i + 2)];
    d += `C${(b[0] + (c[0] - a[0]) / 6).toFixed(2)},${(b[1] + (c[1] - a[1]) / 6).toFixed(2)} ${(c[0] - (e[0] - b[0]) / 6).toFixed(2)},${(c[1] - (e[1] - b[1]) / 6).toFixed(2)} ${c[0].toFixed(2)},${c[1].toFixed(2)}`;
  }
  return d + (closed ? 'Z' : '');
}

// Icons on the 24 grid (from lib/theme/icons.dart).
const snow = (r, cx = 12, cy = 12) => [0, 1, 2].map((k) => { const a = k * Math.PI / 3; return `M${cx - r * Math.cos(a)},${cy - r * Math.sin(a)}L${cx + r * Math.cos(a)},${cy + r * Math.sin(a)}`; }).join('');
const shield = 'M16,13L22,15V19L19,22L16,19.5L13,22L10,19V15Z';
const wave = (y) => `M3,${y}q1.5,-2 3,0t3,0t3,0t3,0t3,0t3,0`;
const dots = (l) => l.map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="currentColor" stroke="none"/>`).join('');
const P = (d) => `<path d="${d}"/>`;
const ICON = {
  air: P('M3,8H14a1.5,1.5 0 0 0 0,-3M3,12H18a1.5,1.5 0 0 0 0,-3M3,16H12a1.5,1.5 0 0 0 0,-3'),
  fire: P('M12,3C16,8 19,11 19,15A7,7 0 0 1 5,15C5,12 7,10 9,8C9,11 10,12 11.5,12.5C11,9 11,6 12,3'),
  earth: P('M12,3L20,7.5V16.5L12,21L4,16.5V7.5ZM12,12V21M4,7.5L12,12L20,7.5'),
  water: P('M12,3C15,8 19,11 19,15A7,7 0 0 1 5,15C5,11 9,8 12,3Z'),
  heat: `<circle cx="9" cy="9" r="3.5"/>` + P([0, 1, 2, 3, 4, 5, 6, 7].map((k) => { const a = k * Math.PI / 4; return `M${9 + 5.5 * Math.cos(a)},${9 + 5.5 * Math.sin(a)}L${9 + 7 * Math.cos(a)},${9 + 7 * Math.sin(a)}`; }).join('') + shield),
  cold: P(snow(6.5, 9, 9) + shield),
  mobility: P('M4,6L9,12L4,18M10,6L15,12L10,18M16,6L21,12L16,18'),
  efficiency: P('M12,3C15,8 19,11 19,15A7,7 0 0 1 5,15C5,11 9,8 12,3Z') + `<path d="M5.2,15H18.8A6.8,6.8 0 0 1 5.2,15Z" fill="currentColor"/>`,
  strength: `<rect x="4" y="16" width="16" height="5" rx="2"/><rect x="6" y="10" width="12" height="5" rx="2"/><rect x="8.5" y="4.5" width="7" height="5" rx="2"/>`,
  intelligence: P('M6,17L12,6L18,17Z') + dots([[6, 17, 2.5], [12, 6, 2.5], [18, 17, 2.5]]),
  cooperation: `<circle cx="9" cy="12" r="6"/><circle cx="15" cy="12" r="6"/>`,
  communication: dots([[5, 12, 1.5]]) + P('M8.5,8.5a5,5 0 0 1 0,7M11.4,5.6a9,9 0 0 1 0,12.8M14.2,2.8a13,13 0 0 1 0,18.4'),
  temperature: `<rect x="9.5" y="3" width="5" height="12" rx="2.5"/><circle cx="12" cy="17.5" r="3.5"/>`,
  terrain: P('M2,19L9,7L13,13L16,9L22,19Z'),
  food: [7, 12, 17].map((x) => `<ellipse cx="${x}" cy="10" rx="2" ry="3.5"/><path d="M${x},13.5V20"/>`).join(''),
  long_winter: P(snow(8) + 'M12,6.5l-2,-2M12,6.5l2,-2M12,17.5l-2,2M12,17.5l2,2'),
  drought: `<rect x="3" y="4" width="18" height="16" rx="3"/>` + P('M9,4L11,10L8,14L10,20M11,10L16,12L21,11'),
  land_bridge: P('M4,16a8,8 0 0 1 16,0M2,16H4M20,16H22M2,20H22'),
  great_flood: P(wave(8) + wave(13) + wave(18)),
  eruption: P('M3,21L9,11H15L21,21M12,8V4M8.5,8L6.5,5M15.5,8L17.5,5'),
  blight: `<circle cx="12" cy="12" r="8.5"/>` + dots([[9, 9, 1.2], [14.5, 10, 1.2], [11, 14.5, 1.2], [15.5, 15, 1.2]]),
  genes: P('M7,3C7,6 17,9 17,12S7,18 7,21M17,3C17,6 7,9 7,12S17,18 17,21M9,7.5H15M9,16.5H15'),
  world: `<circle cx="12" cy="12" r="9"/>` + P('M3.6,9C7,7 9,11 12,9S17,6 20.4,9M4,16C7,14 10,17 13,15.5S18,14 20,16'),
  log: dots([[5, 6, 1.3], [5, 12, 1.3], [5, 18, 1.3]]) + P('M9,6H20M9,12H20M9,18H20'),
  pause: P('M9,6V18M15,6V18'), play: `<path d="M8,5L19,12L8,19Z" fill="currentColor"/>`,
  close: P('M6,6L18,18M18,6L6,18'), back: P('M15,5L8,12L15,19'), chevron: P('M9,5L16,12L9,19'), down: P('M5,9L12,16L19,9'),
  lock: `<rect x="5" y="11" width="14" height="10" rx="2"/>` + P('M8,11V8a4,4 0 0 1 8,0V11'), check: P('M5,12.5L10,17.5L19,7'),
  settings: P('M3,6H21M3,12H21M3,18H21') + dots([[15, 6, 2.6], [8, 12, 2.6], [13, 18, 2.6]]),
  warm_pulse: `<circle cx="12" cy="12" r="4"/><circle cx="12" cy="12" r="8.5"/>`,
  mineral_bloom: P('M12,3L14,10L21,12L14,14L12,21L10,14L3,12L10,10Z'),
  uplift: P('M3,21L9,12L13,16L16,13L21,21M12,10V3M9,6L12,3L15,6'),
  spiral: P('M12,12' + Array.from({ length: 60 }, (_, i) => { const t = i * .21, r = .7 * t; return `L${(12 + r * Math.cos(t)).toFixed(1)},${(12 + r * Math.sin(t)).toFixed(1)}`; }).join('')),
  menu: P('M4,7H20M4,12H20M4,17H20'), stage: P('M3,20H9V14H15V8H21'),
  society: `<circle cx="12" cy="6.5" r="3"/><circle cx="6.5" cy="16.5" r="3"/><circle cx="17.5" cy="16.5" r="3"/>` + P('M10.5,9L8,14M13.5,9L16,14M9.5,16.5H14.5'),
  why: `<circle cx="12" cy="12" r="9"/>` + P('M9.5,9.5a2.5,2.5 0 1 1 3.6,2.2c-.8,.4 -1.1,1 -1.1,1.800') + dots([[12, 16.6, 1.2]]),
  starving2: `<circle cx="12" cy="12" r="8.500" stroke-opacity=".4"/>` + P('M12,3.500a8.500,8.500 0 0 1 8.500,8.500'),
  bookmark: `<path d="M7,3.5H17V20.5L12,16L7,20.5Z" fill="currentColor"/>`,
  timer: `<circle cx="12" cy="13" r="8"/>` + P('M12,13V8.5M10,3H14'), plus: P('M12,6V18M6,12H18'),
  zoomIn: `<circle cx="10.5" cy="10.5" r="6.5"/>` + P('M15.5,15.5L21,21M10.5,7.5V13.5M7.5,10.5H13.5'),
  wholeWorld: P('M4,9V5H8M16,5H20V9M20,15V19H16M8,19H4V15') + `<circle cx="12" cy="12" r="3"/>`,
  warning: P('M12,3.5L21.5,20.5H2.5ZM12,10V14.5') + dots([[12, 17.4, 1.2]]),
  leaderboard: P('M3,21V13H9V21M9,13V7H15V21M15,16H21V21M3,21H21'),
  up: `<path d="M12,6L20,18H4Z" fill="currentColor"/>`, downT: `<path d="M12,18L4,6H20Z" fill="currentColor"/>`,
};
const icon = (n, s = 24, c = 'currentColor', x) => `<svg ${x === undefined ? '' : `x="${x[0]}" y="${x[1]}"`} width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" color="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="flex:none">${ICON[n]}</svg>`;

const markR = (units, z) => Math.min(13, 4 + 3.7 * Math.log10(1 + units)) * Math.min(1.25, z);

function textW(s, size, w = 600) { const c = textW.c ??= document.createElement('canvas').getContext('2d'); c.font = `${w} ${size}px Inter,system-ui`; return c.measureText(s).width; }

/** opts: w,h, cam {s,x,y} (pt per unit, offset), z (zoom), regions state, routes state, … */
function drawMap(map, world, o) {
  const { w, h, cam, z = 1, ts = 1 } = o, f = ([x, y]) => [cam.x + x * cam.s, cam.y + y * cam.s];
  const def = Object.fromEntries(world.regions.map((r) => [r.id, r]));
  const st = (id) => o.regions?.[id] ?? {}, temp = (id) => Math.max(-3, Math.min(3, def[id].temperature + (o.global ?? 0) + (st(id).dT ?? 0)));
  const paths = Object.fromEntries(map.regions.map((r) => [r.id, smooth(r.outline, f)]));
  let s = `<svg width="${w}" height="${h}" style="position:absolute;inset:0;display:block"><defs>`;
  const L = (d, c, sw = 1) => `<path d="${d}" stroke="${c}" stroke-width="${sw}" fill="none" stroke-opacity=".5"/>`;
  TEMP.forEach((c, i) => {
    const t = i - 3, g = t <= -2 ? (t === -3 ? 5 : 8) : 8;
    if (t < 0) s += `<pattern id="t${i}" width="${g}" height="${g}" patternUnits="userSpaceOnUse">${L(`M-1,${g + 1}L${g + 1},-1M-1,1L1,-1M${g - 1},${g + 1}L${g + 1},${g - 1}`, c)}${t <= -2 ? L(`M-1,-1L${g + 1},${g + 1}M${g - 1},-1L${g + 1},1M-1,${g - 1}L1,${g + 1}`, c) : ''}</pattern>`;
    if (t > 0) { const v = t === 1 ? 11 : 7; s += `<pattern id="t${i}" width="16" height="${v}" patternUnits="userSpaceOnUse">${L(`M0,${v / 2}q4,-3.5 8,0t8,0`, c)}${t === 3 ? `<circle cx="4" cy="1.5" r="1" fill="${c}"/>` : ''}</pattern>`; }
  });
  s += `<radialGradient id="sea" cx="50%" cy="45%" r="75%"><stop offset="0" stop-color="#151A33"/><stop offset="1" stop-color="${C.canvas}"/></radialGradient>
  <pattern id="evDrought" width="46" height="38" patternUnits="userSpaceOnUse"><path d="M0,10L14,14L20,4L34,8L46,2M14,14L12,28L24,38M12,28L0,30M34,8L36,24L46,30M36,24L24,38" stroke="${C.canvas}" stroke-opacity=".7" stroke-width="1.5" fill="none" stroke-linejoin="round"/></pattern>
  <pattern id="evBlight" width="22" height="20" patternUnits="userSpaceOnUse"><g fill="none" stroke="${C.text}" stroke-opacity=".35" stroke-width="1.2"><circle cx="5" cy="5" r="2.4"/><circle cx="16" cy="13" r="3.2"/><circle cx="6" cy="16" r="1.4"/></g></pattern>
  <pattern id="evBloom" width="40" height="34" patternUnits="userSpaceOnUse"><path d="M8,4l1.6,4.4L14,10l-4.4,1.6L8,16l-1.6,-4.4L2,10l4.4,-1.6ZM29,20l1.2,3.3L33.5,24.500l-3.300,1.200L29,29l-1.200,-3.300L24.500,24.500l3.300,-1.200Z" fill="${C.text}" fill-opacity=".38"/></pattern>
  <radialGradient id="evEruption"><stop offset="0" stop-color="#FF6B3E" stop-opacity=".85"/><stop offset=".55" stop-color="#E0475A" stop-opacity=".45"/><stop offset="1" stop-color="#E0475A" stop-opacity=".1"/></radialGradient>
  <filter id="lift" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="8" stdDeviation="10" flood-color="#000" flood-opacity=".55"/></filter></defs>`;
  s += `<rect width="${w}" height="${h}" fill="url(#sea)"/>`;
  // Chart grid: every 100 units, over the sea only (lands cover it).
  let g = ''; const u0 = Math.floor(-cam.x / cam.s / 100) * 100, v0 = Math.floor(-cam.y / cam.s / 100) * 100;
  for (let u = u0; f([u, 0])[0] < w; u += 100) g += `M${f([u, 0])[0]},0V${h}`;
  for (let v = v0; f([0, v])[1] < h; v += 100) g += `M0,${f([0, v])[1]}H${w}`;
  s += `<path d="${g}" stroke="${C.outline}" stroke-opacity=".13" fill="none"/>`;
  // Shallows: two rings round every coast, drawn under all lands so shared borders stay clean.
  const isl = map.islets.map((i) => smooth(i.outline, f));
  const all = [...Object.values(paths), ...isl].join('');
  for (const [sw, op] of [[20, .10], [11, .16]]) s += `<path d="${all}" fill="none" stroke="#7F8CD0" stroke-opacity="${op}" stroke-width="${sw * Math.min(1.5, cam.s / .65)}" stroke-linejoin="round"/>`;
  s += isl.map((d) => `<path d="${d}" fill="${mix(C.outline, C.canvas, .28)}" stroke="${C.outline}" stroke-opacity=".6"/>`).join('');
  const routeState = (r) => o.routes?.[r.id] ?? (world.routes.find((q) => q.id === r.id).open ? 'open' : 'closed');
  // A land bridge that has risen joins the coasts before the lands are drawn.
  for (const r of map.routes) if (r.bridge && routeState(r) === 'open') s += `<path d="${smooth(r.bridge, f)}" fill="${mix(C.outline, C.canvas, .55)}" stroke="${C.outline}" stroke-width="1.5"/>`;
  const dim = (id) => o.lit && !o.lit.includes(id);
  const order = [...map.regions].sort((a, b) => (a.id === o.selected) - (b.id === o.selected));
  for (const r of order) {
    const i = temp(r.id) + 3, d = paths[r.id], c = TEMP[i], ev = st(r.id).event;
    let q = `<path d="${d}" fill="${mix(c, C.canvas, .4)}"/>`;
    if (i !== 3) q += `<path d="${d}" fill="url(#t${i})" opacity=".75"/>`;
    // Active event effects: a pattern over the whole land, plus the solid badge.
    if (ev === 'drought') q += `<path d="${d}" fill="#3A3A48" opacity=".55"/><path d="${d}" fill="url(#evDrought)"/>`;
    if (ev === 'eruption') q += `<path d="${d}" fill="url(#evEruption)"/>`;
    if (ev === 'blight') q += `<path d="${d}" fill="url(#evBlight)"/>`;
    if (ev === 'mineral_bloom') q += `<path d="${d}" fill="url(#evBloom)"/>`;
    // Relief: as many peaks at each spot as the Terrain dial says.
    const H = def[r.id].terrain, k = Math.max(.9, Math.min(1.5, cam.s / .65));
    for (const p of r.anchors.relief) { const [x, y] = f(p); for (let n = 0; n < H; n++) { const a = x + (n - (H - 1) / 2) * 9 * k, b = y + (n % 2 ? 3 : 0) * k; q += `<path d="M${a - 6 * k},${b + 4 * k}L${a},${b - 5 * k}L${a + 6 * k},${b + 4 * k}" fill="${mix(c, C.canvas, .4)}" stroke="${C.text}" stroke-opacity=".5" stroke-width="1.5" stroke-linejoin="round" stroke-linecap="round"/>`; } }
    const sel = r.id === o.selected, start = o.start?.includes(r.id);
    q += `<path d="${d}" fill="none" stroke="${mix(c, C.canvas, .85)}" stroke-width="1.5"/>`;
    if (start) q += `<path d="${d}" fill="none" stroke="${C.accent}" stroke-width="2.5" stroke-dasharray="${sel ? '0' : '7 5'}"/>`;
    if (sel) q += `<path d="${d}" fill="none" stroke="${C.canvas}" stroke-width="7"/><path d="${d}" fill="none" stroke="${C.accent}" stroke-width="3"/>`;
    if (o.warnLand?.includes(r.id)) q += `<path d="${d}" fill="none" stroke="${C.warning}" stroke-width="3"/>`;
    s += `<g opacity="${dim(r.id) ? .4 : 1}" ${sel ? 'filter="url(#lift)"' : ''}>${q}</g>`;
  }
  // Routes.
  for (const r of map.routes) {
    const state = routeState(r), wr = world.routes.find((q) => q.id === r.id), hot = o.selected && [wr.a, wr.b].includes(o.selected);
    const d = smooth(r.path, f, false), closed = state.startsWith('closed') || state === 'opens', warn = state === 'opens' || state === 'closes';
    const col = warn ? C.warning : closed ? C.outline : hot ? C.text : '#C3C8E4', [mx, my] = f(r.path.length === 3 ? r.path[1] : [0, 1].map((i) => (r.path[0][i] + r.path[1][i]) / 2));
    const ends = [r.path[0], r.path.at(-1)].map(f);
    let q = '';
    if (closed && r.seam) q += `<path d="${smooth(r.seam, f, false)}" fill="none" stroke="#151A33" stroke-width="${14 * cam.s / .65}" stroke-linecap="round"/>`;
    q += `<path d="${d}" fill="none" stroke="${C.canvas}" stroke-width="6" stroke-linecap="round" stroke-opacity=".75"/><path d="${d}" fill="none" stroke="${col}" stroke-width="${hot ? 3 : 2.5}" stroke-linecap="round" ${closed ? 'stroke-dasharray="3 5"' : ''}/>`;
    q += ends.map(([x, y]) => `<circle cx="${x}" cy="${y}" r="3.5" fill="${C.canvas}" stroke="${col}" stroke-width="2"/>`).join('');
    if (closed) q += `<circle cx="${mx}" cy="${my}" r="8" fill="${C.canvas}" stroke="${warn ? C.warning : C.danger}" stroke-width="1.5"/><path d="M${mx - 3},${my - 3}l6,6m0,-6l-6,6" stroke="${warn ? C.warning : C.danger}" stroke-width="2" stroke-linecap="round"/>`;
    const lit = !o.lit || o.litRoutes?.includes(r.id) || (o.lit.includes(wr.a) && o.lit.includes(wr.b));
    s += `<g opacity="${lit ? 1 : .35}">${q}</g>`;
  }
  // Marks that fill nothing but say everything: migration, populations, texts, badges, pickups.
  const shape = (sp, x, y, r) => sp === 'player' ? `<circle cx="${x}" cy="${y}" r="${r}"` : sp === 'pale_drifters' ? `<path d="M${x},${y - r * 1.15}L${x + r * 1.1},${y + r * .8}H${x - r * 1.1}Z" stroke-linejoin="round"` : `<path d="M${x},${y + r * 1.15}L${x + r * 1.1},${y - r * .8}H${x - r * 1.1}Z" stroke-linejoin="round"`;
  const COL = { player: C.accent, pale_drifters: C.drifters, cinder_stalkers: C.stalkers };
  for (const m of o.migrations ?? []) { const p = map.routes.find((r) => r.id === m.route).path.map(f); const q = m.back ? [...p].reverse() : p;
    for (const t of [.22, .5, .78]) { let x, y; if (q.length === 3) { const i = t < .5 ? 0 : 1, k = t < .5 ? t * 2 : t * 2 - 1; x = q[i][0] + (q[i + 1][0] - q[i][0]) * k; y = q[i][1] + (q[i + 1][1] - q[i][1]) * k; } else { x = q[0][0] + (q[1][0] - q[0][0]) * t; y = q[0][1] + (q[1][1] - q[0][1]) * t; }
      s += shape(m.sp, x, y, 4.5) + ` fill="${COL[m.sp]}" stroke="${C.canvas}" stroke-width="2"/>`; } }
  const T = (x, y, t, size, col = C.text, wgt = 600, anchor = 'middle', extra = '') => `<text x="${x}" y="${y}" font-size="${size}" font-weight="${wgt}" fill="${col}" text-anchor="${anchor}" ${extra}>${t}</text>`;
  const chip = (cx, cy, text, ic, moved) => { const tw = textW(text, 11 * ts) + (moved ? 11 : 0), W = tw + 26, H = 18 * ts, x = cx - W / 2, y = cy - H / 2;
    return `<g><rect x="${x}" y="${y}" width="${W}" height="${H}" rx="${H / 2}" fill="${C.surface}" fill-opacity=".92" ${moved ? `stroke="${C.warning}" stroke-width="1.25"` : ''}/>${icon(ic, 12, C.text, [x + 6, cy - 6])}${T(x + 20, cy + 4 * ts, text, 11 * ts, C.text, 600, 'start')}${moved ? icon(moved > 0 ? 'up' : 'downT', 8, C.warning, [x + W - 14, cy - 4]) : ''}</g>`; };
  if (!o.bare) for (const r of map.regions) {
    const A = r.anchors, R = st(r.id), [lx, ly] = f(A.label), name = def[r.id].name[o.lang ?? 'en'];
    let q = T(lx, ly + 4 * ts, name, (z >= 1.5 ? 14 : 12) * ts, C.text, 600, 'middle', `paint-order="stroke" stroke="${C.canvas}" stroke-opacity=".55" stroke-width="3" stroke-linejoin="round"`);
    const c0 = f(A.chip), cx = c0[0], cy = Math.max(c0[1], ly + 17 * ts), t = temp(r.id), moved = Math.sign(t - def[r.id].temperature), word = (o.lang === 'es' ? ['Glacial', 'Helado', 'Frío', 'Templado', 'Cálido', 'Abrasador', 'Infernal'] : TNAME)[t + 3];
    if (z >= 1.5) { const w1 = textW(word, 11) + 26 + (moved ? 11 : 0), w2 = textW('0', 11) + 26, tot = w1 + w2 + 4; q += chip(cx - tot / 2 + w1 / 2, cy, word, 'temperature', moved) + chip(cx + tot / 2 - w2 / 2, cy, String(def[r.id].terrain), 'terrain', 0); }
    else q += chip(cx, cy, word, 'temperature', moved);
    // What this start would be like: how it fits, or that it is a good first one, and the food within reach (§6.3). A plate, not a button.
    const tag = o.startTags?.[r.id];
    if (tag && o.selected !== r.id) {
      const [mx, my] = f(A.marks), lh = 16 * ts, [ic, text, col] = tag.best ? ['bookmark', tag.best, C.accent] : [tag.bad ?? 'check', tag.text, tag.bad ? C.warning : C.accent];
      const barW = def[r.id].food * 14, W = 16 + Math.max(barW, textW(text, 12 * ts)) + 16, H = lh + 17, x = mx - W / 2, beside = x > cx + textW(word, 11 * ts) / 2 + 17, y = beside ? Math.max(my - H / 2, ly + 7 + 4 * ts) : Math.max(my - H / 2, cy + 9 * ts + 4);
      q += `<rect x="${x}" y="${y}" width="${W}" height="${H}" rx="10" fill="${C.surface}" fill-opacity=".92"/>` + icon(ic, 12, col, [x + 8, y + lh / 2 - 2]) + T(x + 24, y + lh / 2 + 4 + 4 * ts, text, 12 * ts, tag.best ? C.accent : C.text, 600, 'start');
      const by = y + H - 11; q += icon('food', 11, C.text, [x + 8, by - 3]) + `<rect x="${x + 24}" y="${by}" width="${barW}" height="5" rx="2.5" fill="${C.outline}"/><rect x="${x + 24}" y="${by}" width="${barW * tag.reach}" height="5" rx="2.5" fill="${C.text}"/>`;
    }
    const pops = R.pops ?? [], rs = pops.map((p) => markR(p.n, z)), gap = 9, tot = rs.reduce((a, v) => a + 2 * v, 0) + gap * (rs.length - 1);
    let [x, y] = f(A.marks); if (Math.abs(A.marks[0] - A.chip[0]) < 40) y = Math.max(y, cy + 28); x -= tot / 2;
    pops.forEach((p, i) => { const r0 = rs[i]; x += r0; const me = p.sp === 'player';
      q += shape(p.sp, x, y, r0) + ` fill="${COL[p.sp]}" stroke="${C.canvas}" stroke-width="3" paint-order="stroke"/>`;
      if (me) { const rr = r0 + 3.5, len = 2 * Math.PI * rr, share = { thriving: 1, capacity: .75, starving: .25 }[p.fed ?? 'capacity'];
        q += `<circle cx="${x}" cy="${y}" r="${rr}" fill="none" stroke="${C.canvas}" stroke-width="4"/><circle cx="${x}" cy="${y}" r="${rr}" fill="none" stroke="${p.fed === 'starving' ? C.danger : C.text}" stroke-width="2" stroke-dasharray="${len * share} ${len}" transform="rotate(-90 ${x} ${y})"/>` + icon(o.origin ?? 'water', r0 * 1.2, C.onAccent, [x - r0 * .6, y - r0 * .6]); }
      if (z >= 1.5) q += T(x, y + r0 + 17, p.label, 11, C.text, 600, 'middle', `paint-order="stroke" stroke="${C.canvas}" stroke-opacity=".6" stroke-width="3"`);
      x += r0 + gap; });
    if (z >= 1.5) { const [fx, fy] = f(A.food), F = def[r.id].food * 16; q += `<rect x="${fx - F / 2}" y="${fy - 2 + 10}" width="${F}" height="5" rx="2.5" fill="${C.canvas}"/><rect x="${fx - F / 2}" y="${fy - 2 + 10}" width="${F * (R.stock ?? .6)}" height="5" rx="2.5" fill="${C.text}"/>`; }
    if (R.badge) { const [bx, by] = f(A.badge); q += `<circle cx="${bx}" cy="${by}" r="13" fill="${R.solid ? C.surface : C.warning}" stroke="${R.solid ? C.warning : C.canvas}" stroke-width="2"/>` + icon(R.badge, 16, R.solid ? C.warning : C.onAccent, [bx - 8, by - 8]); }
    if (R.pickup) { const [px, py] = f(A.pickup); q += pickup(px, py, R.pickup, R.left ?? .7); }
    s += `<g opacity="${dim(r.id) ? .4 : 1}">${q}</g>`;
  }
  return s + (o.extra?.(f) ?? '') + '</svg>';
}
// A pickup: a light diamond with a sign inside and a ring of time left.
function pickup(x, y, kind, left, scale = 1) {
  const r = 12 * scale, R = 17 * scale, len = 2 * Math.PI * R;
  return `<g><circle cx="${x}" cy="${y}" r="${R}" fill="${C.canvas}" fill-opacity=".6"/><circle cx="${x}" cy="${y}" r="${R}" fill="none" stroke="${C.text}" stroke-width="2" stroke-opacity=".25"/><circle cx="${x}" cy="${y}" r="${R}" fill="none" stroke="${C.text}" stroke-width="2" stroke-dasharray="${len * left} ${len}" transform="rotate(-90 ${x} ${y})"/>
  <path d="M${x},${y - r}L${x + r},${y}L${x},${y + r}L${x - r},${y}Z" fill="${C.text}" stroke="${C.text}" stroke-width="3" stroke-linejoin="round"/>${kind === 'settle' ? `<circle cx="${x}" cy="${y}" r="${4.5 * scale}" fill="${C.accent}" stroke="${C.canvas}" stroke-width="2"/>` : `<path d="M${x},${y - 5 * scale}v${10 * scale}M${x - 5 * scale},${y}h${10 * scale}" stroke="${C.canvas}" stroke-width="2.5" stroke-linecap="round"/>`}</g>`;
}
