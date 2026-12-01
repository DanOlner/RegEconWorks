# 1 December 2026: DOI explainer in the README

*Written by Claude Code (Claude Opus 5.5).*

## Done

- Added "DOIs and Zenodo" under "How to Cite" in `README.md`. It covers concept versus version DOIs, that a DOI covers the whole repo rather than one chunk, and what the release workflow does. It describes how the setup is meant to work.

## Found: the repo's DOIs belong to another Zenodo record

Checked on 1 December 2026 by resolving each DOI at doi.org and on the Zenodo API.

- `10.5281/zenodo.18818237` is in the README badge (added by hand in `29bdf2d`, "Concept DOI added") and in `chunks.yml` for `uncertainty_in_regionalGVA`. It's the concept DOI of someone else's dataset, "Islamic Civilization Atlas Dataset: Bosworth's Islamic Dynasties Database". Its latest version is record 18824469.
- `10.5281/zenodo.18876673` is in `CITATION.cff` and `.zenodo.json`, written by the release workflow for v0.1.1 (`6fd5a90`). It was v4.5.1 of that same dataset and was deleted on 1 April 2026 as a duplicate. It now returns a tombstone (HTTP 410).
- The likely cause: `scripts/update-citation-metadata.sh` searches all of Zenodo with `q=github.com/<repo>&sort=mostrecent&size=1` and takes the newest hit. That's a loose free-text search, so it can return any recent record. The badge DOI looks like it was copied from the page the workflow's DOI led to, since it's that record's concept DOI.
- `.zenodo.json` now has a `doi` field. Zenodo's deposit metadata reads `doi` as a DOI already assigned elsewhere. I expect the next release to be refused, or not to get a new DOI, while it's there. Not tested.
- Not checked: whether Zenodo archived v0.1.1 at all, or what its real DOIs are. That needs Dan's Zenodo account (the GitHub page in Zenodo's account settings lists each release it received).
- Smaller: `CITATION.cff` has the title "RegionalEconomicTools", and `.zenodo.json` has "RegEconWorks".

## To do (Dan's call)

- Put the real concept DOI in the badge and fix `chunks.yml`. That entry should probably hold v0.1.1's version DOI, per the README's advice to cite chunks by version.
- Remove `doi` from `.zenodo.json`, and correct `doi` in `CITATION.cff`.
- Change the updater so that it finds the record for this release, not the newest search hit. For example, it could list the concept record's versions on the Zenodo API and match the release tag. Or it could stop writing a version DOI and keep the concept DOI in `CITATION.cff`.
