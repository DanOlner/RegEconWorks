// Joint Monte Carlo draws for location quotients (LQs), from the inputs written by
// code/ABS_viewer_dataprep.R (window.LQ_INPUTS). The same calculation as lq_window_draws() in
// code/ABS_viewer_functions.R; code/ABS_viewer_lq_check.R compares the two.
//
// - Every unit is drawn log-normal and mean-centred: x = v * exp(sigma * e - sigma^2 / 2), with
//   sigma = sqrt(log(1 + CoV^2)). Units are the region x sector cells, an 'other' unit per region
//   (what the region total has beyond its visible cells) and a 'hidden' unit per sector (what the
//   UK value has beyond the visible regions). Units with no SE, or a value that isn't positive,
//   are held fixed.
// - e_t = a z_t + b z_(t-1) links consecutive years with correlation rho (MA(1)); rho = 0 makes
//   years independent. Each year's z comes from its own seed, so a year's draws are the same
//   whichever other year it's compared with.
// - A window is one year or several (a 3-year average). The LQ of a window uses the sums over its
//   years: (sum x_rs / sum T_r) / (sum S_s / sum G), the LQ of the average values.
// - Comparisons (above 1, rose or fell) are made inside each draw and counted.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.LQSim = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  // Cell flags. 0 to 5 come from the data; 6 to 8 are set here.
  // - unstable: an LQ can't be drawn sensibly. The UK sector total gets near zero in some draws
  //   (negative cells can almost cancel out the rest), so the LQ swings wildly or changes sign.
  // - nobase: with a region left out, the sector's total for the rest of the UK isn't known. It's
  //   the UK total minus the left-out region, or the sum of the other regions; when the left-out
  //   region and another region are both hidden, neither works.
  // - excluded: a cell of the left-out region.
  const FLAG = { ok: 0, c: 1, low: 2, x: 3, neg: 4, nose: 5, unstable: 6, nobase: 7, excluded: 8 };
  const isHidden = (f) => f === FLAG.c || f === FLAG.low || f === FLAG.x;

  // Seeded uniform PRNG (mulberry32): fast, and plenty for Monte Carlo display
  function mulberry32(seed) {
    let a = seed >>> 0;
    return function () {
      a = (a + 0x6D2B79F5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  // FNV-1a hash of a string, as a seed
  function hashString(s) {
    let h = 2166136261 >>> 0;
    for (let i = 0; i < s.length; i++) {
      h ^= s.charCodeAt(i);
      h = Math.imul(h, 16777619);
    }
    return h >>> 0;
  }

  // n standard normals (Box-Muller)
  function normals(seed, n) {
    const out = new Float32Array(n);
    const rand = mulberry32(seed);
    for (let i = 0; i < n; i += 2) {
      const u = Math.max(rand(), 1e-12);
      const v = rand();
      const m = Math.sqrt(-2 * Math.log(u));
      out[i] = m * Math.cos(2 * Math.PI * v);
      if (i + 1 < n) out[i + 1] = m * Math.sin(2 * Math.PI * v);
    }
    return out;
  }

  // MA(1) weights: e_t = a z_t + b z_(t-1) has unit variance and lag-1 correlation rho (max 0.5)
  function ma1Weights(rho) {
    if (rho === 0) return [1, 0];
    if (Math.abs(rho) > 0.5) throw new Error('rho must be within [-0.5, 0.5]');
    const a2 = (1 + Math.sqrt(1 - 4 * rho * rho)) / 2;
    return [Math.sqrt(a2), rho / Math.sqrt(a2)];
  }

  function sigmaOf(v, se) {
    if (v == null || se == null || !(v > 0) || !(se > 0)) return 0;
    return Math.sqrt(Math.log1p((se / v) * (se / v)));
  }

  // One SIC level of the inputs, ready to draw from
  function Level(name, data, nRegions) {
    this.name = name;
    this.sectors = data.sectors;
    this.nR = nRegions;
    this.nS = data.sectors.length;
    this.nCells = this.nR * this.nS;
    this.nUnits = this.nCells + this.nR + this.nS;
    this.years = {};
    for (const [year, y] of Object.entries(data.years)) {
      const v = new Float64Array(this.nUnits);
      const sg = new Float64Array(this.nUnits);
      for (let c = 0; c < this.nCells; c++) {
        v[c] = y.v[c] == null ? 0 : y.v[c];
        sg[c] = y.v[c] == null ? 0 : sigmaOf(y.v[c], y.se[c]);
      }
      for (let r = 0; r < this.nR; r++) {
        v[this.nCells + r] = y.ov[r];
        sg[this.nCells + r] = sigmaOf(y.ov[r], y.ose[r]);
      }
      for (let s = 0; s < this.nS; s++) {
        v[this.nCells + this.nR + s] = y.hv[s];
        sg[this.nCells + this.nR + s] = sigmaOf(y.hv[s], y.hse[s]);
      }
      this.years[year] = { v, sg, flag: y.f, ukMissing: y.huk };
    }
  }

  // Draws for one year: every cell, each region's all-industry total and each sector's total
  // (the totals the LQs compare with), with the year's published values. zFor(t) gives year t's
  // normals; a and b are the MA(1) weights.
  //
  // ex (a region index, or -1) leaves that region out: LQs compare with the rest of the UK. Its
  // cells leave the sector totals (they stay in its own region total, which isn't used). A
  // sector's total is then the UK total minus the left-out region's cell, so hidden cells
  // elsewhere stay in it. Where the left-out region is hidden too, its value is the sector's whole
  // hidden remainder if no other region is hidden, so that comes out; if another region is hidden
  // as well, the rest-of-UK total isn't known that year (noBase).
  Level.prototype.yearDraws = function (t, N, a, b, ex, zFor) {
    const nR = this.nR, nS = this.nS, nC = this.nCells;
    const y = this.years[t];
    if (!y) throw new Error('No data for year ' + t);
    const X = new Float64Array(nC * N), T = new Float64Array(nR * N), S = new Float64Array(nS * N);
    const x0 = new Float64Array(nC), T0 = new Float64Array(nR), S0 = new Float64Array(nS);
    const noBase = new Uint8Array(nS);
    // A sector's hidden remainder goes into its total unless it is (or includes) the left-out
    // region's hidden cell
    const keepHidden = new Uint8Array(nS).fill(1);
    if (ex >= 0) {
      for (let s = 0; s < nS; s++) {
        if (!isHidden(y.flag[ex * nS + s])) continue;
        keepHidden[s] = 0;
        // A missing UK value means the remainder is zero and the total is the visible regions
        if (y.ukMissing[s]) continue;
        for (let r = 0; r < nR; r++) {
          if (r !== ex && isHidden(y.flag[r * nS + s])) { noBase[s] = 1; break; }
        }
      }
    }
    const zt = zFor(t);
    const zp = b !== 0 ? zFor(t - 1) : null;
    for (let u = 0; u < this.nUnits; u++) {
      const v = y.v[u], sg = y.sg[u];
      let r = -1, s = -1, inS = true;   // the sums this unit adds to
      if (u < nC) {
        r = Math.floor(u / nS); s = u % nS;
        inS = r !== ex;
        x0[u] = v; T0[r] += v;
        if (inS) S0[s] += v;
      } else if (u < nC + nR) {
        r = u - nC;
        T0[r] += v;
      } else {
        s = u - nC - nR;
        if (!keepHidden[s]) continue;
        S0[s] += v;
      }
      if (v === 0) continue;
      const base = u * N, m = -sg * sg / 2;
      const xo = u < nC ? u * N : -1, to = r >= 0 ? r * N : -1, so = s >= 0 && inS ? s * N : -1;
      for (let k = 0; k < N; k++) {
        let x = v;
        if (sg !== 0) {
          const e = zp ? a * zt[base + k] + b * zp[base + k] : zt[base + k];
          x = v * Math.exp(sg * e + m);
        }
        if (xo >= 0) X[xo + k] = x;
        if (to >= 0) T[to + k] += x;
        if (so >= 0) S[so + k] += x;
      }
    }
    return { X, T, S, x0, T0, S0, flag: y.flag, noBase, ukMissing: y.ukMissing };
  };

  const popcount = (m) => { let n = 0; while (m) { n += m & 1; m >>= 1; } return n; };

  // Draws for a window of years. Returns central LQs and LQ draws (cells x draws, NaN where
  // there's no LQ), a flag per cell, which years each cell used, and whether each sector's UK
  // value was missing in any year. value is each cell's sum over the years it used; sectorTotal
  // each sector's total over the window (for weights).
  //
  // A window's LQ uses sums over its years: (sum x_rs / sum T_r) / (sum S_s / sum G), the LQ of
  // the average values. A cell can use a year if it's visible that year and its sector's total is
  // known. minYears (default: all of them) is how many years a cell needs. With fewer than all,
  // a cell that can't use a year sums the years it can, in all four parts of the ratio, so it's
  // the LQ of those years' combined values.
  //
  // exclude (a region index, optional) leaves that region out; see yearDraws. nDraws = 0 gives
  // central LQs only, quickly.
  Level.prototype.windowDraws = function (years, nDraws, rho, exclude, minYears) {
    const N = nDraws, nR = this.nR, nS = this.nS, nC = this.nCells, nY = years.length;
    const ex = exclude == null || exclude < 0 ? -1 : exclude;
    const minY = minYears == null ? nY : Math.min(minYears, nY);
    const [a, b] = ma1Weights(rho);
    const zCache = {};
    const zFor = (t) => {
      if (!zCache[t]) zCache[t] = normals(hashString(this.name + '|' + t), this.nUnits * N);
      return zCache[t];
    };
    const ys = years.map((t) => this.yearDraws(t, N, a, b, ex, zFor));

    // Which years each cell can use, as a bit mask over the window's years
    const used = new Uint8Array(nC);
    const ukMissing = new Uint8Array(nS), noBase = new Uint8Array(nS);
    ys.forEach((y, i) => {
      for (let s = 0; s < nS; s++) {
        if (y.ukMissing[s]) ukMissing[s] = 1;
        if (y.noBase[s]) noBase[s] = 1;
      }
      for (let c = 0; c < nC; c++) if (!isHidden(y.flag[c]) && !y.noBase[c % nS]) used[c] |= 1 << i;
    });

    // Totals over a set of years, worked out once per set: region totals, sector totals, the
    // all-industry total (every region but the left-out one), and which sectors' totals aren't
    // clearly positive in every draw (negative cells can almost cancel out the rest, so the LQ
    // swings wildly or changes sign)
    const totals = {};
    const totalsFor = (mask) => {
      if (totals[mask]) return totals[mask];
      const T = new Float64Array(nR * N), S = new Float64Array(nS * N), G = new Float64Array(N);
      const T0 = new Float64Array(nR), S0 = new Float64Array(nS);
      ys.forEach((y, i) => {
        if (!(mask & (1 << i))) return;
        for (let j = 0; j < nR * N; j++) T[j] += y.T[j];
        for (let j = 0; j < nS * N; j++) S[j] += y.S[j];
        for (let r = 0; r < nR; r++) T0[r] += y.T0[r];
        for (let s = 0; s < nS; s++) S0[s] += y.S0[s];
      });
      let G0 = 0;
      for (let r = 0; r < nR; r++) {
        if (r === ex) continue;
        G0 += T0[r];
        for (let k = 0; k < N; k++) G[k] += T[r * N + k];
      }
      const unstable = new Uint8Array(nS);
      for (let s = 0; s < nS; s++) {
        if (!(S0[s] > 0)) { unstable[s] = 1; continue; }
        for (let k = 0; k < N; k++) if (!(S[s * N + k] > 0)) { unstable[s] = 1; break; }
      }
      return (totals[mask] = { T, S, G, T0, S0, G0, unstable });
    };

    const lq = new Float32Array(nC * N);
    const central = new Float64Array(nC).fill(NaN);
    const flag = new Int8Array(nC);
    const value = new Float64Array(nC);
    const Xc = new Float64Array(N);
    for (let c = 0; c < nC; c++) {
      const r = Math.floor(c / nS), s = c % nS, mask = used[c];
      lq.fill(NaN, c * N, (c + 1) * N);
      let x0 = 0, nose = false, hiddenFlag = -1;
      ys.forEach((y, i) => {
        const f = y.flag[c];
        if (isHidden(f) && hiddenFlag < 0) hiddenFlag = f;
        if (!(mask & (1 << i))) return;
        x0 += y.x0[c];
        if (f === FLAG.nose) nose = true;
      });
      value[c] = x0;
      const tot = totalsFor(mask);
      if (r === ex) flag[c] = FLAG.excluded;
      else if (popcount(mask) < minY) flag[c] = hiddenFlag >= 0 ? hiddenFlag : FLAG.nobase;
      else if (!(x0 > 0)) flag[c] = FLAG.neg;
      else if (tot.unstable[s]) flag[c] = FLAG.unstable;
      else flag[c] = nose ? FLAG.nose : FLAG.ok;
      if (flag[c] !== FLAG.ok && flag[c] !== FLAG.nose) continue;
      central[c] = (x0 / tot.T0[r]) / (tot.S0[s] / tot.G0);
      if (!N) continue;
      Xc.fill(0);
      ys.forEach((y, i) => {
        if (!(mask & (1 << i))) return;
        for (let k = 0; k < N; k++) Xc[k] += y.X[c * N + k];
      });
      const to = r * N, so = s * N;
      let bad = false;
      for (let k = 0; k < N; k++) {
        const val = (Xc[k] / tot.T[to + k]) / (tot.S[so + k] / tot.G[k]);
        lq[c * N + k] = val;
        if (!(val > 0) || !Number.isFinite(val)) bad = true;
      }
      if (bad) {
        flag[c] = FLAG.unstable;
        central[c] = NaN;
        lq.fill(NaN, c * N, (c + 1) * N);
      }
    }
    const full = (1 << nY) - 1;
    return {
      years: years.slice(), N, exclude: ex, minYears: minY, central, lq, flag, used, ukMissing, noBase,
      value, sectorTotal: totalsFor(full).S0
    };
  };

  // Type 7 quantile (R's default) of a sorted array
  function quantileSorted(s, p) {
    const h = (s.length - 1) * p, lo = Math.floor(h), hi = Math.min(lo + 1, s.length - 1);
    return s[lo] + (h - lo) * (s[hi] - s[lo]);
  }

  // Summary of one set of draws: nDots equally likely values (quantiles at (i + 0.5) / nDots),
  // the 2.5/16/50/84/97.5% points, and the share above 1
  function summarise(draws, nDots) {
    nDots = nDots || 20;
    const s = Float64Array.from(draws).sort();
    let above = 0;
    for (let i = 0; i < s.length; i++) if (s[i] > 1) above++;
    const dots = [];
    for (let i = 0; i < nDots; i++) dots.push(quantileSorted(s, (i + 0.5) / nDots));
    return {
      dots,
      q025: quantileSorted(s, 0.025), q16: quantileSorted(s, 0.16), q50: quantileSorted(s, 0.5),
      q84: quantileSorted(s, 0.84), q975: quantileSorted(s, 0.975),
      pAbove: above / s.length
    };
  }

  // One cell's draws from a window result (a view, not a copy)
  function cellDraws(win, c) {
    return win.lq.subarray(c * win.N, (c + 1) * win.N);
  }

  // Ratio of two windows' draws for one cell: LQ in the end window over LQ in the start window
  function ratioDraws(winEnd, winStart, c) {
    const N = winEnd.N, e = cellDraws(winEnd, c), s = cellDraws(winStart, c);
    const out = new Float64Array(N);
    for (let k = 0; k < N; k++) out[k] = e[k] / s[k];
    return out;
  }

  return { FLAG, Level, summarise, cellDraws, ratioDraws, ma1Weights, normals, hashString, popcount };
});
