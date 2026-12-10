# rpanelrev (development version)

## Fixed
* A variable of `predict` may not be a dimension variable (as in
  Stata's `xtrevu`): with `overwrite = TRUE`, an `xb` named, e.g., `year`
  replaced the time variable.
* `print(summary(x))` showed the class of the model summary (e.g.
  `summary.lm`) instead of the class of the model (`lm`) in the line
  "model:".

## Documentation
* README with the method, worked examples (including backcasting a period
  before the sample), a user reference, troubleshooting and the
  correspondence with Python (pypanelrev), Julia (PanelRev.jl) and Stata
  (`xtrevu`).
* The examples of `?panelrev` include Examples 4 and 5 of Stata's
  `xtrevu`, on the Grunfeld data, which the package ships as
  `extdata/grunfeld.csv`.

# rpanelrev 1.1.0

Version 1.1.0 brings `panelrev()` closer to Stata's `xtrevu` and adds
backcasting support. The arguments of 1.0.0 keep their positions; the new
ones follow `...` and must be named. Behavior changes for existing code:
`postestimation` without `estimate` and a data frame returned by
`postestimation` are now allowed (both were errors), and a missing
`dimensions` now gives the error "'dimensions' must be supplied unless
'data' is a pdata.frame, a tsibble or a keyed data.table".

The preparation of version 1.1.0 — code changes, tests and documentation —
was assisted by Claude (Anthropic), an AI assistant.

## Added
* `rows` argument: reverse only within the selected observations, a logical
  vector or an expression evaluated in `data` (Stata's `if` and `in`). It is
  not called `subset`, an argument of many estimators.
* `predict` argument: add the linear prediction (`"xb"`), the residuals
  (`"residuals"`) and the standard error of the prediction (`"stdp"`) to the
  data, with optional variable names, e.g. `c(xb = "yhat")`; `overwrite`
  allows existing variables to be replaced (Stata's `xb()`, `residuals()`,
  `stdp()` and `force`).
* `restore` argument: reverse the reversed variables, the predictions and the
  variables added by `preestimation` and `postestimation` back to the
  original time order, e.g. for backcasts aligned with the original data.
* `dimensions` can be left out for a `plm::pdata.frame`, a `tsibble` or a
  keyed `data.table`; their panel structure is used.
* The result has class `"panelrev"` with `print()` and `summary()` methods and
  an attribute recording the reversal.
* A message, once per session, that lags in the estimated model are leads of
  the original series (as Stata's `xtrevu` prints).

## Changed
* `postestimation` may return a data frame alone (the transformed data; the
  fitted model is kept), and it may be used without `estimate`.

## Fixed
* Panels whose grouping values contain periods were combined: the keys
  ("a.b", "c") and ("a", "b.c") formed one group, so values were reversed
  across panels (also in 1.0.0). Groups are now formed from tuples of integer
  codes, matched exactly on the values, so keys that print alike (subsecond
  times, numbers one machine epsilon apart, `bit64::integer64`
  values) stay separate. Found in an
  external review.
* The error message for existing output variables lacked a space before
  "Use 'replace = TRUE'".
* The call stored in the fitted model showed the placeholder `formula` instead
  of the actual formula.

## Infrastructure
* R session files (`.Rproj.user/`, `.Rhistory`) are no longer tracked;
  `.gitignore` added.
* GitHub Actions workflow `R-CMD-check` (macOS, Windows, Ubuntu).

# rpanelrev 1.0.0

* First release.
