#!/usr/bin/env bash
# build-site.sh — build the site in docs/ on this machine, so nothing has to be built on GitHub.
# Written by Claude Code (Claude Fable 5.2) for Dan Olner, 27 November 2026.
# Plan: llm_output/steps_system_and_abs_lq_plan.md, section 7.
#
# Run from the repo root:
#   bash scripts/build-site.sh                  rebuild the landing page, docs/index.html
#   bash scripts/build-site.sh <chunk> ...      build those chunks' pages, then the landing page
#   bash scripts/build-site.sh --check          stop with an error if the landing page is out of date
#   bash scripts/build-site.sh --serve [port]   serve docs/ at http://localhost:8000, as GitHub Pages will
#
# Building a chunk:
#   - a chunk built as steps (it has code/<chunk>/steps.yml) runs code/<chunk>/00_run_all.R, which runs
#     its steps in order and renders its pages;
#   - any other chunk has each .qmd in docs/chunks/<chunk>/ rendered. Its own code is not rerun.
#
# GitHub Pages serves docs/ from the master branch about a minute after a push. That is the only
# thing left to wait for. The release workflow (.github/workflows/update-citation-on-release.yml)
# still commits the version, date and DOI after a release, so pull once after each release.

set -euo pipefail

if [ ! -d docs ] || [ ! -f scripts/generate-index.sh ]; then
  echo "Run this from the repo root: bash scripts/build-site.sh" >&2
  exit 1
fi

case "${1:-}" in
  --check)
    tmp="$(mktemp)"
    trap 'rm -f "$tmp"' EXIT
    bash scripts/generate-index.sh "$tmp" > /dev/null
    if diff -q "$tmp" docs/index.html > /dev/null; then
      echo "The landing page is up to date."
      exit 0
    fi
    echo "The landing page, docs/index.html, is out of date. Run: bash scripts/build-site.sh" >&2
    exit 1
    ;;
  --serve)
    port="${2:-8000}"
    echo "Serving docs/ at http://localhost:${port}/ (Ctrl-C to stop)"
    exec python3 -m http.server "$port" --directory docs
    ;;
  --help|-h)
    sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  --*)
    echo "Unknown option: $1. Try: bash scripts/build-site.sh --help" >&2
    exit 1
    ;;
esac

for chunk in "$@"; do
  if [ ! -d "docs/chunks/$chunk" ]; then
    echo "No such chunk: docs/chunks/$chunk" >&2
    exit 1
  fi
  if [ -f "code/$chunk/steps.yml" ] && [ -f "code/$chunk/00_run_all.R" ]; then
    echo "== $chunk: running its steps and rendering its pages"
    Rscript "code/$chunk/00_run_all.R"
  else
    echo "== $chunk: rendering its pages"
    found=0
    for qmd in "docs/chunks/$chunk"/*.qmd; do
      [ -e "$qmd" ] || continue
      found=1
      quarto render "$qmd"
    done
    [ "$found" -eq 1 ] || echo "   no .qmd files in docs/chunks/$chunk"
  fi
done

bash scripts/generate-index.sh

changed="$(git status --short docs 2>/dev/null || true)"
if [ -n "$changed" ]; then
  echo
  echo "Changed under docs/ and not yet committed:"
  echo "$changed" | sed 's/^/  /' | head -40
fi
