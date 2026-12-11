#' Reverse the Order of Values of Time Series and Multidimensional Panels
#'
#' Reverses the values of selected variables along the last dimension of a
#' data frame. Reversal is performed separately for every combination of the
#' preceding dimensions, while all dimension variables remain unchanged.
#'
#' The reversed values can either replace the original variables or be stored
#' in new variables constructed by adding a prefix to the original variable
#' names. Optional pre-estimation, estimation, and post-estimation functions
#' can be evaluated after the reversal, predictions can be added to the data,
#' and all outputs can be reversed back to the original time order.
#'
#' @param data data frame
#'   Input data containing the dimension variables and the variables to be
#'   reversed. A \code{plm::pdata.frame}, a \code{tsibble::tsibble} or a keyed
#'   \code{data.table} is also accepted; its panel structure is used when
#'   \code{dimensions} is missing.
#'
#' @param vars character vector
#'   Names of the variables whose values are to be reversed.
#'
#' @param dimensions character vector, optional
#'   Names of the variables that uniquely identify observations. The last
#'   variable specifies the dimension along which values are reversed, while
#'   all preceding variables define independent groups. When missing, the
#'   dimensions are read from the index of a \code{pdata.frame}, the key and
#'   index of a \code{tsibble}, or the key of a \code{data.table}.
#'
#' @param replace logical scalar, default = \code{FALSE}
#'   If \code{TRUE}, the original variables are overwritten with their reversed
#'   values. If \code{FALSE}, new variables are created using \code{prefix}.
#'
#' @param prefix character scalar, default = \code{"rev_"}
#'   Prefix added to the names of reversed variables when
#'   \code{replace = FALSE}.
#'
#' @param rows logical vector, expression or \code{NULL}, default =
#'   \code{NULL}
#'   Observations within which the values are reversed, the equivalent of
#'   Stata's \code{if} and \code{in}. A logical vector with one element per
#'   row, or an expression evaluated in \code{data} (for example
#'   \code{year >= 2000}); missing values count as \code{FALSE}. Values outside
#'   these rows are left unchanged (and copied to the prefixed variables).
#'   \code{NULL} (also through a variable) selects all observations. It is not
#'   called \code{subset}, an argument of many estimators that \code{...}
#'   would otherwise pass on. Like \code{predict}, \code{overwrite} and
#'   \code{restore}, it follows \code{...} and must be named.
#'
#' @param preestimation function or \code{NULL}, default = \code{NULL}
#'   Function evaluated after the selected variables have been reversed and
#'   before estimation. The function must accept the transformed data frame as
#'   its first argument and return a data frame. The returned data frame is
#'   subsequently passed to \code{estimate}.
#'
#' @param estimate function or \code{NULL}, default = \code{NULL}
#'   Estimation function evaluated after reversal and, when supplied,
#'   \code{preestimation}. The function must accept named arguments
#'   \code{data} and \code{formula}, as well as any additional arguments
#'   supplied through \code{...}. Examples include \code{stats::lm} and
#'   \code{stats::glm}.
#'
#' @param formula formula or \code{NULL}, default = \code{NULL}
#'   Model formula passed to \code{estimate}. Required when an estimation
#'   function is supplied.
#'
#' @param postestimation function or \code{NULL}, default = \code{NULL}
#'   Function evaluated after estimation, or after reversal and
#'   \code{preestimation} when \code{estimate} is \code{NULL}. The function
#'   must accept the transformed data frame as its first argument and the
#'   fitted model (\code{NULL} without \code{estimate}) as its second argument.
#'   It must return either a data frame (the transformed data; the fitted
#'   model is kept) or the final result as a named list containing components
#'   \code{data} and \code{model}. The function may add predictions,
#'   residuals, standard errors, or other post-estimation quantities to the
#'   transformed data frame.
#'
#' @param predict character vector or \code{NULL}, default = \code{NULL}
#'   Predictions added to the data after \code{postestimation}, the equivalent
#'   of Stata's \code{xb()}, \code{residuals()} and \code{stdp()}: any of
#'   \code{"xb"} (the linear prediction, \code{stats::predict(model, newdata)}),
#'   \code{"residuals"} (the response minus \code{xb}) and \code{"stdp"} (the
#'   standard error of \code{xb}, from \code{se.fit = TRUE}). For a factor
#'   response, the response is coded 0 for the baseline level and 1
#'   otherwise, and a logical response as 0/1, as \code{glm} codes a binomial
#'   response; the baseline is the first level present in the model frame of
#'   the fitted model (unused levels are dropped, as \code{glm} does).
#'   \code{xb} is on the scale of the default \code{predict} method (the link
#'   scale for \code{glm}), so \code{"residuals"} is the coded response minus
#'   \code{xb} on that scale, not a response residual. All predictions are
#'   computed from the data before any of them is written. The elements may
#'   be named with the type and valued with the variable name, for example
#'   \code{c(xb = "yhat", residuals = "e")}; unnamed elements use the type as
#'   the variable name. Predictions are computed for every row, including rows
#'   not used in the estimation. Requires \code{estimate}.
#'
#' @param overwrite logical scalar, default = \code{FALSE}
#'   If \code{TRUE}, the variables named in \code{predict} may overwrite
#'   existing variables (Stata's \code{force}).
#'
#' @param restore logical scalar, default = \code{FALSE}
#'   If \code{TRUE}, the reversed variables, the predictions (also when they
#'   overwrite existing variables) and every variable added by
#'   \code{preestimation} or \code{postestimation} are reversed back to the
#'   original time order at the end, each once, within the same groups and
#'   \code{rows}. Use it to obtain backcasts, fitted values and residuals
#'   aligned with the original data. The returned data must then keep the
#'   rows and the dimension variables of \code{data}.
#'
#' @param ... Optional.
#'   Additional arguments passed to \code{estimate}.
#'
#' @return
#' An object of class \code{"panelrev"}: a named list containing at least the
#' following components:
#' \describe{
#'   \item{\code{data}}{
#'     The transformed data frame after reversal and, when supplied,
#'     application of \code{preestimation}, \code{postestimation},
#'     \code{predict} and \code{restore}.
#'   }
#'   \item{\code{model}}{
#'     The object returned by \code{estimate}, or the model component returned
#'     by \code{postestimation}. If no estimation function is supplied, this
#'     component is \code{NULL}.
#'   }
#' }
#' The attribute \code{"panelrev"} records the variables, dimensions, numbers of
#' groups and reversed observations, the predictions and whether the outputs
#' were restored. It has \code{print} and \code{summary} methods.
#'
#' @details
#' The final variable in \code{dimensions} determines the ordering along which
#' the selected variables are reversed. All preceding dimension variables
#' define independent groups.
#'
#' For example, with
#'
#' \preformatted{
#' dimensions = c("country", "sector", "year")
#' }
#'
#' reversal is performed along \code{year}, separately for each
#' country-sector combination.
#'
#' The dimension variables themselves are not modified, and the original row
#' order of \code{data} is preserved.
#'
#' Missing values in variables listed in \code{vars} are treated as ordinary
#' values and therefore participate in the reversal. Missing values in
#' dimension variables are not permitted.
#'
#' Each combination of the dimension variables must uniquely identify one
#' observation.
#'
#' The order of operations is:
#'
#' \enumerate{
#'   \item Reverse the selected variables (within \code{rows}).
#'   \item Apply \code{preestimation} to the transformed data.
#'   \item Evaluate \code{estimate}.
#'   \item Apply \code{postestimation} to the transformed data and fitted model.
#'   \item Add the \code{predict} variables.
#'   \item With \code{restore = TRUE}, reverse the outputs back.
#' }
#'
#' The \code{preestimation} function must return a data frame. The
#' \code{postestimation} function must return either a data frame or the
#' complete final result as a named list containing \code{data} and
#' \code{model}. This allows predictions, residuals, standard errors, and
#' other post-estimation quantities to be added to the transformed data.
#'
#' Because the data are reversed in time, lags in the estimated model are
#' leads of the original series, and leads are lags. A message says so once
#' per session.
#'
#' When \code{replace = TRUE}, \code{preestimation}, \code{estimate}, and
#' \code{postestimation} use the overwritten variables. When
#' \code{replace = FALSE}, they should refer to the prefixed variable names.
#'
#' Version 1.1.0 of \pkg{rpanelrev} corresponds to version 1.1.0 of the
#' Python package \pkg{pypanelrev} and of the Julia package
#' \pkg{PanelRev.jl}, and to the Stata command \code{xtrevu} 1.2.0.
#'
#' @seealso
#' \code{\link[stats]{lm}},
#' \code{\link[stats]{glm}},
#' \code{\link[stats]{predict}}; the Stata command \code{xtrevu}
#' (\url{https://github.com/econcz/stata-xtrevu}), the Python package
#' \code{pypanelrev} (\url{https://github.com/econcz/pypanelrev}) and the
#' Julia package \code{PanelRev.jl}
#' (\url{https://github.com/econcz/PanelRev.jl}).
#'
#' @examples
#'   ## Example: reversal and linear estimation
#'
#'   data <- data.frame(
#'       country = rep(c("A", "B"), each = 3L),
#'       year    = rep(2020:2022, 2L),
#'       y       = c(10, 20, 30, 40, 50, 60),
#'       x       = c(1, 2, 3, 4, 5, 6)
#'   )
#'
#'   # create prefixed reversed variables
#'   result <- panelrev(
#'       data       = data,
#'       vars       = c("y", "x"),
#'       dimensions = c("country", "year"),
#'       prefix     = "rev_"
#'   )
#'   print(result$data)
#'   print(result$model)                                # NULL
#'
#'   # reverse only from 2021 on
#'   result <- panelrev(
#'       data       = data,
#'       vars       = "y",
#'       dimensions = c("country", "year"),
#'       rows       = year >= 2021
#'   )
#'   print(result$data)
#'
#'   # overwrite variables, estimate a linear model and add predictions
#'   result <- panelrev(
#'       data       = data,
#'       vars       = c("y", "x"),
#'       dimensions = c("country", "year"),
#'       replace    = TRUE,
#'       estimate   = stats::lm,
#'       formula    = y ~ x,
#'       predict    = c(xb = "yhat", residuals = "e", stdp = "se")
#'   )
#'   print(result)
#'   print(result$data)
#'   print(summary(result))
#'
#'   # the same, with the outputs reversed back to the original time order
#'   result <- panelrev(
#'       data       = data,
#'       vars       = c("y", "x"),
#'       dimensions = c("country", "year"),
#'       replace    = TRUE,
#'       estimate   = stats::lm,
#'       formula    = y ~ x,
#'       predict    = "xb",
#'       restore    = TRUE
#'   )
#'   print(result$data)
#'
#'   # pre-estimation, estimation, and a post-estimation data frame
#'   result <- panelrev(
#'       data       = data,
#'       vars       = c("y", "x"),
#'       dimensions = c("country", "year"),
#'       replace    = TRUE,
#'       preestimation = function(data) {
#'           data$x_squared <- data$x^2
#'           data
#'       },
#'       estimate = stats::lm,
#'       formula  = y ~ x + x_squared,
#'       postestimation = function(data, model) {
#'           data$fitted <- as.numeric(stats::fitted(model))
#'           data
#'       }
#'   )
#'   print(result$data)
#'
#'   ## Examples 4 and 5 of Stata's xtrevu: the first three firms of the
#'   ## Grunfeld investment data
#'   g <- utils::read.csv(system.file("extdata", "grunfeld.csv",
#'                                    package = "rpanelrev"))
#'   g <- g[g$company <= 3, ]
#'
#'   # xtrevu invest mvalue, prefix(rev_) xb(yhat) residuals(e) stdp(se)
#'   #   restore: regress rev_invest rev_mvalue
#'   r <- panelrev(g, c("invest", "mvalue"), c("company", "year"),
#'                 estimate = stats::lm, formula = rev_invest ~ rev_mvalue,
#'                 predict = c(xb = "yhat", residuals = "e", stdp = "se"),
#'                 restore = TRUE)
#'   stats::coef(r$model)    # -65.2923 and 0.1597
#'   head(r$data, 3)         # firm 1, 1935: yhat 426.2011, e -108.6011
#'
#'   # backcasting 1934: xtrevu invest, prefix(r_) xb(backcast) restore:
#'   #   regress r_invest L.r_invest
#'   g0 <- g[g$year == 1935, ]; g0$year <- 1934; g0$invest <- NA
#'   g1 <- rbind(g0, g); g1 <- g1[order(g1$company, g1$year), ]
#'   lag1 <- function(data) {
#'       data$lag_rev <- stats::ave(data$rev_invest, data$company,
#'                                  FUN = function(v) c(NA, utils::head(v, -1)))
#'       data
#'   }
#'   r <- panelrev(g1, "invest", c("company", "year"), preestimation = lag1,
#'                 estimate = stats::lm, formula = rev_invest ~ lag_rev,
#'                 predict = c(xb = "backcast"), restore = TRUE)
#'   r$data[r$data$year == 1934, ]   # 301.9995, 213.9848, 69.5001
#'
#' @export
panelrev <- function(data, vars, dimensions, replace=FALSE, prefix="rev_",
                     preestimation=NULL, estimate=NULL, formula=NULL,
                     postestimation=NULL, ..., rows=NULL, predict=NULL,
                     overwrite=FALSE, restore=FALSE) {
  # 'data' checks
  if (!is.data.frame(data))
    stop("'data' must be a data frame.",                        call. = FALSE)
  if (nrow(data)                                                      ==   0L)
    stop("'data' must contain at least one observation.",       call. = FALSE)
  # 'vars' checks
  if (missing(vars)            || !is.character(vars)                         ||
      length(vars)       == 0L || anyNA(vars)                                 ||
      any(vars           == ""))
    stop("'vars' must be a non-empty character vector of ",
         "variable names.",                                     call. = FALSE)
  if (anyDuplicated(vars))
    stop("'vars' must not contain duplicated variable names.",  call. = FALSE)
  if (length(missing_vars         <- setdiff(vars, names(data)))        >  0L)
    stop("Variables not found in 'data': ",
         paste(missing_vars,       collapse=", "),        ".",  call. = FALSE)
  # 'dimensions' checks (read from the panel structure when missing)
  if (missing(dimensions))
    dimensions                    <- panel_dimensions(data)
  if (!is.character(dimensions)                                               ||
      length(dimensions) == 0L || anyNA(dimensions)                           ||
      any(dimensions     == ""))
    stop("'dimensions' must be a non-empty character vector ",
         "of variable names.",                                  call. = FALSE)
  if (anyDuplicated(dimensions))
    stop("'dimensions' must not contain duplicated variable ",
         "names.",                                              call. = FALSE)
  if (length(missing_dimensions   <- setdiff(dimensions, names(data)))  >  0L)
    stop("Dimension variables not found in 'data': ",
         paste(missing_dimensions, collapse=", "),        ".",  call. = FALSE)
  if (length(overlapping_vars     <- intersect(vars,     dimensions))   >  0L)
    stop("Variables in 'vars' cannot also be dimension ",
         "variables: ",
         paste(overlapping_vars,   collapse=", "),        ".",  call. = FALSE)
  # observations checks
  if (anyNA(data[dimensions]))
    stop("Missing values are not permitted in dimension ",
         "variables.",                                          call. = FALSE)
  if (anyDuplicated(as.data.frame(lapply(as.data.frame(data)[dimensions], exact_codes))))
    stop("Each combination of dimension variables must ",
         "identify a unique observation.",                      call. = FALSE)
  # 'rows' (a logical vector or an expression evaluated in 'data')
  rows_expr                       <- substitute(rows)
  in_subset                       <- if (is.null(rows_expr)) NULL else
    eval(rows_expr, as.data.frame(data), parent.frame())
  if (is.null(in_subset))
    in_subset                     <- rep(TRUE, nrow(data))
  if (!is.logical(in_subset)   || length(in_subset)           != nrow(data))
    stop("'rows' must be NULL, a logical vector with one element per ",
         "row of 'data', or an expression evaluating to one.",  call. = FALSE)
  in_subset[is.na(in_subset)]     <- FALSE
  # arguments checks
  if (!is.logical(replace)     || length(replace)                     !=   1L ||
      is.na(replace))
    stop("'replace' must be either TRUE or FALSE.",             call. = FALSE)
  if (!replace                                                                &&
      (!is.character(prefix)   || length(prefix)                       !=   1L ||
       is.na(prefix)           || prefix == ""))
    stop("'prefix' must be a non-empty character string ",
         "when 'replace = FALSE'.",                             call. = FALSE)
  if (!is.null(preestimation)  && !is.function(preestimation))
    stop("'preestimation' must be NULL or a function.",         call. = FALSE)
  if (!is.null(estimate)       && !is.function(estimate))
    stop("'estimate' must be NULL or a function.",              call. = FALSE)
  if ( is.null(estimate)       && !is.null(formula))
    stop("'formula' cannot be supplied when 'estimate' ",
         "is NULL.",                                            call. = FALSE)
  if (!is.null(estimate)       &&  is.null(formula))
    stop("'formula' must be supplied when 'estimate' is used.", call. = FALSE)
  if (!is.null(formula)        && !inherits(formula, "formula"))
    stop("'formula' must be a formula.",                        call. = FALSE)
  if (!is.null(postestimation) && !is.function(postestimation))
    stop("'postestimation' must be NULL or a function.",        call. = FALSE)
  for (flag in c("overwrite", "restore")) {
    value                         <- get(flag)
    if (!is.logical(value)     || length(value) != 1L || is.na(value))
      stop("'", flag, "' must be either TRUE or FALSE.",        call. = FALSE)
  }
  predictions                     <- parse_predict(predict)
  if (length(predictions)      >  0L && is.null(estimate))
    stop("'predict' requires 'estimate'.",                      call. = FALSE)
  if (length(clash <- intersect(predictions, dimensions))           >  0L)
    stop("Prediction variables cannot be dimension variables: ",
         paste(clash, collapse=", "), ".",                       call. = FALSE)

  # parse vars
  output_vars                     <- if (replace)
    vars                       else
      paste0(prefix,  vars)
  if (anyDuplicated(output_vars))
    stop("The prefix produces duplicated output variable ",
         "names.",                                              call. = FALSE)
  if (!replace                                                                &&
      length(existing_vars <- intersect(output_vars, names(data)))      >  0L)
    stop("The following output variables already exist: ",
         paste(existing_vars, collapse = ", "),           ". ",
         "Use 'replace = TRUE' or choose another prefix.",      call. = FALSE)
  # parse dimensions: the rows of every group in time order, within 'rows'
  reversal_dimension              <- utils::tail(dimensions,  1L)
  group_dimensions                <- utils::head(dimensions, -1L)
  groups                          <- group_rows(as.data.frame(data),
                                                group_dimensions)
  time_values                     <- exact_codes(data[[reversal_dimension]])
  ordered_groups                  <- lapply(groups, function(group) {
    ordered                       <- group[order(time_values[group],
                                                 method="radix")]
    ordered[in_subset[ordered]]
  })
  # perform reverse
  result_data                     <- data
  for (i in seq_along(vars))      {
    result_data[[output_vars[[i]]]] <- reverse_values(data[[vars[[i]]]],
                                                      ordered_groups)
  }
  # apply the preestimation function (if provided)
  if (!is.null(preestimation))    {
    result_data                   <- preestimation(result_data)
    if (!is.data.frame(result_data))
      stop("'preestimation' must return a data frame.",         call. = FALSE)
  }
  # estimate the model (if provided)
  result_model                    <- NULL
  if (!is.null(estimate))         {
    lead_message()
    result_model                  <- estimate(formula=formula, data=result_data,
                                              ...)
    # store the actual formula in the call (not the placeholder 'formula')
    if (is.list(result_model)    && is.call(result_model$call)                &&
        !is.null(result_model$call$formula))
      result_model$call$formula   <- formula
  }
  # apply the postestimation function (if provided)
  result                          <- list(data=result_data, model=result_model)
  if (!is.null(postestimation))   {
    result                        <- postestimation(result_data,  result_model)
    # a data frame alone is the transformed data; the model is kept
    if (is.data.frame(result))
      result                      <- list(data=result, model=result_model)
    if (!is.list(result))
      stop("'postestimation' must return a data frame or a named ",
           "list containing 'data' and 'model'.",                call. = FALSE)
    if (!all(c("data", "model")   %in% names(result)))
      stop("'postestimation' must return a named list ",
           "containing 'data' and 'model'.",                     call. = FALSE)
    if (!is.data.frame(result$data))
      stop("The 'data' component returned by 'postestimation' ",
           "must be a data frame.",                              call. = FALSE)
  }
  # add the predictions (if requested)
  if (length(predictions)      >  0L)
    result$data                   <- add_predictions(result$data, result$model,
                                                     formula, predictions,
                                                     overwrite)
  # reverse the outputs back to the original time order (if requested)
  restored_vars                   <- character()
  if (restore)                    {
    if (nrow(result$data)      != nrow(data)                                  ||
        !all(dimensions %in% names(result$data))                              ||
        !identical(as.data.frame(result$data)[dimensions],
                   as.data.frame(data)[dimensions]))
      stop("'restore = TRUE' requires the returned data to keep the ",
           "rows and the dimension variables of 'data'.",       call. = FALSE)
    restored_vars                 <- setdiff(
      unique(c(output_vars, unname(predictions),
               setdiff(names(result$data), names(data)))),
      dimensions)
    for (var in restored_vars)
      result$data[[var]]          <- reverse_values(result$data[[var]],
                                                    ordered_groups)
  }

  # return the result
  attr(result, "panelrev")        <- list(
    vars=vars, output_vars=output_vars, dimensions=dimensions,
    groups=length(groups), reversed=sum(lengths(ordered_groups)),
    observations=nrow(data), predictions=predictions,
    restored=restored_vars)
  class(result)                   <- c("panelrev", "list")
  result
}

# the row indices of every combination of the grouping variables, grouped by
# tuples of integer codes (not by pasted labels, which can collide: "a.b"+"c"
# and "a"+"b.c"), in the lexical order of the values
# integer codes of a key column, ranked in the sort order of its values and
# matched exactly on them; integer64 values (package 'bit64') are compared on
# their exact decimal form, not on their bits read as doubles
exact_codes <- function(v) {
  if (inherits(v, "integer64")) {
    if (!isNamespaceLoaded("bit64"))
      stop("integer64 dimensions need the 'bit64' package to be loaded.",
           call. = FALSE)
    s                             <- as.character(v)
    u                             <- unique(s[!is.na(s)])
    neg                           <- startsWith(u, "-")
    mag                           <- sub("^-", "", u)
    u                             <- u[order(!neg,
      ifelse(neg, -nchar(mag), nchar(mag)),
      ifelse(neg, chartr("0123456789", "9876543210", mag), mag),
      method="radix")]
    return(match(s, u))
  }
  match(v, sort(unique(v)))
}

group_rows <- function(data, group_dimensions) {
  if (length(group_dimensions) == 0L) return(list(seq_len(nrow(data))))
  # match() on the sorted distinct values themselves: exact, also for values
  # that print alike (subsecond times, numbers one eps apart)
  codes                           <- lapply(data[group_dimensions], function(v)
    exact_codes(v))
  unname(split(seq_len(nrow(data)),
               do.call(interaction, c(unname(codes),
                                      list(drop=TRUE, lex.order=TRUE))),
               drop=TRUE))
}

# reverse the values of x within every group of row indices (in time order)
reverse_values <- function(x, ordered_groups) {
  y                               <- x
  for (rows in ordered_groups)
    if (length(rows)           >  1L)
      y[rows]                     <- x[rev(rows)]
  y
}

# the panel structure of a pdata.frame, tsibble or keyed data.table
panel_dimensions <- function(data) {
  if (inherits(data, "pdata.frame") && !is.null(index <- attr(data, "index")))
    return(names(index))
  if (inherits(data, "tbl_ts"))   {
    if (!requireNamespace("tsibble", quietly=TRUE))
      stop("The 'tsibble' package is required to read the dimensions of ",
           "a tsibble.",                                         call. = FALSE)
    return(c(tsibble::key_vars(data), tsibble::index_var(data)))
  }
  if (inherits(data, "data.table") && length(key <- attr(data, "sorted")))
    return(key)
  stop("'dimensions' must be supplied unless 'data' is a pdata.frame, a ",
       "tsibble or a keyed data.table.",                         call. = FALSE)
}

# 'predict' as a named character vector: type -> variable name
parse_predict <- function(predict) {
  if (is.null(predict))           return(character())
  if (!is.character(predict)   || length(predict) == 0L || anyNA(predict)    ||
      any(predict == ""))
    stop("'predict' must be NULL or a character vector of ",
         "\"xb\", \"residuals\" and \"stdp\".",                  call. = FALSE)
  types                           <- if (is.null(names(predict)))
    predict                    else
      ifelse(names(predict) == "", predict, names(predict))
  if (!all(types %in% c("xb", "residuals", "stdp")) || anyDuplicated(types))
    stop("'predict' must name each of \"xb\", \"residuals\" and ",
         "\"stdp\" at most once.",                               call. = FALSE)
  if (anyDuplicated(predict))
    stop("'predict' must use distinct variable names.",          call. = FALSE)
  stats::setNames(unname(predict), types)
}

# add xb, residuals and stdp (as Stata's predict) to 'data'
add_predictions <- function(data, model, formula, predictions, overwrite) {
  if (!overwrite               &&
      length(existing <- intersect(predictions, names(data)))         >  0L)
    stop("The following prediction variables already exist: ",
         paste(existing, collapse=", "), ". Use 'overwrite = TRUE' ",
         "or choose other names.",                               call. = FALSE)
  fit                             <- tryCatch(
    if ("stdp" %in% names(predictions))
      stats::predict(model, newdata=data, se.fit=TRUE) else
        list(fit=stats::predict(model, newdata=data)),
    error=function(e) stop("'predict' failed: ", conditionMessage(e),
                           call. = FALSE))
  xb                              <- as.numeric(fit$fit)
  if (length(xb)               != nrow(data))
    stop("'predict' did not return one prediction per row.",     call. = FALSE)
  # compute every requested output from the same data, then write them
  outputs                         <- lapply(names(predictions), function(type)
    switch(
      type,
      xb        = xb,
      stdp      = as.numeric(fit$se.fit),
      residuals = {
        if (length(formula)    <  3L)
          stop("'predict = \"residuals\"' requires a two-sided ",
               "formula.",                                       call. = FALSE)
        response_values(eval(formula[[2L]], as.data.frame(data),
                             environment(formula)), model) - xb
      }))
  for (i in seq_along(predictions))
    data[[predictions[[i]]]]      <- outputs[[i]]
  data
}

# the response as a number: a factor is 0 for its baseline level and 1
# otherwise, a logical is 0/1 (as glm codes a binomial response); the
# baseline is the first used level of the response in the model frame
response_values <- function(y, model=NULL) {
  if (is.factor(y))               {
    fitted                        <- tryCatch(
      stats::model.response(stats::model.frame(model)),
      error=function(e) NULL)
    baseline                      <- if (is.factor(fitted))
      levels(droplevels(fitted))[1L] else levels(droplevels(y))[1L]
    return(as.numeric(y != baseline))
  }
  if (is.logical(y))              return(as.numeric(y))
  if (!is.numeric(y))
    stop("'predict = \"residuals\"' requires a numeric, logical or ",
         "factor response.",                                     call. = FALSE)
  as.numeric(y)
}

# the reversal turns lags into leads: say so once per session
lead_message <- function() {
  if (!isTRUE(.rpanelrev$lead_message_shown)) {
    message("panelrev: the data are reversed in time, so lags in the ",
            "model are leads of the original series (and leads are lags).")
    .rpanelrev$lead_message_shown <- TRUE
  }
}
.rpanelrev <- new.env(parent=emptyenv())

#' @export
print.panelrev <- function(x, ...) {
  info                            <- attr(x, "panelrev")
  cat("panelrev: ", length(info$vars), " variable(s) reversed along '",
      utils::tail(info$dimensions, 1L), "' in ", info$groups, " group(s); ",
      info$reversed, " of ", info$observations, " observations reversed\n",
      sep="")
  cat("  variables:   ", paste(info$vars, collapse=", "), "\n", sep="")
  if (!identical(info$output_vars, info$vars))
    cat("  stored as:   ", paste(info$output_vars, collapse=", "), "\n", sep="")
  if (length(info$predictions))
    cat("  predictions: ", paste(paste0(names(info$predictions), " -> ",
                                        info$predictions), collapse=", "),
        "\n", sep="")
  if (length(info$restored))
    cat("  restored to the original time order: ",
        paste(info$restored, collapse=", "), "\n", sep="")
  cat("  model:       ", if (is.null(x$model)) "none" else
    class(x$model)[1L], "\n", sep="")
  invisible(x)
}

#' @export
summary.panelrev <- function(object, ...) {
  structure(list(info=attr(object, "panelrev"),
                 model=if (is.null(object$model)) NULL else
                   tryCatch(summary(object$model, ...),
                            error=function(e) object$model),
                 # the class of the estimated model, not of its summary
                 model_class=if (is.null(object$model)) NULL else
                   class(object$model)[1L]),
            class="summary.panelrev")
}

#' @export
print.summary.panelrev <- function(x, ...) {
  print.panelrev(structure(list(model=if (is.null(x$model_class)) NULL else
                                  structure(list(), class=x$model_class)),
                           panelrev=x$info))
  if (!is.null(x$model))          {
    cat("\nModel (lags are leads of the original series):\n")
    print(x$model, ...)
  }
  invisible(x)
}
