# RegEconWorks
<!-- ALL-CONTRIBUTORS-BADGE:START - Do not remove or modify this section -->
[![All Contributors](https://img.shields.io/badge/all_contributors-1-orange.svg?style=flat-square)](#contributors-)
<!-- ALL-CONTRIBUTORS-BADGE:END -->

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.18818237.svg)](https://doi.org/10.5281/zenodo.18818237)

**RegEconWorks** is a **modular research repository** (prototype) focused on thinking through some key regional economic ideas for UK regional policy.

- **Modular research repo?** Yup - the idea is to produce smaller, self-contained **chunks** of work (e.g. [this](https://danolner.github.io/RegEconWorks/chunks/uncertainty_in_regionalGVA/), written in the [](docs/chunks/) folder) that are *smaller than pre-prints* (those are [meant to be](https://www.ntu.ac.uk/media/documents/library/preprints_faq.pdf) "a complete (full draft version) manuscript shared with a public audience without peer review"). The idea: increase the granularity of open feedback opportunities, but have something chunky enough to have its own DOI, so there's a permanent record.
- **Err. Why?** To try and increase the odds of conversations/work across institutional boundaries, while keeping it reproducible, iterative and able to acknowledge contributions from *any source*. (See the [feedback doc here](FEEDBACK.md) for ways to input - any feedback, however big or small, will end up below in the contributor list). Hopefully it can grow into other, larger work (including academic papers if that's useful), but chunks don't need to.

A couple of other goals:

- Make explicit where LLM output has been used in words and code. That includes back-and-forths with any LLM being used for the project locally (see the [](llm_convos/) folder).
- Make sure everyone who contributes (inside and outside academia) is acknowledged.


## What's in this repo?

What's here so far, and the roadmap for things to add (which will update and change as the direction of travel changes).

- [ ] Paper 1: Why introducing uncertainty into regional GVA is a good thing and what it means for industrial policy.
  - [x] Chunk 1: Applying Annual Business Survey uncertainty data to regional GVA and looking at the results; asking some questions about implications; discussing a top Lost Boys scene that helps with type I / II errors. Online draft [here](https://danolner.github.io/RegEconWorks/chunks/uncertainty_in_regionalGVA/), made in [this folder](docs/chunks/).
  - [ ] Chunk 2 (not started): What chunk 1 - trying to separate economic signal and noise - might imply for regional decionmaking. Chunk 1 discusses this a bit in its closing section.

## Other national-accounts related chunks that may be useful:

- [ ] Public sector output: understanding the potential impact of lack of actual productivity measures on regional output
- [ ] Imputed rent: necessary for comparative national accounts, what effect on measures of regional output? (It's left out of some productivity measures but not all).
- [ ] Tradeable vs foundational, how to think about difference given the above (also ties to other work on intermediate region trade flows).
- [ ] Wild deflators: what changes in telecomes does to regional productivity, implications.
- [ ] Reflections on national accounts: can we have both worlds, top down accounting certainty and bottom-up data uncertainty?


## Layout

*This section, "Building the site" and "Packages" were drafted by Claude Code (Claude Fable 5.2) on 27 November 2026.*

| Folder | What's in it |
|---|---|
| `docs/chunks/<chunk>/` | Each chunk's reports, plans and output CSVs. GitHub Pages serves `docs/`, and a chunk's `index.html` is its front page. |
| `code/<chunk>/` | Each chunk's code, run from the repo root. The two oldest chunks' scripts sit loose in `code/`. |
| `code/shared/` | The step helper and the step-through page builder, for chunks built as small checkable steps. See [code/shared/README.md](code/shared/README.md). |
| `data/` | Files made by the older chunks' scripts, and `data/<chunk>/` for downloads a step chunk can keep in the repo. See [data/README.md](data/README.md). |
| `local/` | Gitignored: downloads that can't be committed, caches and anything large. The scripts rebuild it. |
| `llm_convos/` | Exported Claude Code conversations. Only those switched on in its `.gitignore` are published. |
| `llm_output/` | Notes and plans drafted by Claude Code. `build_log/` has dated logs of work that isn't part of one chunk. |
| `scripts/` | The site build, the citation updater and the conversation export tools |
| `chunks.yml` | Index of chunks: status, DOI, dependencies, feedback |
| `papers/`, `posts/`, `human_journal/` | A paper template, nothing yet, and Dan's journal |

## Building the site

Nothing is built on GitHub. Report pages are rendered on the machine they're written on and committed, and GitHub Pages serves `docs/` from `master` about a minute after a push.

```sh
bash scripts/build-site.sh                  # rebuild the landing page, docs/index.html
bash scripts/build-site.sh <chunk> ...      # build those chunks' pages, then the landing page
bash scripts/build-site.sh --check          # stop with an error if the landing page is out of date
bash scripts/build-site.sh --serve          # serve docs/ at http://localhost:8000
```

One workflow is left: after each GitHub release, [update-citation-on-release.yml](.github/workflows/update-citation-on-release.yml) writes the version, date and DOI into `CITATION.cff` and `.zenodo.json`, once Zenodo has minted the DOI. Pull after a release.

## Packages

The versions installed on 27 November 2026, with R 4.5.1 and Quarto 1.8.26. There's no renv lockfile.

| Package | Version | Used by |
|---|---|---|
| tidyverse | 2.0.0 | Every chunk except the step helper |
| readxl | 1.4.5 | ONS spreadsheets, in most chunks |
| scales | 1.4.0 | Figures, in most chunks |
| patchwork | 1.3.2 | Figures: the two ABS chunks, gva_vintages, wage_profit_shares |
| knitr | 1.50 | Reports |
| sf | 1.0.21 | gva_vintages, imd_uncertainty, wage_profit_shares |
| jsonlite | 2.0.0 | The step helper, the LQ page's data, gva_vintages |
| yaml | 2.3.10 | The step helper: reading `steps.yml` |
| readr | 2.1.5 | The step helper: CSV files |
| ggplot2 | 4.0.0 | The step helper, when a step saves a figure |
| ggdist | 3.3.3 | The ABS chunk's viewer options |
| farver, mgcv, MASS, distributional | 2.1.2, 1.9.3, 7.3.65, 0.5.0 | The ABS chunk's viewer functions |
| zoo, nomisr, furrr | 1.8.14, 0.4.7, 0.3.1 | The loose scripts in `code/` |
| arrow | 22.0.0.1 | gva_vintages |
| igraph, xml2, rvest, httr2, fixest | 2.2.1, 1.4.0, 1.0.5, 1.2.1, 0.14.2 | gva_vintages code |
| leaflet, htmlwidgets | 2.2.3, 1.6.4 | gva_vintages reports |
| csranks, matrixStats, data.table, dplyr | 1.3.0, 1.5.0, 1.17.8, 1.2.1 | imd_uncertainty |
| ggrepel | 0.9.6 | wage_profit_shares report |

The LQ page's check (`code/ABS_viewer_lq_check.R`) also needs node (v26.3.0 here).

## How to Cite

If you use this software or analysis, please cite it via the DOI above or see the [CITATION.cff](CITATION.cff) file.

### DOIs and Zenodo

*Drafted by Claude Code (Claude Opus 5.5) on 1 December 2026.*

[Zenodo](https://zenodo.org) is the archive behind the DOIs. It's linked to this GitHub repo, so when a GitHub release is published, Zenodo stores a zip of the whole repo at that release's tag and gives it a DOI. The copy is kept even if the repo later changes or goes. Zenodo takes the title, authors, licence and keywords from [.zenodo.json](.zenodo.json), and uses that file instead of `CITATION.cff` when both are present. GitHub's "Cite this repository" button reads `CITATION.cff`.

There are two kinds of DOI:

- **The concept DOI** is for the project as a whole. It stays the same across releases and always leads to the newest one. It's the DOI in the badge at the top. Use it to point at the project in general.
- **A version DOI** is for one release. Each release gets its own, and it always leads to that release's files. Use it when you cite a result, so readers find the text and code you read, not a later version.

Each release's Zenodo page lists the other versions and gives the concept DOI.

A DOI covers the whole folder, not one chunk. A release archives every chunk as it stands then: the code, the rendered pages in `docs/`, and what's committed in `data/`. Gitignored files, such as the downloads in `local/`, aren't archived, and the scripts fetch them again. At present a chunk has no DOI of its own. To cite a chunk, use the version DOI of a release that holds it. `chunks.yml` records which DOI covers each chunk. A chunk that changes after a release isn't archived until the next release.

After a release, [update-citation-on-release.yml](.github/workflows/update-citation-on-release.yml) waits for Zenodo to mint the version DOI, then writes it, with the version and date, into `CITATION.cff` and `.zenodo.json`. That commit comes after the tag, so a release's archive doesn't contain its own DOI. The DOI in `CITATION.cff` on `master` is the latest release's.


## How to Give Feedback

See the [feedback doc here](FEEDBACK.md) for ways to input/comment - any feedback, however big or small, will end up below in the contributor list.

## Related links

- **Blog**: [coveredinbees.org](https://coveredinbees.org/)
- **Exobrain**: [exobrain.coveredinbees.org](https://exobrain.coveredinbees.org/)
- **Working papers**: See [papers/](papers/) folder - none completed

## Licence

- **Code**: [MIT](LICENSE)
- **Text/narrative**: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
- **Data**: See [data/README.md](data/README.md) for data-specific terms


## LLM

*This is a human/LLM smush. Initial draft by Claude Code, additions by me. See [blame here](https://github.com/DanOlner/RegEconWorks/blame/master/README.md) for who did what (Claude Code made the file, I edited).*

## Contributors

Via the [All Contributors bot](https://allcontributors.org) and manual addition to the list for people without github accounts.
<!-- ALL-CONTRIBUTORS-LIST:START - Do not remove or modify this section -->
<!-- prettier-ignore-start -->
<!-- markdownlint-disable -->
<table>
  <tbody>
    <tr>
      <td align="center" valign="top" width="14.28%"><a href="http://danolner.net"><img src="https://avatars.githubusercontent.com/u/5830743?v=4?s=100" width="100px;" alt="Dan Olner"/><br /><sub><b>Dan Olner</b></sub></a><br /><a href="#design-DanOlner" title="Design">🎨</a> <a href="https://github.com/DanOlner/RegEconWorks/commits?author=DanOlner" title="Code">💻</a></td>
    </tr>
  </tbody>
</table>

<!-- markdownlint-restore -->
<!-- prettier-ignore-end -->

<!-- ALL-CONTRIBUTORS-LIST:END -->

<!-- ALL-CONTRIBUTORS-LIST:START - Do not remove or modify this section -->
<!-- prettier-ignore-start -->
<!-- markdownlint-disable -->

<!-- markdownlint-restore -->
<!-- prettier-ignore-end -->

<!-- ALL-CONTRIBUTORS-LIST:END -->