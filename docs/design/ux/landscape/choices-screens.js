// The two choices of 08 §6.2, §6.3 and §6.6: origin and first land, and the gene trees with what each gene would do now.
// Uses the helpers of mockups.html (abs, header, panel, dial, dm, icon) and its W, H, I, B, big and ES.
function choicesScreens() {
  const t = (en, es) => (ES ? es : en), m = big ? I : 12;
  const LT = TS > 1.1; // large text: 08 §6.2
  // The bookmark in a box as wide as itself, so that it lines up with the text's edge.
  const ribbon = (s = 12, c = C.accent) => `<svg width="${s * 10 / 24}" height="${s * 17 / 24}" viewBox="7 3.5 10 17" style="flex:none;display:block"><path d="M7,3.5H17V20.5L12,16L7,20.5Z" fill="${c}"/></svg>`;
  const UP = '<span class="acc" style="font-size:.85em">▲</span>', DOWN = '<span class="dan" style="font-size:.85em">▼</span>';

  // ---- Origin (§6.2)
  const O = {
    air: [t('Air', 'Aire'), 'mobility', t('Crosses closed routes', 'Cruza rutas cerradas'), 'food', t('No extra food', 'Sin alimento extra')],
    fire: [t('Fire', 'Fuego'), 'heat', t('Heat feeds it', 'Se nutre de calor'), 'long_winter', t('Weak in the cold', 'Débil ante el frío')],
    earth: [t('Earth', 'Tierra'), 'terrain', t('Rock feeds it', 'Se nutre de roca'), 'mobility', t('Needs Mobility soon', 'Le falta Movilidad')],
    water: [t('Water', 'Agua'), 'temperature', t('Changes with the climate', 'Cambia con el clima'), 'strength', t('Rivals want its home', 'Su hogar atrae rivales')],
  };
  const ABILITY = {
    earth: ['strength', t('Strength +1', 'Fuerza +1'), t('Rock Feeding', 'Sustento de Roca'), t('On Rugged or Extreme terrain, rock covers 45% of the food you need, so you take less from the region.', 'En terreno escarpado o extremo, la roca cubre el 45 % del alimento que necesitas y tomas menos de la región.')],
    fire: ['heat', t('Heat resistance +1', 'Resistencia al calor +1'), t('Heat Feeding', 'Sustento de Calor'), t('In Hot or Scorching regions, heat covers 20% of the food you need, so you take less from the region.', 'En regiones cálidas o abrasadoras, el calor cubre el 20 % del alimento que necesitas y tomas menos de la región.')],
  };
  // One table: a row starts at the same height in the four cards.
  const originPick = (sel, first) => {
    const pad = big ? 14 : 10, gap = big ? 12 : 10, fnt = H >= 400 && !LT ? 'font:500 15px/21px Inter,system-ui' : '';
    const line = (ic, mark, text) => `<div class="row" style="gap:8px;align-items:flex-start;margin-top:${gap}px">${LT ? '' : icon(ic, 18, C.text)}<div class="label" style="flex:1;${fnt}">${mark} ${text}</div></div>`;
    const tick = (id) => (id === sel ? icon('check', 20, C.accent) : '');
    const card = ([id, o]) => `<div style="grid-row:1/-1;display:grid;grid-template-rows:subgrid;border-radius:14px;padding:${pad}px;background:${id === sel ? 'rgba(61,219,183,.10)' : 'var(--surface)'};box-shadow:inset 0 0 0 ${id === sel ? '2px var(--accent)' : '1.5px var(--outline)'}">
      ${LT ? `<div class="row" style="gap:8px">${icon(id, 28, id === sel ? C.accent : C.text)}<div class="head grow">${o[0]}</div>${tick(id)}</div>`
      : `<div><div class="row sp" style="align-items:flex-start;margin-left:-${big ? 6 : 5}px">${icon(id, big ? 48 : 40, id === sel ? C.accent : C.text)}${tick(id)}</div><div class="head" style="margin-top:8px">${o[0]}</div></div>`}
      ${line(o[1], UP, o[2])}${line(o[3], DOWN, o[4])}
      <div style="align-self:end">${first && id === 'earth' ? `<div class="row over acc" style="gap:${LT ? 6 : 8}px;padding-top:8px;color:var(--accent)">${LT ? ribbon(18) : `<span class="row" style="width:18px;justify-content:center">${ribbon(14)}</span>`}<span style="white-space:nowrap">${t('Good first start', 'Buen comienzo')}</span></div>` : ''}</div></div>`;
    const a = ABILITY[sel], bar = LT ? 84 : 68; // as tall as the longest of the four abilities asks
    return header(t('Choose your origin', 'Elige tu origen'), `<div class="chip row" style="height:36px;border-color:var(--outline)"><span class="t2">${t('Difficulty', 'Dificultad')}</span><span class="strong">${first ? t('Gentle', 'Apacible') : 'Normal'}</span>${icon('down', 14)}</div>`) +
      abs(`left:${m}px;right:${m}px;top:56px;bottom:${bar + 4 + B}px;display:grid;grid-template:auto auto auto 1fr/repeat(4,minmax(0,1fr));column-gap:8px`, Object.entries(O).map(card).join('')) +
      abs(`left:${m}px;right:${m}px;bottom:${B}px;height:${bar}px;gap:16px`, `<div class="grow label"><span style="display:inline-flex;vertical-align:-3px;margin-right:4px">${icon(a[0], 15)}</span><span class="strong">${a[1]} · ${a[2]}</span> <span class="t2">${a[3]}</span></div><div class="btn pri" style="flex:none;width:${big ? 220 : 180}px">${t('Choose ', 'Elegir ')}${O[sel][0]}</div>`, 'row') + hw();
  };

  // ---- Placement (§6.3)
  const good = t('Fits well', 'Encaja bien'), hot = t('Too hot', 'Pasa calor'), cold = t('Too cold', 'Pasa frío'), best = t('Good first start', 'Buen comienzo');
  const EARTH = { folded_ridges: { text: good, reach: .5, best }, furnace_spires: { text: hot, bad: 'heat', reach: .25 } };
  const AIR = { brimming_basin: { text: good, reach: 1, best }, glare_flats: { text: good, reach: 1 }, chill_drift: { text: cold, bad: 'cold', reach: 1 } };
  const place = (tags, origin, selected) => dm({ cam: selected ? focus(selected, fit()) : fit(), regions: {}, start: Object.keys(tags), lit: Object.keys(tags), startTags: tags, selected, origin }) +
    header(t('Where does life begin?', '¿Dónde empieza la vida?'), selected ? '' : `<span class="label t2" style="margin-right:8px">${t('Tap a bright region to see it.', 'Toca una región iluminada para verla.')}</span>`);
  const startPanel = () => panel(`<div class="title">${t('Folded Ridges', 'Crestas Plegadas')}</div><div class="row label strong acc" style="gap:8px;margin-top:2px"><span class="row" style="width:18px;justify-content:center">${ribbon(14)}</span>${best}</div>
    <div class="row" style="gap:6px;margin-top:10px">${dial('temperature', t('Mild', 'Templado'))}${dial('terrain', t('Rugged', 'Escarpado'))}${ES ? '' : dial('food', 'Food 4')}</div>${ES ? `<div class="row" style="margin-top:6px">${dial('food', 'Alimento 4')}</div>` : ''}
    <div class="row strong" style="gap:8px;margin-top:12px">${icon('check', 18, C.accent)}${t('No heat or cold to fight here.', 'Aquí no pasas calor ni frío.')}</div>
    <div class="label t2" style="margin-top:4px">${t('Rough ground: you reach 50% of the food.', 'Terreno abrupto: alcanzas el 50 % del alimento.')}</div>`, `<div class="btn pri">${t('Place life here', 'Poner vida aquí')}</div>`);

  // ---- Genes (§6.6)
  // [icon, text, its short form, what it hurts]
  const MARK = {
    help: (n, d) => ['<span class="acc">▲</span>', t(`Helps ${n}`, `Ayuda a ${n}`), '', d], same: () => ['<span class="t2">●</span>', t('No change', 'Sin cambios')], hurt: (n) => ['<span class="dan">▼</span>', t(`Hurts ${n}`, `Daña a ${n}`)],
    open: (n, d) => [icon('world', 12, C.accent), n === 1 ? t('Opens 1 region', 'Abre 1 región') : t(`Opens ${n} regions`, `Abre ${n} regiones`), t(`Opens ${n}`, `Abre ${n}`), d],
    opens: (region, d) => [icon('world', 12, C.accent), t('Opens ', 'Abre ') + region, '', d], // on the list, the only region by its name
    stage: (d) => [icon('society', 12, C.accent), t('Next stage', 'Nueva etapa'), t('Stage', 'Etapa'), d], soon: (n, ev, d) => [icon(ev, 12, C.accent), t(`Will help ${n}`, `Ayudará a ${n}`), '', d],
  };
  const mark = (k) => { const [ic, text, short, bad] = MARK[k[0]](...k.slice(1)); return `<span class="row fit" ${short ? `data-short="${short}"` : ''} style="gap:3px;width:max-content;font:600 11px/14px Inter,system-ui;color:${k[0] === 'same' ? C.text2 : C.text};white-space:nowrap">${ic}<span class="tx">${text}</span>${bad ? `<span class="dan" style="margin-left:1px">▼<span style="margin-left:2px">${bad}</span></span>` : ''}</span>`; };
  const tree = (nodes, links, sel) => {
    const pw = big ? 300 : 264, l = big ? I : 12, aw = W - pw - l - 12 - (big ? I : 0), gx = 18, nw = Math.min(144, (aw - 2 * gx) / 3), tall = H >= 400, nh = Math.max(tall ? 80 : 73, Math.ceil(13 + 60 * TS)), gy = tall ? 8 : 6, y0 = 51 + gy;
    const X = (c) => l + c * (nw + gx), Y = (r) => y0 + r * (nh + gy);
    let ln = '';
    for (const [c, r, c2, r2, lit] of links) { const y = Y(r) + nh / 2, y2 = Y(r2) + nh / 2; ln += r === r2 ? `<path d="M${X(c) + nw},${y}H${X(c2)}" stroke="${lit ? C.accent : C.outline}" stroke-width="2"/>` : `<path d="M${X(c) + nw},${y + 8 * Math.sign(r2 - r)}h9V${y2 - 6 * Math.sign(r2 - r)}H${X(c2)}" stroke="${C.outline}" stroke-width="2" fill="none"/>`; }
    return `<svg class="abs" style="inset:0" width="${W}" height="${H}">${ln}</svg>` + nodes.map((n) => {
      const box = `left:${X(n.c)}px;top:${Y(n.r)}px;width:${nw}px;height:${nh}px`;
      if (n.q) return abs(box, '?', 'node unk');
      const st = n.state, afford = !st && !n.dear;
      const status = st === 'own' ? (ES && !big ? '' : icon('check', 11, C.accent)) + t('Developed', 'Desarrollado') : st === 'dev' ? t('0.4 epochs', '0,4 épocas') : `${n.cost} ${t('EP', 'PE')}`;
      const ring = `<svg width="22" height="22"><circle cx="11" cy="11" r="9.5" fill="none" stroke="#3a3f63" stroke-width="2"/><circle cx="11" cy="11" r="9.5" fill="none" stroke="#3DDBB7" stroke-width="2" stroke-dasharray="36 60" transform="rotate(-90 11 11)"/>${icon(n.trait, 12, C.text, [5, 5])}</svg>`;
      return abs(box + `;padding:${tall ? '6px 8px' : '5px 8px'}${n.pick ? ';border-color:var(--accent)' : ''}`, `<div class="nm" style="${n.pick ? 'margin-right:10px' : ''}">${n.name}</div><div class="col" style="gap:${tall ? 1 : 0}px">${n.mark ? `<div>${mark(n.mark)}</div>` : ''}<div class="row sp"><div class="grow"><span class="st fit row" style="gap:4px;width:max-content;white-space:nowrap;${afford ? 'color:var(--accent);font-weight:600' : ''}">${status}</span></div><span class="row st" style="gap:3px;color:var(--text);margin-left:4px">${st === 'dev' ? ring : icon(n.trait, 14)}${n.level}</span></div></div>` +
        (n.pick ? `<div class="abs" style="top:-5.5px;right:-5.5px;width:20px;height:20px;border-radius:10px;background:var(--accent);display:flex;align-items:center;justify-content:center;box-shadow:0 0 0 2px var(--canvas)">${ribbon(13, C.canvas)}</div>` : ''), 'node ' + (st === 'own' ? 'own' : '') + (n.name === sel ? ' sel' : ''));
    }).join('');
  };
  const strip = (used, ep, picks, on = 0) => { const names = [t('Survival', 'Supervivencia'), t('Body', 'Cuerpo'), t('Mind', 'Mente')];
    const dots = `<span class="row" style="gap:4px;margin-right:6px">${[0, 1].map((i) => `<i style="width:12px;height:12px;border-radius:6px;border:1.5px solid var(--accent);${i < used ? 'background:var(--accent)' : ''}"></i>`).join('')}</span>`;
    return header(t('Genes', 'Genes'), (ES && !big ? dots : `<span class="cap" style="margin-right:${big ? 16 : 4}px">${t('Developing:', 'Desarrollando:')} ${used} ${t('of', 'de')} 2</span>`) + `<div class="tabs row" style="flex:none">${names.map((n, i) => `<div class="${i === on ? 'on' : ''}" style="position:relative;padding:0 ${big ? 22 : 13}px">${n}${picks[i] ? `<span style="position:absolute;top:0;right:${big ? 9 : 5}px;padding:0;line-height:0">${ribbon(14)}</span>` : ''}</div>`).join('')}</div><div class="row" style="width:${big ? 48 : 34}px;justify-content:center">${icon('why', 20, C.text2)}</div>`, `<div class="num" style="white-space:nowrap;margin-left:-${big ? 12 : 8}px">${ep}<span class="label t2"> ${t('EP', 'PE')}</span></div>`); };
  const pane = (html, foot = '') => { const pw = big ? 300 : 264; return abs(`right:0;top:51px;bottom:0;width:${pw + (big ? I : 0)}px;padding-right:${big ? I : 0}px`, `<div class="col" style="height:100%"><div class="grow" style="overflow:hidden;padding:8px 14px 0">${html}</div>${foot ? `<div style="padding:8px 14px ${8 + B}px;border-top:1px solid #3a3f63">${foot}</div>` : ''}</div>`, 'panel'); };
  const pickRow = (trait, name, k, price, dear) => `<div class="row" style="background:var(--raised);border-radius:12px;min-height:48px;padding:4px 10px;gap:10px;margin-bottom:6px">${icon(trait, 20, C.accent)}<div class="grow"><div class="strong" style="line-height:20px">${name}</div><div class="row" style="gap:0 8px;flex-wrap:wrap">${mark(k).replace(' fit', '')}<span style="font:${dear ? 400 : 600} 11px/14px Inter,system-ui;color:${dear ? 'var(--text2)' : 'var(--accent)'};white-space:nowrap">${price}</span></div></div>${icon('chevron', 16, C.text2)}</div>`;
  const close = `<div class="row" style="width:48px;height:48px;margin:-6px -14px -10px 0;justify-content:center;flex:none">${icon('close', 22)}</div>`;
  const geneTop = (name) => `<div class="row" style="margin-bottom:6px"><div class="grow"><div class="head">${name}</div><div class="row over acc" style="gap:6px;margin-top:1px;color:var(--accent)">${ribbon(13)}${t('Good pick now', 'Buena opción ahora')}</div></div>${close}</div>`;
  const heading = (x) => `<div class="over" style="margin:8px 0 2px">${x}</div>`;
  const species = () => `<div class="head" style="margin-top:12px">${t('Your species', 'Tu especie')}</div><div class="row" style="gap:12px;margin-top:6px;align-items:flex-start">${icon('earth', 40, C.accent)}<div><div class="strong">${O.earth[0]}</div><div class="cap">${ABILITY.earth[2]}. ${ABILITY.earth[3]}</div></div></div>`;
  const head = (h) => `<div class="row" style="gap:10px;margin-bottom:6px;align-items:flex-start"><span class="row" style="height:${24 * TS}px">${ribbon(16 * TS)}</span><span class="head">${h}</span></div>`;
  const note = `<div class="cap" style="margin-top:2px">${t('Advice for the world as it is now. Every gene costs food everywhere and makes the next ones cost more.', 'Consejo para el mundo tal como está. Cada gen gasta alimento en todas partes y encarece los siguientes.')}</div>`;
  const N = { ember: t('Ember Skin', 'Piel de Brasa'), frost: t('Frost Lattice', 'Malla de Escarcha'), slow: t('Slow Burn', 'Combustión Lenta'), ice: t('Ice Mantle', 'Manto de Hielo'), thrift: t('Thrift Cells', 'Células Ahorradoras'), cilia: t('Rowing Cilia', 'Cilios Remeros'), echo: t('Echo Loops', 'Bucles de Eco'), kin: t('Kin Bonds', 'Lazos de Clan'), spark: t('Spark Nodes', 'Nodos de Chispa'), signal: t('Signal Glow', 'Destello de Señal') };
  const LINKS = [[0, 0, 1, 0], [0, 0, 1, 1], [0, 2, 1, 1], [0, 2, 1, 2], [0, 3, 1, 3]];
  const firstNodes = (nothing) => [{ c: 0, r: 0, name: N.ember, cost: 25, trait: 'heat', level: 1, mark: nothing ? ['hurt', 1] : ['open', 1, 1], pick: !nothing }, { c: 1, r: 0, q: 1 }, { c: 1, r: 1, q: 1 },
    { c: 0, r: 2, name: N.frost, cost: 25, trait: 'cold', level: 1, mark: nothing ? ['hurt', 1] : ['open', 1, 1], pick: !nothing }, { c: 1, r: 2, q: 1 }, { c: 0, r: 3, name: N.slow, cost: 25, trait: 'efficiency', level: 1, mark: ['hurt', 1] }, { c: 1, r: 3, q: 1 }];
  const MID = [{ c: 0, r: 0, name: N.ember, cost: 39, trait: 'heat', level: 1, mark: ['hurt', 4] }, { c: 1, r: 0, q: 1 }, { c: 1, r: 1, q: 1 }, { c: 0, r: 2, name: N.frost, state: 'own', trait: 'cold', level: 1 },
    { c: 1, r: 2, name: N.ice, state: 'dev', trait: 'cold', level: 2 }, { c: 2, r: 2, q: 1 }, { c: 0, r: 3, name: N.slow, state: 'own', trait: 'efficiency', level: 1 }, { c: 1, r: 3, name: N.thrift, cost: 78, trait: 'efficiency', level: 2, mark: ['help', 3, 1], pick: 1 }, { c: 2, r: 3, q: 1 }];
  // With the Warm Pulse coming.
  const WARNED = MID.map((n) => n.name === N.ember ? { ...n, mark: ['soon', 1, 'warm_pulse', 4], pick: 1 } : { ...n, pick: 0, dear: n.cost > 60 });
  const MLINKS = [[0, 0, 1, 0], [0, 0, 1, 1], [0, 2, 1, 1], [0, 2, 1, 2, 1], [1, 2, 2, 2], [0, 3, 1, 3, 1], [1, 3, 2, 3]];
  const MIND = [{ c: 0, r: 1.5, name: N.spark, state: 'own', trait: 'intelligence', level: 1 }, { c: 1, r: 0, name: N.echo, cost: 86, trait: 'intelligence', level: 2, mark: ['stage', 2], pick: 1 }, { c: 1, r: 1, name: N.kin, cost: 78, trait: 'cooperation', level: 1, mark: ['stage'], pick: 1 },
    { c: 1, r: 3, name: N.signal, cost: 78, trait: 'communication', level: 1, mark: ['stage', 1] }, { c: 2, r: 0, q: 1 }, { c: 2, r: 1, q: 1 }, { c: 2, r: 2, q: 1 }];
  const MINDL = [[0, 1.5, 1, 0], [0, 1.5, 1, 1], [0, 1.5, 1, 3], [1, 0, 2, 0], [1, 1, 2, 1], [1, 1, 2, 2]];
  const eff = (ic, x, c = '') => `<div class="row ${c}" style="gap:8px">${icon(ic, 16)}<span class="grow">${x}</span></div>`;

  return {
    origin: () => originPick('earth', true),
    originlater: () => originPick('fire', false),
    placeempty: () => place(EARTH, 'earth') + hw(),
    placeair: () => place(AIR, 'air') + hw(),
    place: () => place(EARTH, 'earth', 'folded_ridges') + startPanel() + hw(),
    genes: () => strip(0, 25, [1, 1, 0]) + tree(firstNodes(), LINKS) + pane(head(t('Good picks now', 'Buenas opciones')) + pickRow('mobility', N.cilia, ['help', 1], t('25 EP', '25 PE')) + pickRow('heat', N.ember, ['opens', t('Furnace Spires', 'Agujas del Horno'), 1], t('25 EP', '25 PE')) + pickRow('cold', N.frost, ['opens', t('Pale Crown', 'Corona Pálida'), 1], t('25 EP', '25 PE')) + note + species()) + hw(),
    genesnone: () => strip(0, 31, [0, 0, 0]) + tree(firstNodes(true), LINKS) + pane(`<div class="head" style="margin-bottom:4px">${t('No good pick right now', 'Ahora no hay buena opción')}</div><div class="label">${t('Today every gene would cost more than it gives. Keep your EP: what helps changes with the climate.', 'Hoy cualquier gen costaría más de lo que da. Guarda los PE: lo que ayuda cambia con el clima.')}</div>` + species()) + hw(),
    genesmid: () => strip(1, 142, [1, 0, 1]) + tree(MID, MLINKS, N.thrift) + pane(`${geneTop(N.thrift)}
      <div class="card label" style="padding:6px 12px;line-height:20px">${eff('efficiency', t('Efficiency +1 (level 2)', 'Eficiencia +1 (nivel 2)'))}${eff('starving2', `${UP} ${t('Hunger deaths −10%', 'Muertes por hambre −10 %')}`)}${eff('food', t('This gene\'s upkeep: +7% food need', 'Mantener este gen: +7 % de alimento'), 't2')}</div>
      <div class="cap" style="margin-top:6px">${t('Effect now on your 4 populations', 'Efecto ahora en tus 4 poblaciones')}</div><div class="row" style="gap:8px;margin-bottom:6px;font:600 12px/16px Inter,system-ui;white-space:nowrap"><span class="acc">▲ ${t('Helps 3', 'Ayuda a 3')}</span><span class="t2">● ${t('No change 0', 'Igual 0')}</span><span class="dan">▼ ${t('Hurts 1', 'Daña a 1')}</span></div>
      <div class="over">${t('Good when', 'Conviene')}</div><div class="label" style="margin-bottom:5px">${t('Your regions are at capacity or shared with a rival.', 'Tus regiones están al límite o las compartes con un rival.')}</div><div class="over">${t('Bad when', 'No conviene')}</div><div class="label">${t('Food to spare: until your regions fill up, it only costs.', 'Sobra alimento: hasta llenar tus regiones, solo cuesta.')}</div>`,
      `<div class="btn pri col" style="gap:0;line-height:18px">${t('Develop for 78 EP', 'Desarrollar por 78 PE')}<span style="font:500 11px/14px Inter,system-ui">${t('Ready in 1.0 epochs (60 s at 1×)', 'Listo en 1 época (60 s a 1×)')}</span></div>`) + hw(),
    genesopens: () => strip(0, 25, [1, 1, 0]) + tree(firstNodes(), LINKS, N.ember) + pane(`${geneTop(N.ember)}
      <div class="card label" style="padding:6px 12px;line-height:20px">${eff('heat', t('Heat resistance +1 (level 1)', 'Resistencia al calor +1 (nivel 1)'))}${eff('food', t('This gene\'s upkeep: +8% food need', 'Mantener este gen: +8 % de alimento'), 't2')}</div>
      <div class="row" style="gap:8px;margin-top:8px;align-items:flex-start">${icon('world', 14, C.accent)}<span class="over grow" style="color:var(--accent)">${t('Could also live in: Furnace Spires', 'También podría vivir en: Agujas del Horno')}</span></div>
      <div class="cap" style="margin-top:6px">${t('Effect now on your population', 'Efecto ahora en tu población')}</div><div class="row" style="gap:8px;margin-bottom:6px;font:600 12px/16px Inter,system-ui;white-space:nowrap"><span class="t2">▲ ${t('Helps 0', 'Ayuda a 0')}</span><span class="t2">● ${t('No change 0', 'Igual 0')}</span><span class="dan">▼ ${t('Hurts 1', 'Daña a 1')}</span></div>
      <div class="over">${t('Good when', 'Conviene')}</div><div class="label" style="margin-bottom:5px">${t('Heat hurts you or closes a region, or the Warm Pulse nears.', 'El calor te daña o cierra regiones o viene el Pulso Cálido.')}</div>`,
      `<div class="btn pri col" style="gap:0;line-height:18px">${t('Develop for 25 EP', 'Desarrollar por 25 PE')}<span style="font:500 11px/14px Inter,system-ui">${t('Ready in 0.7 epochs (40 s at 1×)', 'Listo en 0,7 épocas (40 s a 1×)')}</span></div>`) + hw(),
    genesmind: () => strip(1, 60, [1, 0, 1], 2) + tree(MIND.map((n) => ({ ...n, dear: 1 })), MINDL) + saving() + hw(),
    genesmidopen: () => strip(1, 60, [1, 0, 1]) + tree(WARNED, MLINKS) + saving() + hw(),
  };
  function saving() { return pane(head(t('Worth saving for', 'Vale la pena ahorrar')) + pickRow('intelligence', N.echo, ['stage', 2], t('86 EP', '86 PE'), 1) + pickRow('cooperation', N.kin, ['stage'], t('78 EP', '78 PE'), 1) + heading(t('Good for the Warm Pulse', 'Bueno para el Pulso Cálido')) + pickRow('heat', N.ember, ['soon', 1, 'warm_pulse', 4], t('39 EP', '39 PE')) + note + species()); }
}
