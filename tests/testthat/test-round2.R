# Regressions of the external release review, round 2 (B2, P6, P7)

test_that("B2 close numeric groups retain their rows", {
  keys <- c(1, 1 + .Machine$double.eps)
  d <- data.frame(g=rep(keys, each=2), t=rep(1:2, 2), y=1:4)
  expect_identical(rpanelrev::panelrev(d,"y",c("g","t"))$data$rev_y, c(2L,1L,4L,3L))
})

test_that("B2 subsecond groups retain their rows", {
  keys <- as.POSIXct("2020-01-01", tz="UTC") + c(0, 0.1)
  d <- data.frame(g=rep(keys, each=2), t=rep(1:2, 2), y=1:4)
  expect_identical(rpanelrev::panelrev(d,"y",c("g","t"))$data$rev_y, c(2L,1L,4L,3L))
})

test_that("P6 residual response coding follows the fitted binomial baseline", {
  d <- data.frame(t=1:6,y=factor(rep(c("A","B"),3),levels=c("unused","A","B")))
  x <- suppressMessages(rpanelrev::panelrev(d,"y","t",replace=TRUE,estimate=glm,formula=y~1,
                family=binomial(),predict=c("xb","residuals")))
  expect_equal(x$data$residuals, unname(x$model$y)-x$data$xb)
})

test_that("P7 help does not reverse the subtraction in its residual definition", {
  skip_if_not("rpanelrev" %in% rownames(utils::installed.packages()),
              "the Rd database needs the installed package")
  rd <- tools::Rd_db("rpanelrev")[["panelrev.Rd"]]
  help <- paste(capture.output(tools::Rd2txt(rd)), collapse=" ")
  expect_false(grepl("residuals in that scale minus the coded response",
                     gsub("[[:space:]]+", " ", help), fixed=TRUE))
})
