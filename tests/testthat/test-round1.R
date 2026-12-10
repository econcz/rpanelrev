# Regressions of the external release review, round 1 (P1-P5, B1)

test_that("B1 grouping keys retain tuple identity", {
  d <- data.frame(a=c("a.b","a"), b=c("c","b.c"), t=1:2, y=1:2)
  expect_identical(panelrev(d,"y",c("a","b","t"))$data$rev_y, d$y)
})
test_that("P1 restored predictions include overwritten columns", {
  d <- data.frame(t=1:4, y=c(1,4,9,16), fit=0)
  x <- suppressMessages(panelrev(d,"y","t",replace=TRUE,estimate=lm,formula=y~t,
                predict=c(xb="fit"),overwrite=TRUE,restore=TRUE))
  expect_equal(x$data$fit,rev(unname(fitted(x$model))))
})
test_that("P2 writing predictions preserves the response for residuals", {
  d <- data.frame(t=1:4,y=c(1,4,9,16))
  x <- suppressMessages(panelrev(d,"y","t",replace=TRUE,estimate=lm,formula=y~t,
                predict=c(xb="y",residuals="e"),overwrite=TRUE))
  expect_equal(x$data$e,unname(residuals(x$model)))
})
test_that("P3 1.0.0 positional preestimation remains callable", {
  d <- data.frame(t=1:2,y=1:2)
  x <- panelrev(d,"y","t",FALSE,"rev_",function(d) transform(d,z=1))
  expect_true("z" %in% names(x$data))
})
test_that("P4 NULL rows passed through a variable selects all rows", {
  d <- data.frame(t=1:2,y=1:2)
  selection <- NULL
  expect_identical(panelrev(d,"y","t",rows=selection)$data$rev_y,2:1)
})
test_that("P5 binomial factor responses use the model response coding", {
  d <- data.frame(t=1:6,y=factor(c("no","yes","yes","no","yes","no")))
  x <- suppressMessages(panelrev(d,"y","t",replace=TRUE,estimate=glm,formula=y~1,
                family=binomial(),predict=c("xb","residuals")))
  expect_equal(x$data$residuals,unname(x$model$y)-x$data$xb)
})
