# Data

*Rewritten by Claude Code (Claude Fable 5.2) on 27 November 2026. The earlier version described a template file that was never here.*

Two kinds of file live here.

## Files made by the older chunks' scripts

These sit at the top of the folder. Each is written by a script in `code/`, from ONS data published under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).

| File | Written by | What |
|:---|:---|:---|
| `abs_gva_se_combo.csv` | `code/ABS_error_rates.R` | ABS approximate GVA with standard errors, region by two-digit industry, from the 2023 edition |
| `itl1_cp_withestimatederrorratefromABS.csv`, `itl1_cv_withestimatederrorratefromABS.csv` | `code/ABS_error_rates.R` | Regional GVA by industry, in current prices and chained volumes, with ABS error rates attached |
| `regxind_siclookup.csv` | `code/ABS_error_rates.R` | Industry groups used by the regional accounts |
| `slopes_mc_raw_draws.csv`, `slopes_ols_vs_mc_combined.csv` | `code/ABS_error_rates.R` | Growth slopes from simulated draws |
| `abs_itl1_long.csv` | `code/ABS_direct_dataprep.R` | All four ABS variables with standard errors, 2008 to 2024, from the 2024 edition |
| `abs_itl1_aGVA_legacyshape.csv` | `code/ABS_direct_dataprep.R` | ABS approximate GVA in the column layout the older functions expect |
| `abs_itl1_revisions.csv` | `code/ABS_direct_dataprep.R` | Revisions between ABS editions |

## Downloads kept by chunks built as steps

`data/<chunk>/` holds the files a step chunk downloads, where a copy can be kept in the repo. The step that fetches a file decides, from two tests: its licence lets a copy be passed on, and it is within GitHub's limit of 100 MiB for one file. The step's record, in `docs/chunks/<chunk>/steps/<id>/record.json`, holds each file's link, the date it was fetched, its licence and its md5.

Downloads that can't be kept go to the gitignored `local/<chunk>/raw/`, and the record says why.

To ask about any file: `Rscript code/shared/can_commit.R <licence> <file>`. Run it with nothing after it to list the licences it knows.

## Not here

Restricted data, such as anything from the ONS Secure Research Service or under a safeguarded licence, must not be committed. Say what the data is, where it can be got and what approvals it needs.
