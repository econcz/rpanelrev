make_features_data <- function() {
  data.frame(
    country = rep(c("A", "B"), each=3L),
    year    = rep(2020:2022, 2L),
    y       = c(10, 20, 30, 40, 50, 60),
    x       = c(1, 2, 4, 3, 5, 9)
  )
}

test_that("rows reverses only the selected observations", {
  data   <- make_features_data()

  result <- panelrev(data, "y", c("country", "year"), rows=year >= 2021)
  expect_equal(result$data$rev_y, c(10, 30, 20, 40, 60, 50))

  result <- panelrev(data, "y", c("country", "year"),
                     rows=c(TRUE, TRUE, NA, FALSE, TRUE, TRUE))
  expect_equal(result$data$rev_y, c(20, 10, 30, 40, 60, 50))

  expect_error(panelrev(data, "y", c("country", "year"), rows=TRUE),
               "rows.*logical vector")
  expect_error(panelrev(data, "y", c("country", "year"), rows=year),
               "rows.*logical vector")
})

test_that("predict adds xb, residuals and stdp as Stata's predict", {
  data   <- make_features_data()

  result <- suppressMessages(panelrev(
    data, c("y", "x"), c("country", "year"), replace=TRUE,
    estimate=stats::lm, formula=y ~ x,
    predict=c(xb="yhat", residuals="e", stdp="se")))
  model  <- result$model
  fit    <- stats::predict(model, newdata=result$data, se.fit=TRUE)

  expect_equal(result$data$yhat, as.numeric(fit$fit))
  expect_equal(result$data$se,   as.numeric(fit$se.fit))
  expect_equal(result$data$e,    result$data$y - result$data$yhat)

  # unnamed types are used as variable names
  result <- suppressMessages(panelrev(
    data, c("y", "x"), c("country", "year"), replace=TRUE,
    estimate=stats::lm, formula=y ~ x, predict="xb"))
  expect_true("xb" %in% names(result$data))
  expect_equal(attr(result, "panelrev")$predictions, c(xb="xb"))
})

test_that("predict validates its arguments and respects overwrite", {
  data   <- make_features_data()

  expect_error(panelrev(data, "y", c("country", "year"), predict="xb"),
               "predict.*requires.*estimate")
  expect_error(suppressMessages(panelrev(
    data, c("y", "x"), c("country", "year"), replace=TRUE,
    estimate=stats::lm, formula=y ~ x, predict="fitted")),
    "predict.*xb.*residuals.*stdp")
  expect_error(suppressMessages(panelrev(
    data, c("y", "x"), c("country", "year"), replace=TRUE,
    estimate=stats::lm, formula=y ~ x, predict=c(xb="x"))),
    "prediction variables already exist")

  result <- suppressMessages(panelrev(
    data, c("y", "x"), c("country", "year"), replace=TRUE,
    estimate=stats::lm, formula=y ~ x, predict=c(xb="x"), overwrite=TRUE))
  expect_equal(result$data$x, as.numeric(stats::fitted(result$model)))
})

test_that("a message says once per session that lags are leads", {
  data   <- make_features_data()
  state  <- get(".rpanelrev", envir=asNamespace("rpanelrev"))
  state$lead_message_shown <- NULL

  expect_message(
    panelrev(data, c("y", "x"), c("country", "year"), replace=TRUE,
             estimate=stats::lm, formula=y ~ x),
    "lags in the model are leads")
  expect_no_message(
    panelrev(data, c("y", "x"), c("country", "year"), replace=TRUE,
             estimate=stats::lm, formula=y ~ x))
  # no estimation, no message
  state$lead_message_shown <- NULL
  expect_no_message(panelrev(data, "y", c("country", "year")))
})

test_that("restore reverses the outputs back to the original time order", {
  data   <- make_features_data()

  result <- suppressMessages(panelrev(
    data, c("y", "x"), c("country", "year"), replace=TRUE,
    estimate=stats::lm, formula=y ~ x, predict=c(xb="yhat", residuals="e"),
    restore=TRUE,
    postestimation=function(data, model) {
      data$position <- seq_len(nrow(data))
      data
    }))
  reversed <- suppressMessages(panelrev(
    data, c("y", "x"), c("country", "year"), replace=TRUE,
    estimate=stats::lm, formula=y ~ x, predict=c(xb="yhat", residuals="e")))

  # the variables are back to the original values
  expect_equal(result$data$y, data$y)
  expect_equal(result$data$x, data$x)
  # the predictions are aligned with the original observations
  expect_equal(result$data$yhat, reversed$data$yhat[c(3, 2, 1, 6, 5, 4)])
  expect_equal(result$data$e,    result$data$y - result$data$yhat)
  expect_equal(result$data$position, c(3, 2, 1, 6, 5, 4))
  expect_setequal(attr(result, "panelrev")$restored,
                  c("y", "x", "yhat", "e", "position"))

  expect_error(panelrev(
    data, "y", c("country", "year"), restore=TRUE,
    postestimation=function(data, model) data[-1L, ]),
    "restore.*rows and the dimension variables")
})

test_that("dimensions are read from a keyed data.table, tsibble or pdata.frame", {
  data   <- make_features_data()
  expect_error(panelrev(data, "y"), "dimensions.*must be supplied")

  skip_if_not_installed("data.table")
  table  <- data.table::as.data.table(data)
  data.table::setkeyv(table, c("country", "year"))
  result <- panelrev(table, "y")
  expect_equal(result$data$rev_y, c(30, 20, 10, 60, 50, 40))
})

test_that("dimensions are read from a tsibble", {
  skip_if_not_installed("tsibble")
  data   <- tsibble::as_tsibble(make_features_data(), key=country, index=year)
  result <- panelrev(data, "y")
  expect_equal(result$data$rev_y, c(30, 20, 10, 60, 50, 40))
})

test_that("dimensions are read from a pdata.frame", {
  skip_if_not_installed("plm")
  data   <- plm::pdata.frame(make_features_data(), index=c("country", "year"))
  result <- panelrev(data, "y")
  expect_equal(as.numeric(result$data$rev_y), c(30, 20, 10, 60, 50, 40))
})

test_that("the result has class panelrev with print and summary methods", {
  data   <- make_features_data()
  result <- suppressMessages(panelrev(
    data, c("y", "x"), c("country", "year"), replace=TRUE,
    estimate=stats::lm, formula=y ~ x, predict="xb"))

  expect_s3_class(result, "panelrev")
  expect_output(print(result), "2 variable\\(s\\) reversed along 'year'")
  expect_output(print(result), "predictions: xb -> xb")
  expect_output(print(summary(result)), "lags are leads")
  expect_s3_class(summary(result), "summary.panelrev")

  info   <- attr(result, "panelrev")
  expect_equal(info$groups, 2L)
  expect_equal(info$reversed, 6L)
})
