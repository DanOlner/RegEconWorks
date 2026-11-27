// Runs the LQ viewer's browser calculation (viewers/shared/lq_sim.js) in node, for
// code/ABS_viewer_lq_check.R to compare against the R version. Not used by the page.
//
// Usage: node code/ABS_viewer_lq_check.js '<json list of configs>'
// Each config: {level, end: [years], start: [years] or null, n, rho, exclude: ITL code or null,
// min_years: years a cell needs in a window, or null for all of them}
// Prints, per config, one row per cell: central LQ, P(LQ > 1), 2.5/50/97.5% points, and for a
// change, the same for the ratio end / start. Also prints the time each config took.
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..', 'docs', 'chunks', 'uncertainty_from_the_ABS', 'viewers');
const LQSim = require(path.join(root, 'shared', 'lq_sim.js'));
const src = fs.readFileSync(path.join(root, 'data', 'lq_inputs_aGVA.js'), 'utf8');
const inputs = JSON.parse(src.slice(src.indexOf('{'), src.lastIndexOf('}') + 1));

const configs = JSON.parse(process.argv[2]);
const nR = inputs.meta.regions.length;
const levels = {};
const out = [];

for (const cfg of configs) {
  if (!levels[cfg.level]) levels[cfg.level] = new LQSim.Level(cfg.level, inputs.levels[cfg.level], nR);
  const L = levels[cfg.level];
  const ex = cfg.exclude ? inputs.meta.regions.findIndex((r) => r.code === cfg.exclude) : -1;
  if (cfg.exclude && ex < 0) throw new Error('Unknown region ' + cfg.exclude);
  const t0 = process.hrtime.bigint();
  const minY = cfg.min_years == null ? undefined : cfg.min_years;
  const winEnd = L.windowDraws(cfg.end, cfg.n, cfg.rho, ex, minY);
  const winStart = cfg.start ? L.windowDraws(cfg.start, cfg.n, cfg.rho, ex, minY) : null;
  const rows = [];
  for (let c = 0; c < L.nCells; c++) {
    const r = Math.floor(c / L.nS), s = c % L.nS;
    const row = {
      ITL_code: inputs.meta.regions[r].code, SIC_code: L.sectors[s].code,
      central: Number.isFinite(winEnd.central[c]) ? winEnd.central[c] : null, flag: winEnd.flag[c],
      years_used: LQSim.popcount(winEnd.used[c])
    };
    if (Number.isFinite(winEnd.central[c])) {
      const sm = LQSim.summarise(LQSim.cellDraws(winEnd, c));
      Object.assign(row, { p_above1: sm.pAbove, q025: sm.q025, q50: sm.q50, q975: sm.q975 });
      if (winStart && Number.isFinite(winStart.central[c])) {
        const ch = LQSim.summarise(LQSim.ratioDraws(winEnd, winStart, c));
        Object.assign(row, {
          change_central: winEnd.central[c] / winStart.central[c],
          p_rose: ch.pAbove, change_q025: ch.q025, change_q50: ch.q50, change_q975: ch.q975
        });
      }
    }
    rows.push(row);
  }
  const ms = Number(process.hrtime.bigint() - t0) / 1e6;
  out.push({ config: cfg, ms, rows });
}
process.stdout.write(JSON.stringify(out));
