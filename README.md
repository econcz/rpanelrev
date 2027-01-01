# rpanelrev — Reverse the Order of Values of Time Series and Panels

**rpanelrev** reverses the order of values of selected variables within every time series of a panel, either by replacing them or by creating new variables with a prefix, optionally within a subset of the observations. A model estimated on the reversed data turns forecasts into **backcasts**: its lags are leads of the original series. `panelrev()` can estimate such a model in the same call, add its predictions (the linear prediction, the residuals and the standard error of the prediction, as Stata's `predict`), and reverse the outputs back to the original time order, so that backcasts line up with the original data. It reads the panel structure of `plm`, `tsibble` and keyed `data.table` objects.

Version 1.1.0 corresponds to Stata's [`xtrevu`](https://github.com/econcz/stata-xtrevu) 1.2.0, to the Python package [pypanelrev](https://github.com/econcz/pypanelrev) 1.1.0 and to the Julia package [PanelRev.jl](https://github.com/econcz/PanelRev.jl) 1.1.0; it complements [rpanelauto](https://github.com/econcz/rpanelauto) (Stata: [`xtarimau`](https://github.com/econcz/stata-xtarimau) and [`xtetsu`](https://github.com/econcz/stata-xtetsu)), whose `reverse = TRUE` estimates every series of a panel in reverse time order. Changes between versions are listed in [NEWS.md](NEWS.md).

## Contents

- [Installation](#installation)
- [How rpanelrev Works](#how-rpanelrev-works): [In Plain Terms](#in-plain-terms), [Notation](#notation), [The Algorithm](#the-algorithm), [Backcasting](#backcasting)
- [Examples](#examples):
  [1. Quick Example](#1-quick-example),
  [2. A Subset of the Observations](#2-a-subset-of-the-observations-rows),
  [3. Estimation, Predictions and Restore](#3-estimation-predictions-and-restore),
  [4. The Model Summary](#4-the-model-summary-summary),
  [5. Replacing the Variables](#5-replacing-the-variables-replace--true),
  [6. Pre- and Post-Estimation](#6-pre--and-post-estimation),
  [7. Backcasting a Period Before the Sample](#7-backcasting-a-period-before-the-sample),
  [8. Panel Data Objects](#8-panel-data-objects)
- [User Reference](#user-reference)
- [Warnings and Troubleshooting](#warnings-and-troubleshooting)
- [Correspondence with R, Python, Julia and Stata](#correspondence-with-r-python-julia-and-stata)
- [Limitations](#limitations)
- [Citing](#citing) · [Acknowledgments](#acknowledgments) · [License](#license)

## Installation

```r
install.packages("rpanelrev")
# development version
# remotes::install_github("econcz/rpanelrev")
```

or, from the conda channel `ilyabolotov`,

```bash
conda install -c ilyabolotov -c conda-forge r-rpanelrev
```

The package requires R ≥ 4.3 and only the base packages `stats` and `utils`. Reading the panel structure of a `pdata.frame`, a `tsibble` or a keyed `data.table` uses those packages if they are installed.

## How rpanelrev Works

### In Plain Terms

Time-series models look forward: an ARIMA or exponential smoothing model forecasts the values after the last observation. Many questions look backward instead: what were the values *before* the first observation (backcasting, e.g. to extend a short series of a new country or product to the past), or how does a series depend on its *future* values (leads). Reversing the order of the values within every series answers both with the usual tools: a model fitted to the reversed series forecasts the past, and its lags are leads of the original series.

`panelrev()` reverses the values of selected variables within every panel of a data set in long format, keeps the original variables (new variables with a prefix) or replaces them, and can restrict the reversal to a subset of the observations. It can then estimate a model on the reversed data in the same call, add its predictions as new variables and reverse these outputs back to the original time order, so that backcasts appear next to the observations they precede.

### Notation

| Symbol | Meaning | In the package |
|---|---|---|
| i | a panel: one combination of the grouping dimensions | all `dimensions` but the last |
| t = 1, …, T_i | time, ordered within panel i | the last of `dimensions` |
| S_i | the observations of panel i selected by the subset (all by default) | `rows` |
| x_{i,t} | a variable to reverse | `vars` |
| x̃_{i,t} | the reversed variable: x̃_{i,t} = x_{i, τ(t)}, where τ reverses the order of S_i | `paste0(prefix, var)`, or `var` with `replace = TRUE` |
| ŷ, e, s | linear prediction, residual and standard error of the prediction | `predict = c(xb = , residuals = , stdp = )` |

### The Algorithm

1. **Panels and time order.** The last of the dimensions is the time dimension, the others define the panels; every combination must identify one observation, and the dimensions must not be missing. Groups are formed from tuples of integer codes matched exactly on the values (not from pasted labels), so keys that print alike stay separate. Within every panel, the observations are ordered by time and restricted to the subset S_i.
2. **Reversal.** Within S_i, the k-th observation receives the value of the k-th observation from the end: for T observations, x̃_t = x_{T+1−t}. Observations outside S_i and panels with one selected observation keep their values. Reversing twice returns the original values.
3. **Storage.** The reversed values are stored as new variables named prefix + variable (prefix `rev_` by default; an error if they exist) or replace the variables.
4. **Pre-estimation.** `preestimation(data)` may transform the reversed data (e.g. create lags, which are leads of the original series).
5. **Estimation.** `estimate(formula = formula, data = data, ...)` estimates a model on the reversed data (e.g. `lm`, `glm`). A message reminds once per session that lags are leads of the original series.
6. **Post-estimation.** `postestimation(data, model)` may add variables or replace the model; it returns the data alone or `list(data = , model = )`.
7. **Predictions.** The linear prediction ŷ = x′β̂ (*xb*, `predict()`), the residual e = y − ŷ (*residuals*; a factor response is 0 for its baseline level and 1 otherwise, a logical response 0/1) and the standard error of the linear prediction (*stdp*, `predict(se.fit = TRUE)`) are added, as Stata's `predict` does.
8. **Restore.** With `restore = TRUE`, the reversed variables, the predictions and every variable added by the pre- and post-estimation are reversed back within the same panels and subset.

### Backcasting

A forecast h periods after the end of the reversed series is a backcast h periods before the start of the original one. Two routes give it:

- **rpanelrev**: reverse, estimate, predict and restore in one call; the backcasts of the periods before the sample need rows for these periods (Example 7).
- **rpanelauto**: `panelauto(..., reverse = TRUE)` estimates every series of a panel in reverse time order, and `panelauto_forecast()` returns the backcasts directly, with step 1 the period before the first observation.

## Examples

The examples use the first three firms of the Grunfeld investment data (`company`, `year` 1935–1954, `invest`, `mvalue`, `kstock`), which the package ships as `extdata/grunfeld.csv` (ten firms; Stata's `webuse grunfeld`). Examples 3 and 7 reproduce Examples 4 and 5 of the help file of Stata's [`xtrevu`](https://github.com/econcz/stata-xtrevu) (the same coefficients, predictions and backcasts); Examples 1, 2 and 5 correspond to its Example 1 (`prefix()`, `if` and `in`, `replace`), and Example 6 to its Example 3 (pre- and post-estimation).

### 1. Quick Example

```r
library(rpanelrev)
d <- read.csv(system.file("extdata", "grunfeld.csv", package = "rpanelrev"))
d <- d[d$company <= 3, ]
r <- panelrev(d, "invest", c("company", "year"))
r
r$data[19:21, c("company", "year", "invest", "rev_invest")]
```

```text
panelrev: 1 variable(s) reversed along 'year' in 3 group(s); 60 of 60 observations reversed
  variables:   invest
  stored as:   rev_invest
  model:       none
   company year invest rev_invest
19       1 1953 1304.4      391.8
20       1 1954 1486.7      317.6
21       2 1935  209.9      459.3
```

### 2. A Subset of the Observations: `rows`

```r
panelrev(d, "invest", c("company", "year"), rows = year >= 1940)
```

```text
panelrev: 1 variable(s) reversed along 'year' in 3 group(s); 45 of 60 observations reversed
```

`rows` is a logical vector or an expression evaluated in `data` (Stata's `if` and `in`); observations outside it keep their values. It is not called `subset`, an argument of many estimators.

### 3. Estimation, Predictions and Restore

```r
r <- panelrev(d, c("invest", "mvalue"), c("company", "year"),
              estimate = lm, formula = rev_invest ~ rev_mvalue,
              predict = c(xb = "yhat", residuals = "e", stdp = "se"),
              restore = TRUE)
r
coef(r$model)
head(r$data, 3)
```

```text
panelrev: the data are reversed in time, so lags in the model are leads of the original series (and leads are lags).
panelrev: 2 variable(s) reversed along 'year' in 3 group(s); 60 of 60 observations reversed
  variables:   invest, mvalue
  stored as:   rev_invest, rev_mvalue
  predictions: xb -> yhat, residuals -> e, stdp -> se
  restored to the original time order: rev_invest, rev_mvalue, yhat, e, se
  model:       lm
(Intercept)  rev_mvalue
-65.2923106   0.1596535
  company year invest mvalue kstock rev_invest rev_mvalue     yhat         e       se
1       1 1935  317.6 3078.5    2.8      317.6     3078.5 426.2011 -108.6011 26.67777
2       1 1936  391.8 4661.7   52.6      391.8     4661.7 678.9646 -287.1646 46.82083
3       1 1937  410.6 5387.1  156.9      410.6     5387.1 794.7773 -384.1773 59.74072
```

The same in Stata: `xtrevu invest mvalue, prefix(rev_) xb(yhat) residuals(e) stdp(se) restore: regress rev_invest rev_mvalue`.

### 4. The Model Summary: `summary()`

```r
summary(r)
```

```text
panelrev: 2 variable(s) reversed along 'year' in 3 group(s); 60 of 60 observations reversed
  ...
  model:       lm

Model (lags are leads of the original series):

Coefficients:
             Estimate Std. Error t value Pr(>|t|)
(Intercept) -65.29231   61.79083  -1.057    0.295
rev_mvalue    0.15965    0.02042   7.818 1.24e-10 ***

Residual standard error: 200 on 58 degrees of freedom
Multiple R-squared:  0.5131,	Adjusted R-squared:  0.5047
```

### 5. Replacing the Variables: `replace = TRUE`

```r
once  <- panelrev(d, "invest", c("company", "year"), replace = TRUE)$data
twice <- panelrev(once, "invest", c("company", "year"), replace = TRUE)$data
identical(twice$invest, d$invest)
```

```text
[1] TRUE
```

### 6. Pre- and Post-Estimation

```r
r <- panelrev(d, "invest", c("company", "year"),
              estimate = function(formula, data) lm(formula, data = data),
              formula = rev_invest ~ 1,
              postestimation = function(data, model) {
                data$flag <- data$year > 1950
                data                       # the data alone: the model is kept
              },
              restore = TRUE)
attr(r, "panelrev")$restored
```

```text
[1] "rev_invest" "flag"
```

### 7. Backcasting a Period Before the Sample

```r
d0 <- d[d$year == 1935, ]; d0$year <- 1934; d0$invest <- NA   # rows for 1934
d1 <- rbind(d0, d); d1 <- d1[order(d1$company, d1$year), ]
lag1 <- function(data) {                                      # sorted by company, year
  data$lag_rev <- ave(data$rev_invest, data$company,
                      FUN = function(v) c(NA, head(v, -1)))
  data
}
r <- panelrev(d1, "invest", c("company", "year"), preestimation = lag1,
              estimate = lm, formula = rev_invest ~ lag_rev,
              predict = c(xb = "backcast"), restore = TRUE)
coef(r$model)
r$data[r$data$year %in% c(1934, 1935), c("company", "year", "invest", "backcast")]
```

```text
(Intercept)     lag_rev
  42.450103    0.817221
    company year invest  backcast
1         1 1934     NA 301.99946
110       1 1935  317.6 362.63724
21        2 1934     NA 213.98476
211       2 1935  209.9 332.80867
41        3 1934     NA  69.50011
411       3 1935   33.1  79.22504
```

After the reversal, the empty 1934 rows are the last periods of the reversed series; the lag of the reversed series (a lead of the original one) predicts them, and `restore = TRUE` moves the predictions back to 1934. Stata gives the same backcasts with `xtrevu invest, prefix(r_) xb(backcast) restore: regress r_invest L.r_invest`.

### 8. Panel Data Objects

```r
library(plm)
p <- pdata.frame(subset(Grunfeld, firm <= 3), index = c("firm", "year"))
r <- panelrev(p, "inv")                 # dimensions from the index: firm, year
```

For a `pdata.frame`, a `tsibble` (its key and index) or a keyed `data.table` (its key), `dimensions` can be left out.

## User Reference

```r
panelrev(data, vars, dimensions, replace = FALSE, prefix = "rev_",
         preestimation = NULL, estimate = NULL, formula = NULL,
         postestimation = NULL, ..., rows = NULL, predict = NULL,
         overwrite = FALSE, restore = FALSE)
```

**Arguments:**
`data` : *data frame*<br>
the data in long format (a `pdata.frame`, `tsibble` or `data.table` is accepted).

`vars` : *character*<br>
the variables to reverse (unique, not dimensions).

`dimensions` : *character*<br>
the grouping dimensions followed by the time dimension; may be omitted for panel data objects (see Example 8).

`replace` : *logical*, default = `FALSE`<br>
replace the variables instead of creating new ones.

`prefix` : *character*, default = `"rev_"`<br>
prefix of the new variables; they must not exist (with `replace = FALSE`).

`preestimation` : *function* or `NULL`<br>
a function of the data returning a data frame.

`estimate` : *function* or `NULL`<br>
an estimator called as `estimate(formula = formula, data = data, ...)`.

`formula` : *formula* or `NULL`<br>
required with `estimate` and not allowed without it; the actual formula is stored in the call of the model.

`postestimation` : *function* or `NULL`<br>
a function of `(data, model)` returning the data alone or `list(data = , model = )`.

`...`<br>
further arguments of `estimate`.

`rows` : *logical* or *expression*, default = `NULL`<br>
the observations to reverse (missing values count as `FALSE`).

`predict` : *character* or `NULL`<br>
`"xb"`, `"residuals"` and `"stdp"`, each at most once; names give the variable names, e.g. `c(xb = "yhat")`; requires `estimate`.

`overwrite` : *logical*, default = `FALSE`<br>
allow the predictions to replace existing variables (Stata's `force`).

`restore` : *logical*, default = `FALSE`<br>
reverse the outputs back to the original time order; requires the returned data to keep the rows and dimensions.

**Value:**
an object of class `"panelrev"`: a list with `data` and `model`, and the attribute `"panelrev"` with `vars`, `output_vars`, `dimensions`, `groups`, `reversed`, `observations`, `predictions` and `restored`. `print()` gives a summary, `summary()` adds the summary of the model.

## Warnings and Troubleshooting

| Message | Cause and remedy |
|---|---|
| *panelrev: the data are reversed in time, so lags in the model are leads of the original series (and leads are lags).* | shown once per session when a model is estimated. |
| *Variables not found in 'data': …*, *Dimension variables not found in 'data': …* | misspelled names. |
| *'dimensions' must be supplied unless 'data' is a pdata.frame, a tsibble or a keyed data.table* | give `dimensions`. |
| *Each combination of dimension variables must identify a unique observation.* | duplicate keys; add a dimension. |
| *The following output variables already exist: …* | use `replace = TRUE` or another `prefix`. |
| *'formula' must be supplied when 'estimate' is used.*, *'predict' requires 'estimate'.* | incomplete estimation arguments. |
| *The following prediction variables already exist: …* | use `overwrite = TRUE` or other names. |
| *'restore = TRUE' requires the returned data to keep the rows and the dimension variables of 'data'.* | a pre- or post-estimation function dropped or reordered rows. |

## Correspondence with R, Python, Julia and Stata

| Feature | R (rpanelrev 1.1.0) | Python (pypanelrev 1.1.0) | Julia (PanelRev.jl 1.1.0) | Stata (xtrevu 1.2.0) |
|---|---|---|---|---|
| reverse within panels | `panelrev(data, vars, dimensions)` | `panelrev(data, vars, dimensions)` | `panelrev(data, vars, dimensions)` | `xtrevu varlist` (after `xtset`) |
| new variables / in place | `prefix`, `replace` | `prefix`, `replace` | `prefix`, `replace` | `prefix()`, `replace` |
| subset | `rows` | `rows` | `rows` | `if`, `in` |
| dimensions from the data | pdata.frame, tsibble, keyed data.table | named MultiIndex | — | `xtset` / `tsset` |
| pre-/post-estimation | functions | functions | functions | `preestimation()`, `postestimation()` |
| estimation | `estimate`, `formula`, `...` | `estimate`, `formula`, `**kwargs` | `estimate`, `formula`, `kwargs...` | `: stata_cmd` |
| predictions | `predict = c(xb =, residuals =, stdp =)` | `predict={"xb": …}` | `predict = ["xb" => …]` | `xb()`, `residuals()`, `stdp()`, `type()` |
| replace predictions | `overwrite` | `overwrite` | `overwrite` | `force` |
| restore | `restore` | `restore` | `restore` | `restore` |

The results of Examples 3 and 7 agree in all four languages to every printed digit; the Python and Julia test suites assert agreement with R to 10⁻⁶.

## Limitations

- *stdp* requires a model whose `predict()` supports `se.fit = TRUE`.
- The reversal does not create rows: backcasts of periods before the sample need rows for them (Example 7), or use `rpanelauto::panelauto(reverse = TRUE)`.

## Citing

Bolotov, I. (2026). *rpanelrev: Reverse the Order of Values of Time Series and Multidimensional Panels*. R package version 1.1.0. <https://github.com/econcz/rpanelrev>

## Acknowledgments

The preparation of version 1.1.0 — code changes, tests and documentation — was assisted by Claude (Anthropic), an AI assistant.

## License

MIT © Ilya Bolotov. See [LICENSE](LICENSE).
