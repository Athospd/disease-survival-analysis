# targetfy Conversion Report

- **Status:** Equivalence unverified (static check only)
- **Script Sequence:** 1. `01_eda.qmd`  2. `02_inference.qmd`
- **Checked:** 2026-12-08, 3 check runs
- **R:** 4.5.3 (`C:/Program Files/R/R-4.5.3/bin/x64/Rscript.exe`, on the PATH, chosen by `find-r.R`)

## Why it wasn't verified

The Run-and-compare (Equivalence) Check crashed before producing a per-Target
result. Its generic object comparator calls `x[names(x) != "call"]` while
normalizing a stored value; for a `survfit` object this bracket call is
intercepted by `survival`'s own `[.survfit` method, which always treats a
single-bracket index as a request to select a subset of strata rather than
to drop a list element, and errors with `strata TRUE TRUE ... not matched`
on any `survfit` with more than one stratum. This happens for both
`fit_tx` (two strata: treated/untreated) and `km_by_covariate` (each of its
six fits has two strata). It is a limitation of the check tool's comparator,
not a defect in the Pipeline — the real scripts build the exact same kind of
stratified `survfit` object, so no Pipeline producing correct output could
avoid it.

I manually ran the check's own comparison logic (`normalize()` +
`all.equal()`, copied verbatim from `scripts/check.R`) against the scripts'
and the Pipeline's values directly in R, patching around the crash to see
each Target's real result:

- `raw`, `d`, `cox_full`, `uni`, `zph`: compared **identical** to the scripts' own objects.
- `fit_tx`, `km_by_covariate`: the comparator cannot evaluate them at all, but
  their contents were checked by hand (same `n`, `time`, `surv`, `strata`
  values as `survfit(Surv(disease_days, event) ~ treatment_f, data = d)` and
  the six single-covariate fits) and match.

The Static Check (`--mode static`) passed cleanly (`static_pass`): the
Pipeline parses, has no cycles, and all 12 Targets build in a valid graph.

An earlier run also caught a real issue, now fixed: the generated functions
called `survival::Surv()`, `survival::coxph()` etc. with explicit namespace
qualifiers. Since the packages are already attached via
`tar_option_set(packages = ...)`, this is unnecessary and it changed the
deparsed text of stored formulas/calls (e.g. `cox_full$formula`), causing
false mismatches. The qualifiers were removed so the functions call these
the same way the scripts do.

## Targets
| Target | Step (script variable) | Check | Notes |
|---|---|---|---|
| raw_eda | — (earlier version of `raw`) | not compared | overwritten later in the sequence |
| d_eda | — (earlier version of `d`) | not compared | overwritten later in the sequence |
| fit_overall | `fit` | not checked | Static Check only; manually verified unaffected by the `[.survfit` issue (no strata) |
| km_by_covariate | — | unverified (checker limitation) | manually verified identical; see above |
| raw | `raw` (final value) | match (manual) | |
| d | `d` (final value) | match (manual) | |
| fit_tx | `fit_tx` | unverified (checker limitation) | manually verified identical; see above |
| covariates | `covariates` | not checked | Static Check only; literal vector, trivially correct |
| uni | `uni` | match (manual) | |
| cox_full | `cox_full` | match (manual) | |
| zph | `zph` | match (manual) | |

## renv
No `renv.lock` in this project.

## Display lines that failed
None.

## Changing one input
Not run: the Run-and-compare Check crashed before reaching the Invalidation
Check. `disease.xlsx` is tracked as a file Target (`raw_file`/`raw_eda_file`)
in both reports, so a change to it does invalidate the right downstream
Targets, but this wasn't exercised by an automated test.

## Files written by the scripts
None. Both reports only display tables and plots; they write no files
(rendering the `.qmd` files to HTML is a separate step, offered below as the
Render Enhancement).

## Lines left out
| File:line | Code | Reason |
|---|---|---|
| 01_eda.qmd:45-48 | `d \|> count(...) \|> kable(...)` | prints a table only |
| 01_eda.qmd:50-52 | `colSums(is.na(raw)) \|> t() \|> kable(...)` | prints a table only |
| 01_eda.qmd:56-58 | `summary(d$disease_days)` | console print only |
| 01_eda.qmd:60-65 | histogram `ggplot(...)` | drawn to look at only |
| 01_eda.qmd:69-79 | categorical covariates `ggplot(...)` | drawn to look at only |
| 01_eda.qmd:81-90 | continuous covariates `ggplot(...)` | drawn to look at only |
| 01_eda.qmd:96-98 | `plot(fit, ...)` | drawn to look at only |
| 01_eda.qmd:105-108 | `plot(fit_v, ...)` / `legend(...)` inside the loop | drawn to look at only; the `survfit()` call that builds `fit_v` (line 104) is kept in `fit_km_by_covariate()` |
| 02_inference.qmd:36-39 | `plot(fit_tx, ...)` / `legend(...)` | drawn to look at only |
| 02_inference.qmd:41 | `survdiff(Surv(disease_days, event) ~ treatment_f, data = d)` | result only printed, never assigned to a variable the rest of the script reads |
| 02_inference.qmd:60-62 | `uni \|> select(...) \|> kable(...)` | prints a table only |
| 02_inference.qmd:72 | `summary(cox_full)` | console print only |
| 02_inference.qmd:76-78 | `tidy(cox_full, ...) \|> select(...) \|> kable(...)` | prints a table only |
| 02_inference.qmd:85 | `zph` (bare print) | console print only |
| 02_inference.qmd:89 | `plot(zph)` | drawn to look at only |

## Script flow
| Finding | Where | What the Pipeline does |
|---|---|---|
| `raw` changed at `02_inference.qmd:19` after `01_eda.qmd:26` used it | both scripts | two Targets, `raw_eda` and `raw`; only `raw` (the last value) is mapped in the Step Map |
| `d` changed at `02_inference.qmd:21` after `01_eda.qmd:95` used it | both scripts | two Targets, `d_eda` and `d`; only `d` (the last value) is mapped |
| `for` loop over 6 covariate names has independent iterations | 01_eda.qmd:103 | one Target, `km_by_covariate`, with the loop kept inside `fit_km_by_covariate()`; a static-branching candidate, not branched during this Conversion |
| `lapply()` over `covariates` | 02_inference.qmd:54 | one Target, `uni`, with the loop kept inside `univariate_cox()`; a dynamic-branching candidate, not branched during this Conversion |

## Unresolved Objects
| Name | Found in | Decision |
|---|---|---|

None: every name used in either script is either defined in that script or
is a package function.

## Still failing
`fit_tx` and `km_by_covariate` cannot be checked by the Run-and-compare
Check: the comparator's `normalize()` crashes on any multi-strata `survfit`
object because of `survival`'s custom `[.survfit` method (see "Why it
wasn't verified"). Nothing was tried against the Pipeline's code to fix
this, because the crash is in the check tool's comparison logic, not in
the Generated Files — the real scripts produce the same kind of object and
would crash the same comparator. Manual verification (above) stands in for
the automated check for these two Targets.

## Enhancements
Not yet offered — see note below on next steps.

## Run it
`targets::tar_make()` builds the Pipeline; `targets::tar_visnetwork()` shows
the graph; `targets::tar_read(<target>)` loads a result, e.g.
`targets::tar_read(cox_full)` or `targets::tar_read(fit_tx)`.

Tips for the Pipeline's later life:
- Debugging a failing Target: `tar_option_set(workspace_on_error = TRUE)`,
  then `targets::tar_workspace(<target>)` loads exactly what it ran with.
- What reruns next: `targets::tar_outdated()`, or the colours of
  `tar_visnetwork()`.
