// LQ viewer: quantile dotplots of location quotients, and of their change between two years.
// Inputs: ../data/lq_inputs_aGVA.js (window.LQ_INPUTS, built by code/ABS_viewer_dataprep.R).
// Monte Carlo draws: ../shared/lq_sim.js. Drawing: D3.
(function () {
  'use strict';

  const INPUTS = window.LQ_INPUTS;
  const META = INPUTS.meta;
  const YEARS = META.years;
  const FIRST = YEARS[0];
  const LAST = YEARS[YEARS.length - 1];
  const PROV = META.provisional_year;
  const REGIONS = META.regions;
  const N_DRAWS = 1000;
  const N_DOTS = 20;
  const FLAG = LQSim.FLAG;
  const MINUS = '−';

  const levels = {};
  const getLevel = (name) => levels[name] || (levels[name] = new LQSim.Level(name, INPUTS.levels[name], REGIONS.length));
  const sectorsOf = (lvl) => INPUTS.levels[lvl].sectors;
  const sectionNames = Object.fromEntries(sectorsOf('section').map((s) => [s.code, s.short]));


  // STATE AND URL----

  // flex: a 3-year window may use 2 years for a cell that can't use the third
  const defaults = { view: 'industry', level: 'division', sector: '25', region: 'TLE', from: FIRST, to: LAST, avg: 3, flex: true, bars: false, rho: 0, n: 5, exl: false };
  // 'Compare with the UK excluding London' leaves London out of the totals and the rows
  const LONDON = REGIONS.findIndex((r) => r.code === 'TLI');
  let movedFromLondon = false;   // set when leaving London out moves the region view off London
  const N_CHOICES = [3, 5, 10, 20];

  // Rankings offered at the top of the Industry list (divisions only). Each shows the top or
  // bottom n divisions, all regions for each. 'conc': how much LQs differ across regions (SD of
  // log LQ). 'unc': how wide the regions' 95% ranges are (mean log of top / bottom).
  const RANKS = {
    'most-concentrated': { measure: 'conc', top: true, option: 'Most concentrated (LQs differ most between regions)', title: (n) => `The ${n} most concentrated industries` },
    'least-concentrated': { measure: 'conc', top: false, option: 'Least concentrated (LQs most alike)', title: (n) => `The ${n} least concentrated industries` },
    'most-uncertain': { measure: 'unc', top: true, option: 'Most uncertain (widest ranges)', title: (n) => `The ${n} industries with the most uncertain LQs` },
    'least-uncertain': { measure: 'unc', top: false, option: 'Least uncertain (narrowest ranges)', title: (n) => `The ${n} industries with the least uncertain LQs` }
  };
  const isRank = (v) => Object.prototype.hasOwnProperty.call(RANKS, v);
  const MIN_REGIONS = 6;   // a division needs this many regions with LQs to be ranked

  // One region's divisions are grouped by section by default
  const canGroup = (s) => s.view === 'region' && s.level === 'division';
  const defaultSort = (s) => (canGroup(s) ? 'section' : 'lq');

  // Remember the last division-level choice (a division or a ranking) and the last actual
  // division, so going to sections and back keeps them
  let lastDivision = '25';
  let lastRealDivision = '25';
  const sectionOf = (code) => sectorsOf('division').find((s) => s.code === code).section;

  const clamp = (v, lo, hi) => Math.min(Math.max(v, lo), hi);

  function validate(s) {
    if (isRank(s.sector)) {
      if (s.level !== 'division') s.sector = sectionOf(lastRealDivision);
    } else if (!sectorsOf(s.level).some((x) => x.code === s.sector)) {
      s.sector = s.level === 'division' ? '25' : 'C';
    }
    if (!REGIONS.some((r) => r.code === s.region)) s.region = defaults.region;
    if (s.exl && s.region === REGIONS[LONDON].code) { s.region = defaults.region; movedFromLondon = true; }
    if (!N_CHOICES.includes(s.n)) s.n = defaults.n;
    if (s.avg !== 3) s.flex = false;
    if (!['section', 'lq', 'change', 'order'].includes(s.sort)) s.sort = defaultSort(s);
    if (s.sort === 'section' && !canGroup(s)) s.sort = 'lq';
    const minYear = FIRST + s.avg - 1;
    s.from = clamp(s.from, minYear, LAST);
    s.to = clamp(s.to, minYear, LAST);
    if (s.from > s.to) [s.from, s.to] = [s.to, s.from];
    return s;
  }

  function readUrl() {
    const p = new URLSearchParams(location.search);
    const s = Object.assign({}, defaults);
    if (['industry', 'region'].includes(p.get('view'))) s.view = p.get('view');
    if (['section', 'division'].includes(p.get('level'))) s.level = p.get('level');
    if (p.get('sector')) s.sector = p.get('sector');
    if (p.get('region')) s.region = p.get('region');
    const num = (k) => (p.get(k) == null ? NaN : Number(p.get(k)));
    if ([1, 3].includes(num('avg'))) s.avg = num('avg');
    if (Number.isInteger(num('from'))) s.from = num('from');
    if (Number.isInteger(num('to'))) s.to = num('to');
    if (p.get('bars') === '1') s.bars = true;
    s.sort = p.get('sort') || defaultSort(s);
    if (num('rho') === 0.45) s.rho = 0.45;
    if (N_CHOICES.includes(num('n'))) s.n = num('n');
    if (p.get('exlon') === '1') s.exl = true;
    if (p.get('flex') === '1') s.flex = true;
    if (p.get('flex') === '0') s.flex = false;
    return validate(s);
  }

  function urlFor(s) {
    const p = new URLSearchParams({ view: s.view, level: s.level });
    if (s.view === 'industry') p.set('sector', s.sector); else p.set('region', s.region);
    if (s.view === 'industry' && isRank(s.sector) && s.n !== defaults.n) p.set('n', s.n);
    p.set('from', s.from);
    p.set('to', s.to);
    if (s.avg !== defaults.avg) p.set('avg', s.avg);
    if (s.avg === 3 && s.flex !== defaults.flex) p.set('flex', s.flex ? 1 : 0);
    if (s.bars) p.set('bars', 1);
    if (s.sort !== defaultSort(s)) p.set('sort', s.sort);
    if (s.rho) p.set('rho', s.rho);
    if (s.exl) p.set('exlon', 1);
    return '?' + p.toString();
  }

  const state = readUrl();
  if (state.level === 'division') {
    lastDivision = state.sector;
    if (!isRank(state.sector)) lastRealDivision = state.sector;
  }
  const rankMode = () => state.view === 'industry' && isRank(state.sector);


  // LABELS----

  const windowYears = (end, avg) => d3.range(end - avg + 1, end + 1);
  const windowLabel = (end, avg) => (avg === 1 ? String(end) : `${end - 2}–${String(end).slice(2)}`);
  const includesProv = (end, avg) => windowYears(end, avg).includes(PROV);
  const sectorLabel = (sec) => `${sec.code} ${sec.short}`;
  const regionName = (code) => REGIONS.find((r) => r.code === code).name;

  function fmtLQ(v) {
    if (!Number.isFinite(v)) return '–';
    if (v >= 10) return v.toFixed(1);
    if (v >= 0.1) return v.toFixed(2);
    return v.toPrecision(2);
  }
  function fmtChange(ratio, digits) {
    if (!Number.isFinite(ratio)) return '–';
    const p = 100 * (ratio - 1);
    const r = p.toFixed(digits == null ? 0 : digits);
    if (Number(r) === 0) return '0%';
    return (p > 0 ? '+' : MINUS) + Math.abs(Number(r)) + '%';
  }
  function fmtProb(p) {
    if (!Number.isFinite(p)) return '';
    if (p >= 0.995) return '>99%';
    if (p <= 0.005) return '<1%';
    return Math.round(100 * p) + '%';
  }
  const fmtMoney = (v) => '£' + d3.format(',.0f')(v) + 'm';

  const flagText = {
    [FLAG.c]: 'Suppressed by ONS',
    [FLAG.low]: 'Too small to publish',
    [FLAG.x]: 'Not available',
    [FLAG.neg]: 'Zero or negative aGVA',
    [FLAG.nose]: 'No SE published',
    [FLAG.unstable]: "Can't be estimated: UK total near zero",
    [FLAG.nobase]: 'Rest-of-UK total not known'
  };
  const isHiddenFlag = (f) => f === FLAG.c || f === FLAG.low || f === FLAG.x;

  // Which years of a window a cell is hidden in, for the row note
  function hiddenYears(lvl, c, years) {
    return years.filter((y) => isHiddenFlag(INPUTS.levels[lvl].years[y].f[c]));
  }

  // Years in which a sector's rest-of-UK total isn't known: London and another region are both
  // hidden (and the UK value is published, so London's part of the hidden remainder is unknown)
  function noBaseYears(lvl, j, years) {
    const nS = sectorsOf(lvl).length;
    return years.filter((y) => {
      const Y = INPUTS.levels[lvl].years[y];
      if (!isHiddenFlag(Y.f[LONDON * nS + j]) || Y.huk[j]) return false;
      return REGIONS.some((_, r) => r !== LONDON && isHiddenFlag(Y.f[r * nS + j]));
    });
  }

  function rowNote(flag, lvl, c, years) {
    if (isHiddenFlag(flag)) return `${flagText[flag]} in ${hiddenYears(lvl, c, years).join(', ')}`;
    if (flag === FLAG.nobase) {
      return `${flagText[flag]} in ${noBaseYears(lvl, c % sectorsOf(lvl).length, years).join(', ')}: London and another region hidden`;
    }
    return flagText[flag] || '';
  }


  // DRAWS (cached by window)----

  // ex: the region index left out (-1 for none). n: draws (0 gives central LQs only).
  // minY: years a cell needs in the window (default: all of them).
  const cache = new Map();
  function getWindow(lvl, years, rho, ex, n, minY) {
    if (ex == null) ex = -1;
    if (n == null) n = N_DRAWS;
    if (minY == null) minY = years.length;
    const key = `${lvl}|${rho}|${years.join(',')}|${ex}|${n}|${minY}`;
    if (cache.has(key)) {
      const w = cache.get(key);
      cache.delete(key);
      cache.set(key, w);
      return w;
    }
    const w = getLevel(lvl).windowDraws(years, n, rho, ex, minY);
    cache.set(key, w);
    while (cache.size > 8) cache.delete(cache.keys().next().value);
    return w;
  }

  const drawable = (f) => f === FLAG.ok || f === FLAG.nose;

  // Rank a level's sectors on one window. Concentration: SD across regions of log LQ (so LQs of
  // 2 and 0.5 count as equally far from 1). Uncertainty: mean across regions of
  // log(97.5th / 2.5th percentile). Only regions with an LQ (concentration) or with draws
  // (uncertainty) count; sectors with fewer than MIN_REGIONS of them are left out.
  // Cached on the window object.
  function rankSectors(lvl, w, measure) {
    const cacheKey = '_rank_' + measure;
    if (w[cacheKey]) return w[cacheKey];
    const L = getLevel(lvl);
    const ranked = [], excluded = [];
    L.sectors.forEach((sector, j) => {
      const vals = [];
      let lo = Infinity, hi = -Infinity;
      REGIONS.forEach((_, r) => {
        const c = r * L.nS + j;
        if (measure === 'conc' && Number.isFinite(w.central[c])) {
          vals.push(Math.log(w.central[c]));
          lo = Math.min(lo, w.central[c]);
          hi = Math.max(hi, w.central[c]);
        }
        if (measure === 'unc' && w.flag[c] === FLAG.ok) {
          const sm = LQSim.summarise(LQSim.cellDraws(w, c), N_DOTS);
          vals.push(Math.log(sm.q975 / sm.q025));
        }
      });
      if (vals.length < MIN_REGIONS) { excluded.push({ j, sector, n: vals.length }); return; }
      const score = measure === 'conc' ? d3.deviation(vals) : d3.mean(vals);
      ranked.push({ j, sector, n: vals.length, score, lo, hi });
    });
    ranked.sort((a, b) => b.score - a.score || a.j - b.j);
    return (w[cacheKey] = { ranked, excluded });
  }

  // Sort rows in place. Hidden rows go last, in SIC order.
  function sortRows(rows, sort, hasChange) {
    const byDesc = (key) => (a, b) => {
      const va = a[key], vb = b[key];
      const fa = Number.isFinite(va), fb = Number.isFinite(vb);
      if (fa && fb) return vb - va;
      if (fa) return -1;
      if (fb) return 1;
      return a.order - b.order;
    };
    if (sort === 'lq') rows.sort(byDesc('centralEnd'));
    else if (sort === 'change' && hasChange) rows.sort(byDesc('changeCentral'));
    else if (sort === 'change') rows.sort(byDesc('centralEnd'));
    else rows.sort((a, b) => a.order - b.order);
  }

  const fmtTimes = (ratio) => (ratio < 2 ? ratio.toFixed(2) : ratio.toFixed(1)) + '×';

  // Rows for the current view, in groups. A group has a title only when the rows are grouped:
  // one region's divisions by section, or a ranking's divisions.
  function buildRows(s) {
    const L = getLevel(s.level);
    const rIdx = REGIONS.findIndex((r) => r.code === s.region);
    const endYears = windowYears(s.to, s.avg);
    const startYears = windowYears(s.from, s.avg);
    const ex = s.exl ? LONDON : -1;
    const minY = s.flex ? 2 : undefined;
    const wEnd = getWindow(s.level, endYears, s.rho, ex, N_DRAWS, minY);
    const hasChange = s.from !== s.to;
    const wStart = hasChange ? getWindow(s.level, startYears, s.rho, ex, N_DRAWS, minY) : null;
    // With London left out, the whole-UK LQs (published values only) go in the tooltip and table
    const wEndUK = s.exl ? getWindow(s.level, endYears, s.rho, -1, 0, minY) : null;
    const rowFor = (r, j, order) => makeRow(s, L, wEnd, wStart, endYears, startYears, r, j, order, wEndUK);
    const endL = windowLabel(s.to, s.avg);
    // The regions shown: all, or all but London
    const regionIdx = REGIONS.map((_, r) => r).filter((r) => r !== ex);
    const nRegions = regionIdx.length;

    let groups, ranking = null;
    if (s.view === 'industry' && isRank(s.sector)) {
      const rk = RANKS[s.sector];
      ranking = rankSectors(s.level, wEnd, rk.measure);
      const picked = rk.top ? ranking.ranked.slice(0, s.n) : ranking.ranked.slice(-s.n).reverse();
      groups = picked.map((it, i) => {
        const sub = rk.measure === 'conc'
          ? `SD of log LQ across regions ${it.score.toFixed(2)}; LQs from ${fmtLQ(it.lo)} to ${fmtLQ(it.hi)}`
          : `95% ranges: top end averages ${fmtTimes(Math.exp(it.score))} the bottom`;
        const ukMissing = !!(wEnd.ukMissing[it.j] || (wStart && wStart.ukMissing[it.j]));
        return {
          kind: 'rank',
          title: `${i + 1}. ${sectorLabel(it.sector)}${ukMissing ? ' †' : ''}${it.sector.partial ? ' *' : ''}`,
          sub: sub + (it.n < nRegions ? ` (${it.n} of ${nRegions} regions)` : '') + ` in ${endL}`,
          name: it.sector.name,
          rows: regionIdx.map((r) => rowFor(r, it.j, r))
        };
      });
    } else if (s.view === 'industry') {
      const sIdx = L.sectors.findIndex((x) => x.code === s.sector);
      groups = [{ rows: regionIdx.map((r) => rowFor(r, sIdx, r)) }];
    } else if (s.sort === 'section') {
      // Sections ordered by their divisions' LQs averaged with UK aGVA weights (with nothing
      // hidden, that is the section's own LQ); divisions by LQ within each (below)
      const all = L.sectors.map((_, j) => rowFor(rIdx, j, j));
      groups = d3.groups(all, (row) => row.sector.section).map(([sec, rows], gi) => {
        let sw = 0, swl = 0, hidden = 0;
        rows.forEach((row) => {
          const wt = wEnd.sectorTotal[row.sIdx];
          if (Number.isFinite(row.centralEnd) && wt > 0) { sw += wt; swl += wt * row.centralEnd; } else hidden++;
        });
        const avg = sw > 0 ? swl / sw : NaN;
        let sub = Number.isFinite(avg) ? `average LQ ${fmtLQ(avg)}, weighted by ${s.exl ? 'rest-of-UK' : 'UK'} aGVA` : 'no division LQs to average';
        if (Number.isFinite(avg) && hidden) sub += ` (${hidden} of ${rows.length} divisions hidden, left out)`;
        // Short form for the marker label on the chart
        const avgLabel = !Number.isFinite(avg) ? ''
          : `${fmtLQ(avg)} average` + (hidden ? `, from ${rows.length - hidden} of ${rows.length} divisions` : '');
        return { kind: 'section', title: `${sec} ${sectionNames[sec]}`, sub, avgLabel, name: sectionNames[sec], avg, order: gi, rows };
      });
      groups.sort((a, b) => {
        const fa = Number.isFinite(a.avg), fb = Number.isFinite(b.avg);
        if (fa && fb) return b.avg - a.avg;
        if (fa !== fb) return fa ? -1 : 1;
        return a.order - b.order;
      });
    } else {
      groups = [{ rows: L.sectors.map((_, j) => rowFor(rIdx, j, j)) }];
    }

    // Grouped by section: divisions by LQ, highest first, within each section
    groups.forEach((g) => sortRows(g.rows, s.sort === 'section' ? 'lq' : s.sort, hasChange));
    const rows = groups.flatMap((g) => g.rows.map((row) => Object.assign(row, { group: g })));
    return { groups, rows, hasChange, endYears, startYears, ranking, wEnd, wStart, grouped: !!groups[0] && !!groups[0].title };
  }

  // The years a cell's window LQ used, if that's fewer than all of them (and it has an LQ)
  function yearsUsed(w, c, years) {
    if (!drawable(w.flag[c])) return null;
    const ys = years.filter((_, i) => w.used[c] & (1 << i));
    return ys.length < years.length ? ys : null;
  }

  // Why a cell's window skipped a year: hidden, or (London left out) no rest-of-UK total
  function skippedText(lvl, c, years, used) {
    return years.filter((y) => !used.includes(y)).map((y) =>
      `${y} ${isHiddenFlag(INPUTS.levels[lvl].years[y].f[c]) ? 'is hidden' : 'has no rest-of-UK total'}`).join('; ');
  }

  // One region x sector row: central LQs, dot summaries and notes for the end window, and the
  // change from the start window if there is one
  function makeRow(s, L, wEnd, wStart, endYears, startYears, r, j, order, wEndUK) {
    const c = r * L.nS + j;
    const sector = L.sectors[j];
    const region = REGIONS[r];
    const row = {
      c, sIdx: j, order, sector, region,
      centralEndUK: wEndUK ? wEndUK.central[c] : NaN,
      label: s.view === 'industry' ? region.name : sectorLabel(sector),
      flagEnd: wEnd.flag[c],
      centralEnd: wEnd.central[c],
      valueEnd: wEnd.value[c] / Math.max(LQSim.popcount(wEnd.used[c]), 1),
      // Years used, when a window's LQ uses fewer than all its years
      usedEnd: yearsUsed(wEnd, c, endYears),
      usedStart: wStart ? yearsUsed(wStart, c, startYears) : null,
      ukMissing: !!(wEnd.ukMissing[j] || (wStart && wStart.ukMissing[j])),
      noteEnd: rowNote(wEnd.flag[c], s.level, c, endYears)
    };
    if (s.avg === 1) {
      const y = INPUTS.levels[s.level].years[s.to];
      if (y.v[c] != null && y.se[c] != null && y.v[c] > 0) row.cov = y.se[c] / y.v[c];
    }
    if (wEnd.flag[c] === FLAG.ok) row.lq = LQSim.summarise(LQSim.cellDraws(wEnd, c), N_DOTS);
    if (wStart) {
      row.flagStart = wStart.flag[c];
      row.centralStart = wStart.central[c];
      row.noteStart = rowNote(wStart.flag[c], s.level, c, startYears);
      if (drawable(row.flagEnd) && drawable(row.flagStart)) {
        row.changeCentral = row.centralEnd / row.centralStart;
        if (row.flagEnd === FLAG.ok && row.flagStart === FLAG.ok) {
          row.change = LQSim.summarise(LQSim.ratioDraws(wEnd, wStart, c), N_DOTS);
        }
      }
    }
    return row;
  }


  // GEOMETRY----

  // Stack quantile dots into columns (Wilkinson-style): dots closer than one diameter share a
  // column, columns sit at their dots' mean, then get nudged apart so they don't overlap.
  function stackDots(xs, d) {
    const bins = [];
    xs.forEach((x, i) => {
      const last = bins[bins.length - 1];
      if (last && x - last.x0 < d) last.items.push(i);
      else bins.push({ x0: x, items: [i] });
    });
    bins.forEach((b) => { b.cx = d3.mean(b.items, (i) => xs[i]); });
    for (let iter = 0; iter < 20; iter++) {
      let moved = false;
      for (let k = 1; k < bins.length; k++) {
        const gap = bins[k].cx - bins[k - 1].cx;
        if (gap < d - 0.01) {
          const push = (d - gap) / 2;
          bins[k - 1].cx -= push;
          bins[k].cx += push;
          moved = true;
        }
      }
      if (!moved) break;
    }
    return bins;
  }

  // Ticks on a log scale, picked by priority so the round ones win, at least minGap px apart
  function pickTicks(scale, candidates, minGap) {
    const [lo, hi] = scale.domain();
    const chosen = [];
    for (const v of candidates) {
      if (v < lo || v > hi) continue;
      const px = scale(v);
      if (chosen.every((u) => Math.abs(scale(u) - px) >= minGap)) chosen.push(v);
    }
    return chosen.sort((a, b) => a - b);
  }
  const lqTickCandidates = [1, 0.5, 2, 0.1, 10, 0.2, 5, 0.25, 4, 0.01, 100, 20, 0.05, 50, 0.02, 3, 1.5, 0.75, 0.8, 1.25, 0.67, 0.4, 0.3, 6, 8, 15, 30, 0.6, 0.7, 0.9, 1.1, 1.2, 1.4, 1.6, 1.8, 2.5];
  const changeTickCandidates = [0, 50, -50, 100, -25, 25, -75, 200, -90, 400, 900, -10, 10, 20, -20, 30, -30, 5, -5, 15, -15, 40, -40, 75, 150, 300, 2, -2].map((p) => 1 + p / 100);
  const fmtLQTick = (v) => String(+v.toPrecision(2));
  const fmtChangeTick = (v) => fmtChange(v);

  // Axis range for a panel. Every central value (and start tick) is always inside it. A row's dots
  // may stretch it only so far beyond the row's central value (a bit more than the typical row's
  // 95% spread), so one or two very uncertain rows can't squash all the others. Dots beyond the
  // range are counted at the edge instead.
  function robustDomain(items) {
    // items: [{central, extra: [values that must be inside], summary}]
    const spreads = items.filter((it) => it.summary).map((it) => Math.log(it.summary.dots[N_DOTS - 1] / it.summary.dots[0]));
    const W = Math.max(1.25 * (d3.median(spreads) || 0), Math.log(1.5));
    const vals = [1];
    items.forEach((it) => {
      if (Number.isFinite(it.central)) vals.push(it.central);
      (it.extra || []).forEach((v) => { if (Number.isFinite(v)) vals.push(v); });
      if (it.summary && Number.isFinite(it.central)) {
        vals.push(Math.max(it.summary.dots[0], it.central * Math.exp(-W)));
        vals.push(Math.min(it.summary.dots[N_DOTS - 1], it.central * Math.exp(W)));
      }
    });
    let lo = d3.min(vals.filter((v) => v > 0)), hi = d3.max(vals);
    if (hi / lo < 1.3) { const m = Math.sqrt(hi * lo); lo = m / 1.15; hi = m * 1.15; }
    lo = Math.max(lo / 1.08, 0.004);
    hi = Math.min(hi * 1.08, 250);
    return [lo, hi];
  }

  // Lay out one row's dots: the biggest dot size (down to minD) whose columns fit the height;
  // if even minD doesn't fit, overlap the dots within each column.
  function layoutDots(xs, maxD, minD, availH) {
    for (let d = maxD; d >= minD - 1e-9; d -= 0.4) {
      const bins = stackDots(xs, d);
      const mc = d3.max(bins, (b) => b.items.length);
      if (mc * d <= availH) return { bins, d, step: d };
    }
    const bins = stackDots(xs, minD);
    const mc = d3.max(bins, (b) => b.items.length);
    return { bins, d: minD, step: (availH - minD) / Math.max(mc - 1, 1) };
  }

  // Shorten a label with an ellipsis to fit a width, using canvas text measurement
  const measureCtx = document.createElement('canvas').getContext('2d');
  function textWidth(text, font) {
    measureCtx.font = font;
    return measureCtx.measureText(text).width;
  }
  // Split text into at most maxLines lines that fit a width; the last line gets an ellipsis
  // if there's still too much
  function wrapText(text, maxWidth, font, maxLines) {
    const words = text.split(' ');
    const lines = [];
    let line = '';
    words.forEach((w) => {
      const tryLine = line ? line + ' ' + w : w;
      if (!line || textWidth(tryLine, font) <= maxWidth || lines.length === maxLines - 1) line = tryLine;
      else { lines.push(line); line = w; }
    });
    if (line) lines.push(line);
    return lines.map((l) => fitText(l, maxWidth, font));
  }
  function fitText(text, maxWidth, font) {
    measureCtx.font = font;
    if (measureCtx.measureText(text).width <= maxWidth) return text;
    let t = text;
    while (t.length > 1 && measureCtx.measureText(t + '…').width > maxWidth) t = t.slice(0, -1);
    return t.trimEnd() + '…';
  }


  // DRAWING----

  const chartEl = document.getElementById('chart');
  const tooltip = document.getElementById('tooltip');
  let current = null;   // last built rows, kept for re-drawing on resize
  let chartFont = 'sans-serif';   // the page font, read at each render

  function render(built) {
    current = built;
    const { rows, hasChange } = built;
    chartEl.textContent = '';
    const width = Math.max(chartEl.clientWidth, 300);
    const narrow = width < 720;
    const rowH = narrow ? 34 : 36;
    const emptyH = 21;   // rows with nothing to draw (hidden in the end year) are compact
    const dotD = narrow ? 5 : 6;
    const font = getComputedStyle(document.body).fontFamily;
    chartFont = font;
    const labelFont = `12.5px ${font}`;
    const titleFont = `600 12.5px ${font}`;
    const subFont = `11.5px ${font}`;
    const labelW = narrow ? Math.round(Math.min(140, width * 0.34)) : (state.view === 'industry' ? 150 : 236);
    const probW = narrow ? 56 : 62;   // room for a '2y' badge beside '>99%'
    const gap = narrow ? 10 : 16;

    // Panels: LQ and change, side by side when wide, one under the other when narrow
    const lqDomain = robustDomain(rows.map((r) => ({
      central: r.centralEnd, summary: r.lq,
      extra: hasChange && Number.isFinite(r.centralEnd) ? [r.centralStart] : []
    })));
    const chDomain = robustDomain(rows.map((r) => ({ central: r.changeCentral, summary: r.change })));

    const blocks = [];
    if (hasChange && !narrow) {
      const plotW = width - labelW - 2 * probW - 4 * gap;
      blocks.push([{ kind: 'lq', w: Math.round(plotW * 0.55) }, { kind: 'change', w: Math.round(plotW * 0.45) }]);
    } else {
      const plotW = width - labelW - probW - 2 * gap;
      blocks.push([{ kind: 'lq', w: plotW }]);
      if (hasChange) blocks.push([{ kind: 'change', w: plotW }]);
    }
    // The LQ panel always comes first, at the same place in every layout
    const lqX = labelW + gap;
    const lqW = blocks[0][0].w;
    const lqScale = d3.scaleLog().domain(lqDomain).range([dotD, lqW - dotD]).clamp(true);

    // Vertical layout: each group's header (when grouped), then its rows
    const grouped = built.grouped;
    const indent = grouped ? 10 : 0;
    const avgFont = `600 11.5px ${font}`;
    const rowYs = [], rowHs = [], heads = [];
    let yPos = 0;
    built.groups.forEach((g, gi) => {
      const pad = gi > 0 ? 8 : 0;
      if (grouped && g.kind === 'section') {
        // Section headers: the name, and the section's average LQ as a marker on the LQ axis
        // with its value beside it. One line if the name fits the label column and the value
        // fits on either side of the marker without reaching the name; otherwise the marker
        // and value go on a second line.
        const titleW = textWidth(g.title, titleFont);
        const head = { g, y: yPos, pad };
        if (Number.isFinite(g.avg)) {
          const mx = lqX + lqScale(g.avg);
          const lw = textWidth(g.avgLabel, avgFont);
          const rightOK = mx + 9 + lw <= lqX + lqW + probW;
          const leftOK = (minX) => mx - 9 - lw >= minX;
          head.oneLine = titleW <= labelW - 8 && (rightOK || leftOK(titleW + 16));
          head.side = rightOK ? 'right' : 'left';
        } else {
          head.oneLine = titleW <= labelW - 8;
        }
        head.h = pad + (head.oneLine ? 30 : 48);
        head.markY = pad + (head.oneLine ? 15 : 34);
        heads.push(head);
        yPos += head.h;
      } else if (grouped) {
        // Ranking headers: title and subtitle side by side if they fit; if not, the subtitle
        // goes underneath, wrapped onto a second line if it needs one (phones)
        const titleW = textWidth(g.title, titleFont);
        const oneLine = titleW + 14 + textWidth(g.sub, subFont) <= width - 8;
        const subLines = oneLine ? [g.sub] : wrapText(g.sub, width - 8, subFont, 2);
        const h = pad + (oneLine ? 30 : 30 + 14 * subLines.length);
        heads.push({ g, y: yPos, h, pad, oneLine, titleW, subLines });
        yPos += h;
      }
      g.rows.forEach((r) => {
        const h = Number.isFinite(r.centralEnd) ? rowH : emptyH;
        rowYs.push(yPos);
        rowHs.push(h);
        yPos += h;
      });
    });
    const bodyH = yPos + 4;

    const endLabel = windowLabel(state.to, state.avg);
    const startLabel = windowLabel(state.from, state.avg);

    blocks.forEach((panels) => {
      // x offsets for each panel's plot and probability column
      let x = labelW + gap;
      panels.forEach((p) => {
        p.x = x;
        p.scale = d3.scaleLog().domain(p.kind === 'lq' ? lqDomain : chDomain).range([dotD, p.w - dotD]).clamp(true);
        p.probX = x + p.w + gap + probW - 4;
        x = p.probX + 4 + gap;
        p.ticks = pickTicks(p.scale, p.kind === 'lq' ? lqTickCandidates : changeTickCandidates, narrow ? 34 : 40);
        p.fmt = p.kind === 'lq' ? fmtLQTick : fmtChangeTick;
      });

      const block = d3.select(chartEl).append('div').attr('class', 'block');
      const headH = 58;
      const head = block.append('div').attr('class', 'block-head')
        .append('svg').attr('width', width).attr('height', headH).attr('aria-hidden', 'true');

      head.append('text').attr('class', 'col-title').attr('x', 0).attr('y', 14)
        .text(state.view === 'industry' ? 'Region' : 'Industry');

      panels.forEach((p) => {
        const title = p.kind === 'lq'
          ? (state.avg === 1 ? `LQ in ${endLabel}` : `LQ, ${endLabel} average`)
          : `Change in LQ, ${startLabel} to ${endLabel}`;
        const sub = p.kind === 'lq' ? 'Each dot is 1 of 20 equally likely outcomes' : 'Blue: rose. Orange: fell';
        head.append('text').attr('class', 'col-title').attr('x', p.x).attr('y', 14).text(fitText(title, p.w, `600 12.5px ${font}`));
        head.append('text').attr('class', 'col-sub').attr('x', p.x).attr('y', 29).text(fitText(sub, p.w, `11.5px ${font}`));
        const pt = head.append('text').attr('class', 'col-title').attr('x', p.probX).attr('y', 14).attr('text-anchor', 'end');
        pt.append('tspan').attr('x', p.probX).text('Chance');
        pt.append('tspan').attr('x', p.probX).attr('dy', 14).attr('class', 'col-title').text(p.kind === 'lq' ? 'above 1' : 'it rose');
        p.ticks.forEach((t) => {
          head.append('text').attr('class', 'axis-label').attr('x', p.x + p.scale(t)).attr('y', headH - 6)
            .attr('text-anchor', 'middle').text(p.fmt(t));
        });
      });

      const svg = block.append('svg').attr('width', width).attr('height', bodyH + (rows.length > 14 ? 18 : 0))
        .attr('role', 'img')
        .attr('aria-label', document.getElementById('chart-title').textContent + '. Use the table below for the numbers.');

      // Gridlines and reference lines, under the rows
      panels.forEach((p) => {
        const g = svg.append('g').attr('transform', `translate(${p.x},0)`);
        p.ticks.forEach((t) => {
          g.append('line').attr('class', t === 1 ? 'refline' : 'gridline')
            .attr('x1', p.scale(t)).attr('x2', p.scale(t)).attr('y1', 0).attr('y2', bodyH);
        });
        if (!p.ticks.includes(1)) {
          g.append('line').attr('class', 'refline').attr('x1', p.scale(1)).attr('x2', p.scale(1)).attr('y1', 0).attr('y2', bodyH);
        }
        if (rows.length > 14) {
          p.ticks.forEach((t) => {
            svg.append('text').attr('class', 'axis-label').attr('x', p.x + p.scale(t)).attr('y', bodyH + 13)
              .attr('text-anchor', 'middle').text(p.fmt(t));
          });
        }
      });

      // Group headers: a shaded band over the gridlines, with a gap above all but the first
      heads.forEach((h) => {
        const hg = svg.append('g').attr('class', 'group-head').attr('transform', `translate(0,${h.y})`);
        hg.append('rect').attr('class', 'group-bg').attr('x', -4).attr('y', 0).attr('width', width + 4).attr('height', h.h);
        hg.append('rect').attr('class', 'group-band').attr('x', -4).attr('y', h.pad).attr('width', width + 4).attr('height', h.h - h.pad).attr('rx', 4);
        hg.append('text').attr('class', 'group-title').attr('x', 2).attr('y', h.pad + 19)
          .text(fitText(h.g.title, (h.g.kind === 'section' && h.oneLine ? labelW - 6 : width - 6), titleFont));
        if (h.g.kind === 'section') {
          // The section's average LQ, on the LQ axis, labelled on whichever side has room
          const p = panels.find((q) => q.kind === 'lq');
          if (p && Number.isFinite(h.g.avg)) {
            const x = p.x + p.scale(h.g.avg);
            const s = 5;
            hg.append('path').attr('class', 'section-avg')
              .attr('d', `M${x},${h.markY - s}L${x + s},${h.markY}L${x},${h.markY + s}L${x - s},${h.markY}Z`);
            const right = h.side === 'right';
            hg.append('text').attr('class', 'section-avg-label')
              .attr('x', right ? x + 9 : x - 9).attr('y', h.markY + 4).attr('text-anchor', right ? 'start' : 'end')
              .text(h.g.avgLabel);
          }
          return;
        }
        h.subLines.forEach((line, k) => {
          hg.append('text').attr('class', 'group-sub')
            .attr('x', h.oneLine ? h.titleW + 16 : 2).attr('y', h.pad + (h.oneLine ? 19 : 34 + 14 * k))
            .text(line);
        });
      });

      const rowG = svg.selectAll('g.row').data(rows).join('g')
        .attr('class', 'row')
        .attr('transform', (d, i) => `translate(0,${rowYs[i]})`)
        .attr('tabindex', 0)
        .attr('aria-label', (d) => rowAria(d, hasChange));

      rowG.append('rect').attr('class', 'row-bg').attr('x', -4).attr('y', 0).attr('width', width + 4)
        .attr('height', (d, i) => rowHs[i]).attr('rx', 4);

      // In the region view the row is the industry, so its † and * go on the row; in the
      // industry views they go on the title or the group header
      rowG.append('text')
        .attr('class', (d) => 'row-label' + (Number.isFinite(d.centralEnd) ? '' : ' muted'))
        .attr('x', indent).attr('y', (d, i) => rowHs[i] / 2 + 4)
        .text((d) => fitText(d.label + (state.view === 'region' && d.ukMissing ? ' †' : '') + (d.sector.partial && state.view === 'region' ? ' *' : ''),
          labelW - 4 - indent, labelFont));

      panels.forEach((p) => {
        rowG.each(function (d, i) {
          drawPanelRow(d3.select(this), d, p, rowHs[i], dotD, hasChange);
        });
      });

      rowG.on('pointerenter pointermove', (ev, d) => showTip(ev, d, hasChange))
        .on('pointerleave', hideTip)
        .on('focus', function (ev, d) {
          const box = this.getBoundingClientRect();
          showTip({ clientX: box.left + labelW + 40, clientY: box.bottom }, d, hasChange);
        })
        .on('blur', hideTip);
    });
  }

  function drawPanelRow(g, d, p, rowH, dotD, hasChange) {
    const isLQ = p.kind === 'lq';
    const summary = isLQ ? d.lq : d.change;
    const central = isLQ ? d.centralEnd : d.changeCentral;
    const pg = g.append('g').attr('transform', `translate(${p.x},0)`);
    const baseY = state.bars ? rowH - 9 : rowH - 3;
    const availH = baseY - 3;
    let offRight = 0;

    if (summary) {
      // Dots beyond the axis are counted at its edge rather than piled up there
      const [lo, hi] = p.scale.domain();
      const inside = summary.dots.filter((v) => v >= lo && v <= hi);
      const offLeft = summary.dots.filter((v) => v < lo).length;
      offRight = summary.dots.filter((v) => v > hi).length;
      const { bins, d: dd, step } = layoutDots(inside.map((v) => p.scale(v)), dotD, 2.6, availH);
      bins.forEach((b) => {
        b.items.forEach((i, j) => {
          const v = inside[i];
          pg.append('circle')
            .attr('class', 'dot ' + (v > 1 ? 'higher' : 'lower'))
            .attr('stroke-width', dd < 4 ? 0.5 : 0.9)
            .attr('cx', b.cx).attr('cy', baseY - dd / 2 - j * step).attr('r', dd / 2);
        });
      });
      if (offLeft) pg.append('text').attr('class', 'off-scale').attr('x', -2).attr('y', baseY - 1).attr('text-anchor', 'end').text(`◂${offLeft}`);
      if (offRight) pg.append('text').attr('class', 'off-scale').attr('x', p.w + 2).attr('y', baseY - 1).attr('text-anchor', 'start').text(`${offRight}▸`);
      if (state.bars) {
        const y = rowH - 4;
        pg.append('line').attr('class', 'bar-thin').attr('x1', p.scale(summary.q025)).attr('x2', p.scale(summary.q975)).attr('y1', y).attr('y2', y);
        pg.append('line').attr('class', 'bar-thick').attr('x1', p.scale(summary.q16)).attr('x2', p.scale(summary.q84)).attr('y1', y).attr('y2', y);
        pg.append('circle').attr('class', 'bar-point').attr('cx', p.scale(central)).attr('cy', y).attr('r', 3);
      }
      g.append('text').attr('class', 'prob').attr('x', p.probX).attr('y', rowH / 2 + 4).attr('text-anchor', 'end')
        .text(fmtProb(summary.pAbove));
    } else if (Number.isFinite(central)) {
      // Published value but no SE: show the central value only
      pg.append('circle').attr('class', 'central-only').attr('cx', p.scale(central)).attr('cy', rowH / 2).attr('r', 3.5);
      pg.append('text').attr('class', 'row-note').attr('x', p.scale(central) + 9).attr('y', rowH / 2 + 4)
        .text('no SE published: published value only');
    } else {
      // Nothing to draw: say why (for a change, which end is missing)
      let note = d.noteEnd;
      if (!isLQ) {
        note = !Number.isFinite(d.centralEnd)
          ? `${windowLabel(state.to, state.avg)}: ${d.noteEnd}`
          : `${windowLabel(state.from, state.avg)}: ${d.noteStart}`;
      }
      pg.append('text').attr('class', 'row-note').attr('x', 4).attr('y', rowH / 2 + 4)
        .text(fitText(note, p.w - 8, `italic 11.5px ${getComputedStyle(document.body).fontFamily}`));
    }

    // Where the LQ started, as a tick on the LQ panel
    if (isLQ && hasChange && Number.isFinite(d.centralStart) && Number.isFinite(d.centralEnd)) {
      const x = p.scale(d.centralStart);
      pg.append('line').attr('class', 'start-tick').attr('x1', x).attr('x2', x).attr('y1', rowH - 13).attr('y2', rowH - 1);
    }

    // A '2y' badge, just left of the panel's percentage, when its window (or for a change,
    // either window) used two years rather than three. If that would run into the count of dots
    // beyond the axis (narrow screens), it sits above the percentage instead.
    const twoYear = isLQ ? !!d.usedEnd : !!(d.usedEnd || d.usedStart);
    if (twoYear && Number.isFinite(central)) {
      const probW = summary ? textWidth(fmtProb(summary.pAbove), `12.5px ${chartFont}`) + 5 : 0;
      const bw = badgeWidth('2y');
      // Dots stop half a dot short of the panel's edge, so the badge may start right at it
      const clearX = p.x + p.w + (offRight ? textWidth(`${offRight}▸`, `10.5px ${chartFont}`) + 6 : 0);
      if (p.probX - probW - bw >= clearX) drawBadge(g, p.probX - probW, rowH / 2, '2y');
      else drawBadge(g, p.probX, 6, '2y');
    }
  }

  // A small outlined badge whose right edge is at xRight, centred on cy
  const badgeWidth = (text) => textWidth(text, `600 10px ${chartFont}`) + 8;
  function drawBadge(g, xRight, cy, text) {
    const bw = badgeWidth(text);
    const bg = g.append('g').attr('class', 'badge');
    bg.append('rect').attr('x', xRight - bw).attr('y', cy - 7).attr('width', bw).attr('height', 14).attr('rx', 3);
    bg.append('text').attr('x', xRight - bw / 2).attr('y', cy + 3.5).attr('text-anchor', 'middle').text(text);
  }


  // TOOLTIP----

  function tipRow(parent, label, value) {
    const row = document.createElement('div');
    row.className = 'tt-row';
    const a = document.createElement('span');
    a.textContent = label;
    const b = document.createElement('span');
    b.textContent = value;
    row.append(a, b);
    parent.append(row);
  }

  function showTip(ev, d, hasChange) {
    tooltip.textContent = '';
    const title = document.createElement('div');
    title.className = 'tt-title';
    title.textContent = `${d.region.name} · ${d.sector.short} (${state.level === 'division' ? 'SIC ' : 'section '}${d.sector.code})`;
    tooltip.append(title);
    const endL = windowLabel(state.to, state.avg);
    const startL = windowLabel(state.from, state.avg);
    if (Number.isFinite(d.centralEnd)) {
      tipRow(tooltip, `aGVA ${endL}${state.avg === 3 ? ' (average)' : ''}`, fmtMoney(d.valueEnd) + (d.cov != null ? ` (CoV ${Math.round(100 * d.cov)}%)` : ''));
      tipRow(tooltip, `LQ ${endL}${state.exl ? ', vs UK excl. London' : ''}`, fmtLQ(d.centralEnd));
      if (state.exl && Number.isFinite(d.centralEndUK)) tipRow(tooltip, `LQ ${endL}, vs whole UK`, fmtLQ(d.centralEndUK));
      if (d.lq) {
        tipRow(tooltip, '95% range', `${fmtLQ(d.lq.q025)} to ${fmtLQ(d.lq.q975)}`);
        tipRow(tooltip, 'Chance above 1', fmtProb(d.lq.pAbove));
      }
    } else {
      const n = document.createElement('div');
      n.className = 'tt-note';
      n.textContent = `${endL}: ${d.noteEnd}`;
      tooltip.append(n);
    }
    if (hasChange) {
      const sep = document.createElement('div');
      sep.className = 'tt-sep';
      tooltip.append(sep);
      if (Number.isFinite(d.centralStart)) tipRow(tooltip, `LQ ${startL}`, fmtLQ(d.centralStart));
      else {
        const n = document.createElement('div');
        n.className = 'tt-note';
        n.textContent = `${startL}: ${d.noteStart}`;
        tooltip.append(n);
      }
      if (Number.isFinite(d.changeCentral)) tipRow(tooltip, `Change, ${startL} to ${endL}`, fmtChange(d.changeCentral));
      if (d.change) {
        tipRow(tooltip, '95% range', `${fmtChange(d.change.q025)} to ${fmtChange(d.change.q975)}`);
        tipRow(tooltip, 'Chance it rose', fmtProb(d.change.pAbove));
      }
    }
    const notes = [];
    if (d.usedEnd) notes.push(`${endL} uses ${d.usedEnd.join(' and ')} only: ${skippedText(state.level, d.c, current.endYears, d.usedEnd)}.`);
    if (hasChange && d.usedStart) notes.push(`${startL} uses ${d.usedStart.join(' and ')} only: ${skippedText(state.level, d.c, current.startYears, d.usedStart)}.`);
    if (d.flagEnd === FLAG.nose || d.flagStart === FLAG.nose) notes.push('No SE published for this cell, so only the published value is shown.');
    if (d.ukMissing) notes.push(`UK value not published for this industry in a year shown; its LQs use the visible ${state.exl ? 'non-London ' : ''}regions only, so may be too high.`);
    if (d.sector.partial) notes.push('The ABS covers only part of this industry.');
    if (includesProv(state.to, state.avg) || (hasChange && includesProv(state.from, state.avg))) notes.push(`${PROV} is provisional and will be revised.`);
    notes.forEach((t) => {
      const n = document.createElement('div');
      n.className = 'tt-note';
      n.textContent = t;
      tooltip.append(n);
    });

    tooltip.classList.add('show');
    const pad = 14;
    const tw = tooltip.offsetWidth, th = tooltip.offsetHeight;
    let x = ev.clientX + pad, y = ev.clientY + pad;
    if (x + tw > window.innerWidth - 8) x = ev.clientX - tw - pad;
    if (y + th > window.innerHeight - 8) y = ev.clientY - th - pad;
    tooltip.style.left = Math.max(8, x) + 'px';
    tooltip.style.top = Math.max(8, y) + 'px';
  }
  function hideTip() { tooltip.classList.remove('show'); }
  document.addEventListener('pointerdown', (ev) => { if (!ev.target.closest('.row')) hideTip(); });

  function rowAria(d, hasChange) {
    const endL = windowLabel(state.to, state.avg);
    let t = rankMode() ? `${d.sector.short}, ${d.region.name}: ` : `${d.label}: `;
    if (d.lq) t += `LQ ${endL} ${fmtLQ(d.centralEnd)}, 95% range ${fmtLQ(d.lq.q025)} to ${fmtLQ(d.lq.q975)}, chance above 1 ${fmtProb(d.lq.pAbove)}.`;
    else if (Number.isFinite(d.centralEnd)) t += `LQ ${endL} ${fmtLQ(d.centralEnd)}, no SE published.`;
    else t += d.noteEnd + '.';
    if (hasChange && d.change) t += ` Change ${fmtChange(d.changeCentral)}, chance it rose ${fmtProb(d.change.pAbove)}.`;
    if (d.usedEnd) t += ` ${endL} uses ${d.usedEnd.join(' and ')} only.`;
    if (hasChange && d.usedStart) t += ` ${windowLabel(state.from, state.avg)} uses ${d.usedStart.join(' and ')} only.`;
    return t;
  }


  // TABLE VIEW----

  function renderTable(built) {
    const { rows, hasChange } = built;
    const endL = windowLabel(state.to, state.avg);
    const startL = windowLabel(state.from, state.avg);
    const table = document.createElement('table');
    const head = [state.view === 'industry' ? 'Region' : 'Industry', `LQ ${endL}`, '95% range', 'Chance above 1'];
    if (hasChange) head.push(`LQ ${startL}`, 'Change', '95% range', 'Chance it rose');
    if (state.exl) head.push(`LQ ${endL}, vs whole UK`);
    head.push('Note');
    const thead = table.createTHead().insertRow();
    head.forEach((h) => { const th = document.createElement('th'); th.textContent = h; thead.append(th); });
    const tbody = table.createTBody();
    rows.forEach((d, i) => {
      if (built.grouped && (i === 0 || rows[i - 1].group !== d.group)) {
        const th = document.createElement('th');
        th.colSpan = head.length;
        th.scope = 'colgroup';
        th.className = 'group-row';
        th.textContent = `${d.group.title}: ${d.group.sub}`;
        tbody.insertRow().append(th);
      }
      const tr = tbody.insertRow();
      const cells = [d.label, fmtLQ(d.centralEnd), d.lq ? `${fmtLQ(d.lq.q025)} to ${fmtLQ(d.lq.q975)}` : '', d.lq ? fmtProb(d.lq.pAbove) : ''];
      if (hasChange) {
        cells.push(fmtLQ(d.centralStart), fmtChange(d.changeCentral),
          d.change ? `${fmtChange(d.change.q025)} to ${fmtChange(d.change.q975)}` : '', d.change ? fmtProb(d.change.pAbove) : '');
      }
      if (state.exl) cells.push(Number.isFinite(d.centralEndUK) ? fmtLQ(d.centralEndUK) : '');
      const notes = [];
      if (!Number.isFinite(d.centralEnd)) notes.push(`${endL}: ${d.noteEnd}`);
      if (hasChange && !Number.isFinite(d.centralStart)) notes.push(`${startL}: ${d.noteStart}`);
      if (d.usedEnd) notes.push(`${endL}: ${d.usedEnd.join(' and ')} only`);
      if (hasChange && d.usedStart) notes.push(`${startL}: ${d.usedStart.join(' and ')} only`);
      if (d.flagEnd === FLAG.nose || d.flagStart === FLAG.nose) notes.push('No SE published');
      if (d.ukMissing) notes.push('UK value not published');
      cells.push(notes.join('; '));
      cells.forEach((v) => { tr.insertCell().textContent = v; });
    });
    const wrap = document.getElementById('table');
    wrap.textContent = '';
    wrap.append(table);
  }


  // LEGEND, TITLES AND NOTES----

  function legendKey(parent, svgMarkup, text) {
    const key = document.createElement('span');
    key.className = 'key';
    const ns = 'http://www.w3.org/2000/svg';
    const svg = document.createElementNS(ns, 'svg');
    svg.setAttribute('width', svgMarkup.w);
    svg.setAttribute('height', 12);
    svgMarkup.draw(svg, ns);
    const t = document.createElement('span');
    t.textContent = text;
    key.append(svg, t);
    parent.append(key);
  }
  function el(ns, name, attrs) {
    const e = document.createElementNS(ns, name);
    Object.entries(attrs).forEach(([k, v]) => e.setAttribute(k, v));
    return e;
  }

  function renderLegend(hasChange, offScale, sectionAvg, twoYear) {
    const lg = document.getElementById('legend');
    lg.textContent = '';
    const dots = (cls) => ({ w: 26, draw: (svg, ns) => [4, 13, 22].forEach((cx) => svg.append(el(ns, 'circle', { cx, cy: 6, r: 3, class: 'dot ' + cls }))) });
    legendKey(lg, dots('higher'), hasChange ? 'LQ above 1, or rose' : 'LQ above 1');
    legendKey(lg, dots('lower'), hasChange ? 'LQ below 1, or fell' : 'LQ below 1');
    if (hasChange) {
      legendKey(lg, { w: 8, draw: (svg, ns) => svg.append(el(ns, 'line', { x1: 4, x2: 4, y1: 0, y2: 12, class: 'start-tick' })) },
        `LQ in ${windowLabel(state.from, state.avg)}`);
    }
    if (state.bars) {
      legendKey(lg, { w: 30, draw: (svg, ns) => { svg.append(el(ns, 'line', { x1: 2, x2: 28, y1: 6, y2: 6, class: 'bar-thin' })); svg.append(el(ns, 'line', { x1: 9, x2: 21, y1: 6, y2: 6, class: 'bar-thick' })); } },
        'thick: ±1 SE; thin: 95% range');
      legendKey(lg, { w: 10, draw: (svg, ns) => svg.append(el(ns, 'circle', { cx: 5, cy: 6, r: 3, class: 'bar-point' })) }, 'published values');
    }
    if (sectionAvg) {
      legendKey(lg, { w: 12, draw: (svg, ns) => svg.append(el(ns, 'path', { d: 'M6,1L11,6L6,11L1,6Z', class: 'section-avg' })) },
        `section average LQ (its divisions, weighted by ${state.exl ? 'rest-of-UK' : 'UK'} aGVA)`);
    }
    const base = state.exl ? 'the UK excluding London' : 'the UK';
    legendKey(lg, { w: 14, draw: (svg, ns) => svg.append(el(ns, 'line', { x1: 7, x2: 7, y1: 0, y2: 12, class: 'refline' })) },
      hasChange ? 'LQ = 1 / no change' : `LQ = 1, same as ${base}`);
    if (offScale) {
      legendKey(lg, { w: 18, draw: (svg, ns) => { const t = el(ns, 'text', { x: 0, y: 10, class: 'off-scale' }); t.textContent = '3\u25b8'; svg.append(t); } },
        'dots beyond the axis (very uncertain rows)');
    }
    if (twoYear) {
      legendKey(lg, { w: 20, draw: (svg, ns) => {
        const g = el(ns, 'g', { class: 'badge' });
        g.append(el(ns, 'rect', { x: 0.5, y: -0.5, width: 19, height: 13, rx: 3 }));
        const t = el(ns, 'text', { x: 10, y: 9.5, 'text-anchor': 'middle' });
        t.textContent = '2y';
        g.append(t);
        svg.append(g);
      } }, 'uses 2 of the 3 years (the third is missing for that cell)');
    }
  }

  function renderTitles(built) {
    const lvlWord = state.level === 'division' ? 'divisions' : 'sections';
    const t = document.getElementById('chart-title');
    const sub = document.getElementById('chart-sub');
    const yearsText = built.hasChange
      ? `${windowLabel(state.from, state.avg)} and ${windowLabel(state.to, state.avg)}`
      : windowLabel(state.to, state.avg);
    const avgText = (state.avg === 3 ? (state.flex ? ', 3-year averages (2 years where one is missing)' : ', 3-year averages') : '') +
      (state.exl ? ', compared with the UK excluding London' : '');
    if (rankMode()) {
      t.textContent = RANKS[state.sector].title(state.n) + ' (SIC divisions)';
      sub.textContent = `LQ by region, aGVA, ${yearsText}${avgText}. Ranked on ${windowLabel(state.to, state.avg)}`;
    } else if (state.view === 'industry') {
      const sec = sectorsOf(state.level).find((x) => x.code === state.sector);
      t.textContent = `${sec.name} (${state.level === 'division' ? 'SIC ' : 'section '}${sec.code})`;
      sub.textContent = `LQ by region, aGVA, ${yearsText}${avgText}`;
    } else {
      t.textContent = regionName(state.region);
      sub.textContent = `LQ by industry (${sectorsOf(state.level).length} ${lvlWord}), aGVA, ${yearsText}${avgText}`;
    }
  }

  function addNote(parent, strong, text) {
    const n = document.createElement('div');
    n.className = 'note';
    if (strong) { const s = document.createElement('strong'); s.textContent = strong + ' '; n.append(s); }
    n.append(document.createTextNode(text));
    parent.append(n);
  }

  function revisionText() {
    const rev = META.revisions.filter((r) => r.level === state.level).sort((a, b) => b.year - a.year)[0];
    const unit = state.level === 'division' ? 'division' : 'section';
    return `ONS revises the latest year in the next edition. When ${rev.year} was revised, the median region × ${unit} value moved by ${rev.median_abs_pct}%, and one in ten moved by more than ${rev.p90_abs_pct}%.`;
  }

  // Notes on the current view sit in a fold, closed by default; its summary line lists them in
  // a few words each, so the key caveats are visible without opening it
  function renderNotes(built) {
    const list = [];
    const add = (short, strong, text) => list.push({ short, strong, text });
    const provEnd = includesProv(state.to, state.avg);
    const provStart = built.hasChange && includesProv(state.from, state.avg);
    if (provEnd || provStart) add(`${PROV} is provisional`, `${PROV} is provisional.`, revisionText() + ' The LQs and changes shown for it will move too.');
    if (state.exl) add('London left out', 'London left out.', londonText(built));
    if (movedFromLondon) {
      add(`showing ${regionName(state.region)}`, null, `London isn’t in the comparison when it’s left out, so the view moved to ${regionName(state.region)}.`);
      movedFromLondon = false;
    }
    if (!built.hasChange) add('no change shown', null, 'From and To are the same year, so there is no change to show. Move one of the sliders to compare two years.');
    if (built.ranking) add('how the ranking works', 'Ranking.', rankingText(built));
    const ukRows = built.rows.filter((r) => r.ukMissing);
    const single = state.view === 'industry' && !built.ranking;
    const visibleTotal = state.exl ? 'visible non-London regions’ total' : 'visible regions’ total';
    if (single && ukRows.length) {
      add('UK value missing', null, `The UK value for this industry isn’t published for a year shown, so its LQs use the ${visibleTotal} and may be too high.`);
    } else if (ukRows.length) {
      add('† UK value missing', '†', `UK value not published for that industry in a year shown, so its LQ uses the ${visibleTotal} and may be too high.`);
    }
    if (!single && built.rows.some((r) => r.sector.partial)) {
      add('* partial coverage', '*', 'The ABS covers only part of this industry.');
    }
    const twoYear = built.rows.filter((r) => r.usedEnd || r.usedStart).length;
    if (twoYear) {
      add('2y: 2-year averages', '2y', `${twoYear} ${twoYear === 1 ? 'row uses' : 'rows use'} two years of a 3-year window, because the third is hidden for that cell${state.exl ? ' (or its rest-of-UK total isn’t known)' : ''}. They're marked with a 2y badge by the percentage, on the LQ panel if its window used two years and on the change panel if either window did. Their LQs are for those two years’ combined values, so they’re a little less certain, and not quite the same period as the other rows. Hover a row to see which years. “Each point is: 3-year average” uses only cells with all three years.`);
    }
    if (single && sectorsOf(state.level).find((x) => x.code === state.sector).partial) {
      add('partial coverage', null, 'The ABS covers only part of this industry.');
    }

    const fold = document.getElementById('notes-fold');
    const notes = document.getElementById('notes');
    notes.textContent = '';
    fold.hidden = !list.length;
    document.getElementById('notes-count').textContent = `Notes on this view (${list.length}):`;
    document.getElementById('notes-list').textContent = list.map((n) => n.short).join(' · ');
    list.forEach((n) => addNote(notes, n.strong, n.text));
  }

  function londonText(built) {
    // Divisions where some region's LQ is left out because the rest-of-UK total isn't known
    const nS = sectorsOf(state.level).length;
    const unknown = sectorsOf(state.level).filter((_, j) => REGIONS.some((_, r) => r !== LONDON &&
      [built.wEnd, built.wStart].some((w) => w && w.flag[r * nS + j] === FLAG.nobase)));
    const what = 'LQs compare each region with the UK excluding London: the other 11 regions’ industry totals and all-industry total. London makes up about a quarter of ABS output, so it shifts every other region’s LQs, most in industries concentrated in London (up) or largely absent from it (down).';
    const lost = unknown.length
      ? ` ${unknown.length} ${unknown.length === 1 ? 'division is' : 'divisions are'} left out of a window shown, because London and another region are both hidden ${state.avg === 1 ? 'in that year' : state.flex ? 'in two or more of its years' : 'in one or more of its years'}, so the rest-of-UK total isn’t known: ${unknown.map(sectorLabel).join(', ')}.` +
        (state.avg === 3 && !state.flex ? ' “Each point is: 3-year, or 2 if one’s missing” gets some of these back.' : '')
      : '';
    return what + lost + ' Hover a row for its LQ against the whole UK.';
  }

  function rankingText(built) {
    const rk = RANKS[state.sector];
    const endL = windowLabel(state.to, state.avg);
    const how = rk.measure === 'conc'
      ? `Divisions are ranked by how much their LQs differ between regions in ${endL}: the standard deviation of log LQ, so an LQ of 2 and one of 0.5 count as equally far from 1.`
      : `Divisions are ranked by how wide their regions’ 95% ranges are in ${endL}: the average, across regions, of the top of the range over the bottom (on a log scale). Cells with no published SE don’t count.`;
    const ex = built.ranking.excluded;
    const exText = ex.length
      ? ` ${ex.length} of ${sectorsOf(state.level).length} divisions are left out because fewer than ${MIN_REGIONS} regions have ${rk.measure === 'conc' ? 'an LQ' : 'a range'}: ${ex.map((e) => sectorLabel(e.sector)).join(', ')}.`
      : '';
    const order = state.sort === 'order' ? 'in region order' : state.sort === 'change' && built.hasChange ? 'by change, biggest rise first' : 'by LQ, highest first';
    return how + exText + ` Within each division, regions are sorted ${order}.`;
  }


  // CONTROLS----

  const placeSelect = document.getElementById('place-select');
  const fromInput = document.getElementById('from-year');
  const toInput = document.getElementById('to-year');
  const fromOut = document.getElementById('from-out');
  const toOut = document.getElementById('to-out');
  const statusEl = document.getElementById('status');

  function fillPlaceSelect() {
    placeSelect.textContent = '';
    document.getElementById('place-label').textContent = state.view === 'industry' ? 'Industry' : 'Region';
    if (state.view === 'region') {
      REGIONS.forEach((r, i) => {
        const left = state.exl && i === LONDON;
        const opt = new Option(r.name + (left ? ' (left out)' : ''), r.code, false, r.code === state.region);
        opt.disabled = left;
        placeSelect.append(opt);
      });
      return;
    }
    const sectors = sectorsOf(state.level);
    if (state.level === 'section') {
      sectors.forEach((s) => placeSelect.append(new Option(`${s.code} ${s.name}`, s.code, false, s.code === state.sector)));
      return;
    }
    // Rankings first, then the divisions by section
    const rg = document.createElement('optgroup');
    rg.label = 'Rank divisions (shows several)';
    Object.entries(RANKS).forEach(([key, rk]) => rg.append(new Option(rk.option, key, false, key === state.sector)));
    placeSelect.append(rg);
    d3.groups(sectors, (s) => s.section).forEach(([section, secs]) => {
      const og = document.createElement('optgroup');
      og.label = `${section} ${sectionNames[section]}`;
      secs.forEach((s) => og.append(new Option(`${s.code} ${s.short}`, s.code, false, s.code === state.sector)));
      placeSelect.append(og);
    });
  }

  // Sort options depend on the view: grouping by section is only for one region's divisions
  function fillSortSelect() {
    const sel = document.getElementById('sort-select');
    sel.textContent = '';
    const opts = [];
    if (canGroup(state)) opts.push(['section', 'Section, then LQ (highest first in each)']);
    opts.push(['lq', 'LQ, highest first'], ['change', 'Change, biggest rise first'],
      ['order', state.view === 'industry' ? 'Region order' : 'SIC order']);
    opts.forEach(([v, text]) => sel.append(new Option(text, v, false, v === state.sort)));
    document.getElementById('sort-label').textContent = rankMode() ? 'Sort regions by' : 'Sort by';
  }

  function syncRankControls() {
    document.getElementById('n-control').hidden = !rankMode();
    document.getElementById('n-select').value = String(state.n);
  }

  function syncControls() {
    document.getElementById('view-' + state.view).checked = true;
    document.getElementById('level-' + state.level).checked = true;
    document.getElementById(state.avg === 1 ? 'avg-1' : state.flex ? 'avg-3f' : 'avg-3').checked = true;
    document.getElementById(state.exl ? 'base-exl' : 'base-uk').checked = true;
    document.getElementById('bars-check').checked = state.bars;
    fillSortSelect();
    syncRankControls();
    document.getElementById('rho-select').value = String(state.rho);
    const minYear = FIRST + state.avg - 1;
    [fromInput, toInput].forEach((inp) => { inp.min = minYear; inp.max = LAST; });
    fromInput.value = state.from;
    toInput.value = state.to;
    updateYearOutputs();
    fillPlaceSelect();
  }

  function updateYearOutputs() {
    const lab = (y) => windowLabel(y, state.avg) + (includesProv(y, state.avg) ? ' (prov.)' : '');
    fromOut.textContent = lab(Number(fromInput.value));
    toOut.textContent = lab(Number(toInput.value));
  }

  let pending = null;
  function update(delay) {
    validate(state);
    history.replaceState(null, '', urlFor(state));
    document.getElementById('permalink').href = urlFor(state);
    clearTimeout(pending);
    statusEl.textContent = `Drawing ${d3.format(',')(N_DRAWS)} joint samples…`;
    pending = setTimeout(() => {
      const t0 = performance.now();
      const built = buildRows(state);
      const ms = performance.now() - t0;
      renderTitles(built);
      renderNotes(built);
      render(built);
      renderLegend(built.hasChange, !!chartEl.querySelector('.off-scale'), built.grouped && built.groups[0].kind === 'section',
        !!chartEl.querySelector('.badge'));
      renderTable(built);
      statusEl.textContent = `${d3.format(',')(N_DRAWS)} joint draws of every region × industry value (${(ms / 1000).toFixed(2)} s)`;
    }, delay == null ? 20 : delay);
  }

  function onRadio(name, fn) {
    document.querySelectorAll(`input[name="${name}"]`).forEach((inp) => inp.addEventListener('change', () => { if (inp.checked) fn(inp.value); }));
  }

  // A sort that was the old view's default becomes the new view's default
  function changeView(view, level) {
    const wasDefault = state.sort === defaultSort(state);
    state.view = view;
    state.level = level;
    if (wasDefault) state.sort = defaultSort(state);
  }

  onRadio('view', (v) => { changeView(v, state.level); validate(state); syncControls(); update(); });
  onRadio('level', (v) => {
    if (v === state.level) return;
    if (v === 'section') {
      lastDivision = state.sector;
      if (!isRank(state.sector)) lastRealDivision = state.sector;
      state.sector = sectionOf(lastRealDivision);
    } else {
      // Back to divisions: restore the last choice (a division or a ranking) if the section
      // hasn't changed since, otherwise the section's first division
      state.sector = sectionOf(lastRealDivision) === state.sector
        ? lastDivision
        : sectorsOf('division').find((s) => s.section === state.sector).code;
    }
    changeView(state.view, v);
    validate(state);
    syncControls();
    update();
  });
  // '1': one year; '3': 3-year average; '3f': 3-year, or 2 years where a cell can't use the third
  onRadio('avg', (v) => {
    const avg = v === '1' ? 1 : 3;
    // From the earliest 3-year window (2012-14) to one year: start at its first year, 2012
    if (state.avg === 3 && avg === 1 && state.from === FIRST + 2) state.from = FIRST;
    state.avg = avg;
    state.flex = v === '3f';
    validate(state);
    syncControls();
    update();
  });
  onRadio('base', (v) => {
    state.exl = v === 'exl';
    validate(state);
    syncControls();
    update();
  });
  placeSelect.addEventListener('change', () => {
    if (state.view === 'industry') {
      state.sector = placeSelect.value;
      if (state.level === 'division' && !isRank(state.sector)) lastRealDivision = state.sector;
    } else state.region = placeSelect.value;
    fillSortSelect();
    syncRankControls();
    update();
  });
  document.getElementById('n-select').addEventListener('change', (e) => { state.n = Number(e.target.value); update(0); });
  // Sliders: labels follow the thumb at once; drawing waits until it pauses
  function onSlider(inp, which) {
    inp.addEventListener('input', () => {
      let v = Number(inp.value);
      if (which === 'from' && v > state.to) { state.to = v; toInput.value = v; }
      if (which === 'to' && v < state.from) { state.from = v; fromInput.value = v; }
      state[which] = v;
      updateYearOutputs();
      update(180);
    });
  }
  onSlider(fromInput, 'from');
  onSlider(toInput, 'to');
  document.getElementById('bars-check').addEventListener('change', (e) => { state.bars = e.target.checked; update(0); });
  document.getElementById('sort-select').addEventListener('change', (e) => { state.sort = e.target.value; update(0); });
  document.getElementById('rho-select').addEventListener('change', (e) => { state.rho = Number(e.target.value); update(); });

  let resizeTimer = null;
  window.addEventListener('resize', () => {
    clearTimeout(resizeTimer);
    resizeTimer = setTimeout(() => { if (current) render(current); }, 120);
  });


  // STATIC TEXT----

  document.getElementById('method-source').textContent =
    `${META.source}. Variable: ${META.variable_label}, in current prices. ${REGIONS.length} ITL1 regions, ${FIRST} to ${LAST}; standard errors are published from ${FIRST}. Data built ${META.built}.`;
  const revs = META.revisions.filter((r) => r.level === 'division').sort((a, b) => a.year - b.year);
  document.getElementById('method-revisions').textContent =
    `${PROV} is provisional. In the last two editions, when the latest year was revised, the median region × division value moved by ` +
    revs.map((r) => `${r.median_abs_pct}% (${r.year})`).join(' and ') +
    '. One in ten moved by more than ' + revs.map((r) => `${r.p90_abs_pct}%`).join(' and ') +
    '. ' + revs.map((r) => `${Math.round(100 * r.share_over_1se)}%`).join(' and ') +
    ' moved by more than their standard error. Revisions are uncertainty the dots don’t show.';

  syncControls();
  update(0);
})();
