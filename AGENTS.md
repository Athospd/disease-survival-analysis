# AGENTS.md

Survival analysis of pediatric disease recovery data, built as a `{targets}`
pipeline. This file is the handoff: what exists, how it got here, and how to
keep working on it.

## Data

`disease.xlsx`, 192 children, 3 sheets:

- **Sheet1**: the data. `disease_days` (time) + `event` (1 = recovered,
  0 = censored at day 180) is the survival outcome. Covariates:
  `treatment`, `csex`, `m_edu`, `anc`, `age_marr`, `m_occu`, `residence`,
  `income`, `morbi_day`.
- **Sheet2**: a codebook (variable → label → coded value → value label).
  Mostly usable, but **`m_occu` and `residence` have their variable labels
  swapped** relative to their value labels (`m_occu`'s values are
  Working/Not working; `residence`'s are Urban/Rural). The recoding in
  `R/*_functions.R` uses the value labels as ground truth, not the
  mislabeled variable names — check Sheet2 yourself before trusting any
  other variable's label.
- **Sheet3**: corrupted (looks like mis-pasted R source, not real
  metadata). Not used anywhere.

## What exists

| File | What it is |
|---|---|
| `01_eda.qmd`, `02_inference.qmd` | The original, standalone Quarto reports. Each reads `disease.xlsx` and recomputes everything itself. **Source of truth for the analysis logic** — edit these first if the analysis itself changes. |
| `01_eda_targets.qmd`, `02_inference_targets.qmd` | Copies of the above that read their inputs from the pipeline via `targets::tar_read()` instead of recomputing. These are what `_targets.R` renders. **Don't edit the analysis in these** — change `01_eda.qmd`/`02_inference.qmd` and `R/*_functions.R` instead, then mirror any chunk restructuring here. |
| `_targets.R` | The pipeline: 15 targets, data load → recode → models → rendered HTML reports. |
| `R/01_eda_functions.R`, `R/02_inference_functions.R` | One function per pipeline step, named after the report it came from. |
| `_targets/` | The pipeline's cache (gitignored, rebuilt by `tar_make()`). |
| `targetfy-report.md`, `targetfy-map.json` | Record of the original conversion from the two standalone `.qmd` reports into `_targets.R` (see "History" below). |
| `01_eda.html`, `02_inference.html` | Pre-rendered standalone reports (from before the pipeline existed). |
| `01_eda_targets.html`, `02_inference_targets.html` | The pipeline's own rendered output — these are what `tar_make()` regenerates. |

## The pipeline, target by target

```
raw_eda_file → raw_eda → d_eda → fit_overall ─────┐
                              └─→ km_by_covariate ─┼→ report_eda
                                       raw_eda ────┘

raw_file → raw → d → fit_tx ───────────────────────┐
                 ├─→ cox_full → zph ────────────────┼→ report_inference
                 covariates → uni ───────────────────┘
                 cox_full ───────────────────────────┘
```

- `raw_eda`/`raw` both read `disease.xlsx` (tracked as a file target) —
  they're separate targets because the EDA and inference reports each do
  their own independent read + recode, matching what the original two
  standalone scripts did.
- `d_eda` adds `event_f` (needed for the EDA plots); `d` (inference) does
  not. Both apply the same categorical recoding otherwise.
- `fit_km_by_covariate()` and `univariate_cox()` keep their loops
  (`for`/`lapply`) inside one function each — they're candidates for
  static/dynamic branching but aren't branched. See "Next steps" below.
- `report_eda` / `report_inference` are `tar_quarto()` targets. Their
  dependencies (the arrows above) were auto-detected from the `tar_read()`
  calls in the `*_targets.qmd` files — never listed by hand.

## History (how this was built)

1. Wrote `01_eda.qmd` and `02_inference.qmd` from scratch against
   `disease.xlsx` — plain, self-contained Quarto reports with no pipeline.
2. Used the **targetfy** skill to convert both into `_targets.R` +
   `R/*_functions.R`. Full detail, including a check-tool limitation hit
   along the way (comparing stratified `survfit` objects) and how it was
   worked around, is in `targetfy-report.md`. `targetfy-map.json` records
   which pipeline target maps to which script variable.
3. Used the **targets-r** skill to add `01_eda_targets.qmd` and
   `02_inference_targets.qmd` as `tar_quarto()` targets, so the rendered
   HTML reports are themselves part of the pipeline and rebuild
   automatically when any upstream target changes.
4. Used **targetsboard** (`targetsboard::tar_board()`) during development
   to watch target status live; not required to work on the pipeline, but
   useful for debugging.

## How to work on this

- **Changing the analysis** (a new covariate, a different model, a new
  plot): edit `01_eda.qmd`/`02_inference.qmd` first — they're the readable,
  self-contained version of the logic. Port the change into
  `R/01_eda_functions.R` / `R/02_inference_functions.R` (one function per
  step), and into the matching `*_targets.qmd` display chunk if the output
  shape changed. Then `targets::tar_make()`.
- **Running the pipeline**: `Rscript -e 'targets::tar_make()'` from this
  folder. `targets::tar_outdated()` shows what will rerun before you commit
  to a run. `targets::tar_read(<name>)` loads any target's value — e.g.
  `targets::tar_read(cox_full)`.
- **Watching it live**: `targetsboard::tar_board()` in an R console open to
  this folder.
- **Required packages**: `targets`, `tarchetypes`, `readxl`, `dplyr`,
  `survival`, `broom`, `tidyr`, `ggplot2`, `knitr`. No `renv.lock` yet — if
  you add one, run `renv::snapshot()` after any package change.

## Next steps (not done, worth knowing about)

- **Branching**: `fit_km_by_covariate()`'s loop over 6 covariates and
  `univariate_cox()`'s `lapply()` over 9 are both branch candidates
  (`tar_map()` / `pattern = map()`) but were kept as single targets. Worth
  doing if new covariates get added often.
- **Formats**: all targets use the default RDS format. `tar_option_set(format = "qs")` would speed up read/write if the pipeline grows.
- **The `m_occu`/`residence` label swap** in Sheet2 should probably be
  fixed at the source (ask whoever owns the data) rather than worked around
  in code indefinitely.
