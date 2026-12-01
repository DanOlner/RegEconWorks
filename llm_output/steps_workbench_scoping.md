# Scoping: a workbench for the step system

*Drafted by Claude Code (Claude Fable 5.2) for Dan Olner, 28 November 2026, at Dan's request. **Status: scoping only. Nothing here is built, and none of it is needed for the next ABS steps.** Section 8, on what Python steps would change, was added later the same day, at Dan's question.*

The question: could one place show the step system's boxes and let you run and check code, approve or work through decisions, and work with the parts that aren't code (claims, rivals, what rests on what)? How hard would that be in Positron, what else could do it, and how far could a GitHub Page or a local browser page go?

## In short

- **The step system's files are already the interface.** `steps.yml`, each step's `record.json` and the git history hold all the state. A front end only has to read those files and call a few commands. It should hold no state of its own. Then several front ends can sit side by side, Claude Code sees what you see, and the choice of platform is cheap to change later.
- **Positron can do all of it.** It runs VS Code extensions, so a panel can show the picture, open a step's script at the right line when you click its box, run the step, and mark failing checks in the editor. Positron also adds its own API on top, for running code in the R or Python console and showing pages in the Viewer.
- **You don't need an extension to start.** Positron's R kernel provides `rstudioapi::navigateToFile()` and `rstudioapi::viewer()`; I listed the functions from the kernel in your installed copy. So a small R server can show the existing steps page in the Viewer, and a click on a box can open the script in the editor. It's all R, so you can read every line of it.
- **A GitHub Page is the reader's view.** It can show everything, link each box to its code on GitHub, highlight what rests on what, and send a reviewer to an issue for one step. It can't run steps or write approvals on its own, and approvals made through GitHub would break "Dan commits".
- **A local browser page is the same page with buttons.** It's one page, which looks for a local server: if it finds one, it shows Run, the waiting forms and the commit lines; if not, it's read-only, as on GitHub Pages.
- **I'd build it in three stages, with a stop after each.** First a state file and a clickable picture, which works everywhere. Then a local R server with a short list of commands, shown in Positron's Viewer. A Positron extension comes third, and only if the Viewer version is used enough for its limits to annoy.
- **The hard parts aren't Positron's.** They are writing to `steps.yml` without wrecking its comments and layout, keeping every rule in the R helper rather than copying it into the front end, and not making "assured" a single click.
- **Python changes what's underneath, not the plan** (section 8). The front ends don't care which language wrote a record. The helper does:
  - the record's format would have to be written down, with tests that both languages meet it;
  - tables passed between steps would go in Parquet, which both languages read with column types kept;
  - one small fix to how R sorts file names is needed anyway;
  - Python would need a pinned environment of its own.

  An R step that runs a Python script is the cheap way in. A Python copy of the helper waits until there are Python steps with checks of their own.
- **When:** after band 1 of the ABS chunk. Until 00a, 01a and 01b are built and you've used the plain page on them, there's too little to need a workbench, and too little to know what it should do.

## 1. What the workbench would do

These are the jobs, what exists for each now, and what a front end needs to be able to do for it.

| Job | Exists now | The front end must be able to |
|:---|:---|:---|
| **See** the picture, each step's status, what's stale, failing or waiting for you | The steps page, built by `build_steps_page.R` | Read files |
| **Go to** a step's script, the line of a check, the step that wrote an input, the entry in `steps.yml` | Links to GitHub at the commit | Read files, and talk to the editor |
| **Run** a step, a step and everything after it, the helper's tests, the page build | `Rscript` by hand, `00_run_all.R`, `build-site.sh` | Run commands |
| **Step through** a script yourself, in author mode, with its data in the Variables pane | Opening the script and running it line by line | Talk to the R console |
| **Type** a person's part, such as the twelve spot-check cells for 01a | Editing `reference/values_spot_check.csv` by hand | Write files |
| **Decide** a choice: see the options against their yardsticks, pick one, say why | Planned (`step_choices()`, plan section 2.4) | Read files, write files |
| **Argue:** claims, rivals, `needs`, and later conclusion boxes and reading steps | Text fields in `steps.yml`, shown on the cards | Read files, write files, draw a second kind of link |
| **Approve:** `assured_by` and `explained` | Edited by you in `steps.yml` | Write files, but only by you |
| **Commit** at the three gates | `check_commits.R` prints the `git add` and `git commit` lines | Run commands, and leave the commit to you |

A static page can do the first two rows, linking to GitHub rather than the editor. Everything below them needs something running on your machine.

## 2. The rule that keeps it reusable: files are the interface

- **One state file per chunk.** `build_steps_page.R` already works out every step's status, flags and links. It could also write them to `docs/chunks/<chunk>/steps/state.json`. Every front end reads that file, and none of them works out a status for itself.
- **The picture is ready for clicks.** `graph.R` already gives each box a `data-id` and each arrow `data-from` and `data-to` ([graph.R](../code/shared/graph.R), lines 136 and 153). A few lines of JavaScript can attach a click to each box without redrawing anything.
- **Actions go through one R command,** something like `Rscript code/shared/act.R <verb> <chunk> [step]`, with a short, fixed list of verbs: `status`, `run`, `run-from`, `waiting`, `commit-lines`, and writing one of a few named fields. A browser page, a Positron panel and Claude Code all call the same thing, and the tests test it once. The logic stays in R, where you can read it.
- **The rules stay in the helper.** The gate refuses, and the front end only shows the refusal. If a rule were checked in the front end as well, the two copies would drift.
- **No absolute paths in anything committed.** A path such as `/Users/<you>/Code/...` on the public site would publish your username and folder layout. `state.json` holds paths from the repo root, and only a server on your machine turns them into full paths.
- **Fields only you set stay yours.** A button for `assured_by` or `explained` appears only in a front end you use, and none of the commands an agent can call sets them. The commit is still the proof that you did it, because you make it.
- **Don't make assurance one click.** The landscape doc's warning applies directly: oversight that's easy to give becomes a fig leaf ([robust_check_pipelines_landscape.md](robust_check_pipelines_landscape.md), the parts on Ben Green and the ironies of automation). An "Assure" action should show what changed since the last assurance and the checks' results, and ask for the few lines in your own words that `explained` stands for. The workbench should make the careful path the easy one.

### Writing to `steps.yml` is the hard part

R's `yaml` package drops comments and rewrites folded text when it writes a file back, and `steps.yml` relies on both. There are three ways round it:

| Way | How | Fits |
|:---|:---|:---|
| **Don't write it** | The front end writes small files of its own, such as the spot-check CSV or a `decisions.yml`, which the step reads | A browser page. The simplest way |
| **Change only the field's own lines** | An edit that replaces the lines of one field and nothing else. You see the change before it's saved | Positron, where it's an ordinary edit in the open file: you can see it, undo it, and see it again in the git diff |
| **A YAML library that keeps comments** | The JavaScript `yaml` package or Python's `ruamel.yaml` | Either. It's another dependency, and it's a third copy of how the file is laid out |

I'd use the second in Positron and the first in a browser.

## 3. Positron

### What Positron gives you

- **It's built on Code OSS,** the open part of VS Code. Your copy is Positron 2026.01.0, on Code OSS 1.106. Positron's release notes go up to 2026.10, so your copy is about ten months behind. That matters only for Positron's own API.
- **VS Code extensions run in it,** from the Open VSX gallery (I checked its `product.json`). The same extension runs in VS Code, and switches on the Positron parts when it finds them ([Positron's extension docs](https://positron.posit.co/extension-development.html)).
- **Positron's own API** ([type definitions](https://github.com/posit-dev/positron/blob/main/src/positron-dts/positron.d.ts)) can:
  - run code in the R or Python console and follow its output and errors (`positron.runtime.executeCode`, with an observer);
  - show a page in the Viewer that can send messages back to the extension (`positron.window.createPreviewPanel`);
  - show simple dialogs, read the session's variables, and work with notebooks.

  The definitions I read are from Positron's main branch, so check any of them against your installed version before relying on it.
- **On the R side, Positron's kernel provides much of `rstudioapi`.** The installed kernel has `navigateToFile`, `viewer`, `showQuestion`, `showPrompt`, `documentNew`, `sendToConsole` and `executeCommand`, among others. Positron's docs say to check each one with `rstudioapi::hasFun()` ([settings and extensions](https://positron.posit.co/migrate-rstudio-settings-and-extensions.html)), and an older report found `hasFun("viewer")` was false, so test `viewer` once.
- **Positron answers `positron://` links** (the `urlProtocol` in its `product.json`). VS Code opens `vscode://file/<full path>:<line>`, so `positron://file/<full path>:<line>` should work too. I haven't tried it, because it would open a window on your screen. To test it, from the repo root: `open "positron://file/$PWD/code/shared/step.R:10"`.

### Can it show the steps and open code from a box? Yes, three ways

**1. The steps page in the Viewer, served by R. No extension.**

- A function in `code/shared/` (say `workbench.R`) starts a small web server on your machine with `httpuv`. It serves `docs/` and the `act.R` verbs, then calls `rstudioapi::viewer()` to open the page in the Viewer pane.
- When you click a box, the page asks the server to call `rstudioapi::navigateToFile(script, line)`, and the script opens at the line in the editor.
- **A step runs as its own `Rscript` process,** started with `processx`, and its output streams into the page. Running it inside your console session would let the session's leftover objects leak into the step, so console runs are kept for author mode.
- **Author mode:** a "Step through in the console" button opens the script and runs its first lines with `sendToConsole`. You carry on line by line, with the data in the Data Explorer. This works for R only, because `sendToConsole` goes to the R console (section 8).
- **The waiting form:** for 01a, the page shows the twelve cells' positions with a box for each value, and writes them to `reference/values_spot_check.csv`. The step's own check still decides whether they match.
- **It's all R, and the packages are installed:** `httpuv` 1.6.16, `processx` 3.8.6, `rstudioapi` 0.17.1.
- **Limits:** it runs only while that R session is running, a restart stops it, and the Viewer is small (it can be popped out into its own window).
- **Why not Shiny?** Shiny is installed (1.11.1) and would work. But the steps page already exists as HTML, and it has to work on GitHub Pages too. A Shiny app would be a second page to keep in step with the first. A plain server lets the same page do both.

**2. An extension.**

- **A steps panel,** in the editor area or the sidebar, showing the same page. A click opens the script at the line.
- **A tree of steps by band** in the sidebar, each with a status icon.
- **"Run · Record · Show in picture" links** above each entry in `steps.yml` and at the top of each script (CodeLens).
- **Failing checks as problems** at the line of their `step_check()`, in the Problems pane and the editor margin.
- **The Testing view,** with each step as a test and its checks under it. VS Code's Testing API fits the step system closely: run, pass and fail, run what's stale.
- **Refresh by itself** when a record changes, by watching the files.
- **The commit box filled in** with the gate's message, and a "stage these" button for the gate's files. You press Commit.
- **For the parts that aren't code:**
  - a form beside the picture for claim, expected, wrong if, rival and `needs`, which edits the open `steps.yml` (section 2);
  - `needs` links drawn in a second line style, and a click on one shows the claim it rests on;
  - conclusion boxes (option C in the main plan) drawn the same way;
  - a reading step showing its quote beside a link to the source at the page.
- **Positron's extras:** a "Step through" button using `executeCode`, and the panel in the Viewer.

**3. Both.** The extension hosts the page from way 1 and adds the editor features. That's why starting with way 1 wastes nothing.

A sketch of way 2:

```
┌ Steps ───────┬ 01a_values_by_sheet.R ─────────────┬ Steps panel ─────────────────────┐
│ sources      │ 12  step_start('01a_values_by_…')  │ [00a] ──▶ [01a] ──▶ [01b]        │
│  ● 00a fetch │ 40  step_check('Every sheet has…') │      needs a person              │
│  ◌ 01a read  │     ✗ (a failed check shows here)  │ 01a · entered, not run           │
│ structure    │                                    │ Waiting: Dan to type 12 cells    │
│  ○ 01b all…  │                                    │ ▸ Run  ▸ Record  ▸ Step through  │
│              │                                    │                                  │
├──────────────┴────────────┬───────────────────────┴──────────────────────────────────┤
│ Console (R)               │ Problems · Testing · Viewer                              │
└───────────────────────────┴──────────────────────────────────────────────────────────┘
```

### How hard is it?

| Piece | Rough session time for Claude Code | What you'd check |
|:---|:---|:---|
| Way 1: `workbench.R`, `act.R` and its tests, the page's click and run | One to two sessions | Use it on 00a and 01a. Check that no verb can set `assured_by` or `explained`. Check that another website can't trigger it (section 6) |
| Way 2, first version: the panel, click to code, run, refresh | One to two sessions | Install it from a `.vsix` file (no need to publish it). Use it for a band |
| Way 2, the rest: tree, CodeLens, Problems, Testing, commit box | Two to three sessions | The same, plus whether the Testing view tells you anything the page doesn't |
| Way 2, forms that edit `steps.yml` safely | One to two sessions, with tests | That an edit changes only its own field, on a copy of a real `steps.yml` |

These are rough guesses, not measured. The one measured figure: building the ABS chunk's pages takes about 8 seconds, mostly Quarto, so a refresh that only rewrites `state.json` should be much quicker. I haven't measured that.

**What's easy:** everything Positron-specific. Click-to-code, panels and running commands are standard extension features with many examples, such as the [Kedro extension](https://marketplace.visualstudio.com/items?itemName=kedro.Kedro), where clicking a box in its pipeline picture opens the node's function.

**What's not:**

- **The extension would be TypeScript,** maybe 1,000 to 2,000 lines by the end, again a guess. You probably wouldn't read all of it. That's tolerable if every rule stays in the R helper and the extension only shows, opens and calls, but it's your call (question 2).
- **Positron's API changes** between monthly releases. The plain VS Code API is stable, so use Positron's only for the extras.

### Python

Section 8 has what Python steps would change. In short: the front ends hardly change, and the helper and the files between steps do.

### Claude Code alongside

- **Claude Code's editor extension is on Open VSX, but Positron isn't on its list of supported editors.** There's an [open request](https://github.com/anthropics/claude-code/issues/22045) for it, marked low priority. The command-line Claude Code runs in Positron's terminal either way.
- **The `act.R` verbs are what Claude Code calls too,** so you and the agent see one state.
- **Later, they could be offered to agents as an MCP server**, a standard way to give an agent tools. It would offer only the reading and running verbs, never `assured_by` or `explained`.

## 4. Other options

None of these has claims, a person's checks or commit gates. Each would sit under or beside the helper, so the useful thing is to borrow how they work.

| Option | What it gives | What it lacks here | Borrow |
|:---|:---|:---|:---|
| [targets](https://docs.ropensci.org/targets/) | A pipeline graph that knows what's out of date, reruns only that, and has a live progress page (`tar_watch()`, a Shiny app) | Claims, verdicts, people's checks. R only. Not installed here | The live progress page |
| [Snakemake](https://snakemake.readthedocs.io/), [DVC](https://dvc.org/) | Pipelines of any commands, each with declared inputs and outputs, so R and Python mix. Rerun what's out of date | Claims, verdicts, people's checks | The fair comparison if steps mix R and Python (section 8) |
| [Kedro-Viz](https://github.com/kedro-org/kedro-viz) in VS Code | Click a box to open its function. Right-click to debug a node in a notebook | Python and Kedro only | Click to code, and "debug this step" |
| [Lean blueprints](https://github.com/PatrickMassot/leanblueprint) | The nearest picture of claims with a status, and "holds along with everything it rests on" | Maths, and formal proof | The status colours and that rule (main plan, option C) |
| [Argdown](https://argdown.org/guide/installing-the-vscode-extension.html) | Arguments written as text and drawn as a map, live, in VS Code | It would be a second file to keep in step with `steps.yml`. On the VS Code Marketplace; I couldn't confirm an Open VSX listing | Writing the argument as text and drawing it |
| Assurance cases (GSN) | A notation for conclusions resting on claims, and claims on evidence | Specialised tools, built for safety engineering | A few names, as the main plan already does |
| [quarto-live](https://github.com/r-wasm/quarto-live) and webR | R and Python running in the reader's browser, on a static site | Not every package works in the browser. Only committed files can be read | Rerunning a small check on the GitHub Page (section 5) |
| A notebook for each step (Positron or Quarto) | Author mode with output beside the code | The script, not the notebook, has to stay the record | "Step through" (section 3) |
| SolveIt | The person writes the code, with the AI alongside (landscape doc, section 4) | A separate hosted environment, in Python | The habit, not the tool |

## 5. A GitHub Page

**What a static page can do:**

- **Show everything,** as the steps page does now: the picture, the cards, the checks and the records, as at the commit you pushed.
- **Go to the code on GitHub, at the right line.** The links already go to the file at the commit. Adding `#L<line>` needs the line of each check, which a step can find by searching its own script for the check's text. Line numbers from R itself aren't kept under `Rscript`.
- **Filter and highlight,** with JavaScript reading `state.json`: what rests on this step, what's waiting for you, what has changed since it was last assured, and which steps are stale.
- **Send a reviewer to one claim.** A "Discuss this step" link opens a new GitHub issue with the step and the commit filled in. That's point 8 of the landscape doc: one issue for each claim, so an outside reviewer can pick one small thing to test.
- **Rerun a small check in the reader's browser,** with webR. It could work for checks that read only committed files, such as 01b's comparison once the workbooks are in `data/`. I haven't tested whether `readxl` runs in webR. Downloads from ONS wouldn't work from a browser. It's a later demo, if ever.

**What it can't do, and the ways round it:**

| Way round | Verdict |
|:---|:---|
| An "Edit this entry" link to GitHub's own editor for `steps.yml` | Fine for small fixes, from anywhere. It's an ordinary commit by you |
| Comments under each step via GitHub Discussions (Giscus) | Possible, but it loads a script from another site on every page. Issues do the same job |
| A page that commits through GitHub's API with a token you paste in | It works, but a token stored in a web page is a risk. Not recommended |
| You comment "/assure 01a" on an issue, and an Action makes the commit | It brings an Action back, and the commit would be the Action's, not yours. Not recommended |

**Verdict:** the GitHub Page is where people read, follow links and discuss. It isn't the workbench.

## 6. A local browser page

- **The same page as on GitHub Pages.** When it opens, it asks for a local server. If there is one, it switches on Run, the waiting forms, the commit lines and opening files in the editor. If not, it's read-only. One page, two modes, and no second page to keep in step.
- **The server:** the R one from section 3, way 1. `build-site.sh --serve` already serves `docs/` (with Python's `http.server`), but it can't run anything.
- **Opening code:** if the server runs in Positron's R session, through `rstudioapi::navigateToFile()`. Otherwise through a `positron://file/` or `vscode://file/` link, which the server writes, because it needs the full path.
- **Safety.** A web page you visit can send requests to a server on your own machine, so the server:
  - listens only on your machine (127.0.0.1);
  - puts a random token in the page's address, and refuses any request without it;
  - offers only the fixed verbs, with step ids checked against `steps.yml`;
  - never builds code from text it was sent. Positron's own docs warn about this for `executeCode`.
- **A page that writes files with no server at all** is possible with the browser's File System Access API. But it works only in Chrome-family browsers and can't run anything, so it isn't worth it.

## 7. Side by side

| | GitHub Page | Local page, R server | The same, in Positron's Viewer | Positron extension |
|:---|:---|:---|:---|:---|
| See the steps and their status | Yes | Yes | Yes | Yes |
| Click a box to open its code | On GitHub | Through a `positron://` link | In the editor, at the line | In the editor, at the line |
| Run a step | No | Yes | Yes | Yes, and in the Testing view |
| Step through in the console | No | No | R only | R and Python |
| Type a person's part, or decide a choice | No | Yes, into its own files | Yes, into its own files | Yes, as edits you see in the open file |
| Approve | Only through GitHub | Yes, by you | Yes, by you | Yes, by you |
| Commit | No | Shows the lines | Shows the lines | Fills in the commit box |
| Outside readers and reviewers | Yes | No | No | No |
| You can read all its code | Yes (HTML and JavaScript) | Yes (R) | Yes (R) | Mostly not (TypeScript) |
| Rough cost | Stage 1 | Stage 2 | Stage 2 | Stage 3 |

## 8. If Python is part of it

The front ends hardly change: they read files, and don't care which language wrote them. What changes is underneath: the helper, the files steps pass to each other, and the environment Python runs in. None of it changes the stages in section 9.

### Three ways to bring Python in

| Way | How | Good for | Cost |
|:---|:---|:---|:---|
| **An R step runs a Python script** | The R step starts Python as a process of its own, passing it every path it reads and writes. The R step declares those files, declares the script with the planned `step_uses()`, and checks what Python wrote | An occasional script, or a library only Python has | Small: `step_uses()` (already planned, for 04d) and Parquet (below) |
| **`reticulate`, inside one step** | R calls a Python function in the same process | One Python function used inside an R step | Small. But never for passing results between steps: that would be in memory, and `reticulate` converts types (missing values, whole numbers, dates) without saying so |
| **A Python copy of the helper** | `step.py` gives Python steps the same calls (start, code, input, read, write, check, waiting, finish) and writes the same `record.json` | Steps written in Python, with their own checks | Two to three sessions, with the contract tests below. A rough guess: `step.R` is now 616 lines |

**I'd start with the first.** In it, the Python script must take every path as an argument and never have one typed in. Otherwise the R step's declarations can't be complete: the helper's check for undeclared paths reads only R. Build the Python helper when a chunk has several steps written in Python.

### What changes in the helper

- **The files' format has to be written down.** Today `record.json` and the fields of `steps.yml` are whatever `step.R` writes and reads. With two programs writing them, they need a written specification (JSON Schema is the usual way). They also need contract tests: the same small steps, in both languages, must give the same records, apart from times.
- **Tables between steps go in Parquet.** `step_write()` takes only `.csv` and `.rds`. CSV loses column types, and Python can't reliably read `.rds`. Parquet keeps the types, and both languages read it: `arrow` 22.0 is installed in R here, and `pyarrow` in Python. It suits the planned keys and column types (main plan, section 2.3). `.rds` is still fine for a file only R steps read. So the ABS chunk's 01a can keep its `.rds` while every step that reads it is R. Switching later means changing 01a's choice and rerunning it.
- **One thing to fix in R anyway.** The md5 of a folder is taken over its files' names in sorted order, and R sorts by the machine's locale:
  - R here (`en_GB.UTF-8`) sorts six test names as `a_b a-b ab aB Ab B`;
  - Python, and R with `sort(method = 'radix')`, give `Ab B a-b aB a_b ab`.

  So a Python step and an R step would disagree about a folder's md5, and so would R on two machines with different locales. The fix is one argument in `step_md5()`. Any folder md5 already recorded in whole_economy_thinking would change wherever the two orders differ, so those steps would show as stale once.
- **The check for undeclared paths reads R only.** It uses R's own parser. A Python helper would need its own, using Python's `ast` module.
- **The record says which R ran,** and would say which Python and which packages too. The page prints "R 4.x" on every card now. That's a one-line change.
- **Downloads, commit advice, the page, the picture and the commit gates stay in R.** They read files, so Python steps get them free. A Python chunk fetches its files in an R step, as 00a does.

### What changes around it

- **Python needs an environment of its own.** Python here is Miniforge's base install (3.12.12), and the repo has no environment file. Steps need a pinned environment with its lock file committed, or a rebuild from scratch may not get the same packages. That means either `uv` (`pyproject.toml` and `uv.lock`; `uv` isn't installed here) or a conda `environment.yml`, since Miniforge is already here. The README's package table would get a Python half, and the CLAUDE.md rule on packages would cover both languages.
- **The runner picks the interpreter** by the script's extension. `00_run_all.R` and `act.R` would run `.R` with `Rscript` and `.py` with the project's Python.
- **The workbench:**
  - **The Viewer route** works the same: it opens a `.py` file and runs it in its own process. Only "Step through" is R only. For a Python step, the button opens the script, and Cmd+Enter sends each line to Positron's Python console.
  - **An extension** needs nothing extra: `executeCode('python', ...)` steps through Python as it does R. So Python is a small point in favour of stage 3, not a reason for it.
  - **The GitHub Page:** Pyodide does for Python what webR does for R, and quarto-live has both.
- **The fair comparison changes.** `targets` is R only. For steps that mix R and Python, it's Snakemake or DVC (section 4). They run any command with declared inputs and outputs, which is the shape of the first way above. They still have no claims or people's checks.

## 9. What I'd do, with stops

1. **Stage 1: the state file and a clickable picture.** `build_steps_page.R` writes `state.json`. The page highlights what rests on a box, filters to what's waiting or stale, and links each check to its line. It works on GitHub Pages and locally. About one session.

   **You check:** the page, and that `state.json` holds nothing from your machine (no full paths, no username).

2. **Stage 2: `workbench.R` and `act.R`.** The local server, the verbs and their tests, the page in Positron's Viewer, click to open at the line, run in its own process, the waiting form, and the commit lines. About one to two sessions.

   **You check:** use it on 00a, 01a and 01b. Check that no verb sets `assured_by` or `explained`, and that a request without the token is refused.

   **Stop.** The landscape doc's test: does it make checking faster? If not, the plain page will do.

3. **Stage 3, only if stage 2 is used and its limits bite:** a Positron extension hosting the same page, adding CodeLens, Problems, the Testing view, the commit box and safe edits to `steps.yml`. Two to four sessions for a first version.

   **You check:** install the `.vsix`, use it for a band, and decide whether tooling in TypeScript that you won't read line by line is acceptable.

4. **Python, when a chunk needs it** (section 8). First, an R step that runs a Python script, which needs `step_uses()` and Parquet. Then, if steps come to be written in Python, a written specification of the record, the Python helper and the contract tests. The fix to `step_md5()`'s sort is worth making whenever the helper is next changed, Python or not.

**Not recommended:** approvals made on GitHub, a separate argument-map tool, and pages that commit with a pasted token.

## 10. Questions for you

1. **Which would you actually open:** a browser tab, Positron's Viewer, or a panel inside Positron? My default is the Viewer first. It's the same page as the browser one, so nothing is lost if you'd rather have a tab.
2. **Is TypeScript tooling acceptable** if every rule stays in R and the extension only shows, opens and calls? It matters only for stage 3.
3. **Should outside readers be able to discuss a step** from the site, through one GitHub issue for each step?
4. **When:** after band 1 of the ABS chunk (my default), or sooner?
5. **Do you use VS Code as well as Positron?** An extension would work in both.
6. **Would you update Positron?** Your copy is 2026.01. It matters only for stage 3.
7. **How much Python do you expect?** An occasional script, which an R step can run, or whole steps written in Python with their own checks? The first needs little. The second needs the Python helper and a written specification of the record.
8. **For a Python environment, `uv` or conda?** I'd use `uv`, for its lock file, but Miniforge is already installed.

## What I read and checked

- **Positron's docs:** [extension development](https://positron.posit.co/extension-development.html), and the note on `rstudioapi` shims in [settings and extensions](https://positron.posit.co/migrate-rstudio-settings-and-extensions.html).
- **Positron's API type definitions** on its main branch: [positron.d.ts](https://github.com/posit-dev/positron/blob/main/src/positron-dts/positron.d.ts).
- **Your installed Positron:**
  - its version, extension gallery and link scheme, from its `product.json` and `Info.plist`;
  - the `rstudioapi` functions its R kernel provides, listed from the kernel program itself.
- **Other tools:**
  - the [Kedro VS Code extension](https://marketplace.visualstudio.com/items?itemName=kedro.Kedro) listing;
  - the [Argdown VS Code guide](https://argdown.org/guide/installing-the-vscode-extension.html);
  - the [quarto-live](https://github.com/r-wasm/quarto-live) repo;
  - Claude Code's [VS Code docs](https://code.claude.com/docs/en/vs-code) and the [Positron request](https://github.com/anthropics/claude-code/issues/22045).
- **This repo:**
  - `graph.R`'s SVG, which already carries the attributes a click needs;
  - `build-site.sh --serve`;
  - the R packages and Node version installed (Node 26.3, so an extension could be built here);
  - for section 8: `step.R`'s `step_md5()`, `step_write()`, `step_read()` and fingerprint; how R and Python sort the same six names; and what's installed (`arrow` 22.0 and `reticulate` 1.44.1 in R; Python 3.12.12 from Miniforge with `pandas` and `pyarrow`; no `uv`, and no Python environment file in the repo).
- **Not tested:**
  - `positron://file/` links;
  - `rstudioapi::viewer()` and `navigateToFile()` inside Positron;
  - `readxl` in webR;
  - how fast `state.json` would rebuild.
