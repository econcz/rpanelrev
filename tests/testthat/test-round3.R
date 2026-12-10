# Regressions of the external release review, round 3 (B3)

test_that("B3 integer64 panel keys are matched exactly", {
  skip_if_not_installed("bit64")
  d <- data.frame(t=rep(1:2, 2), y=1:4)
  d$g <- bit64::as.integer64(rep(c(-1, -2), each=2))
  expect_identical(rpanelrev::panelrev(d,"y",c("g","t"))$data$rev_y, c(2L,1L,4L,3L))
  d$g <- bit64::as.integer64(rep(c("9007199254740992", "9007199254740993"), each=2))
  expect_identical(rpanelrev::panelrev(d,"y",c("g","t"))$data$rev_y, c(2L,1L,4L,3L))
  d$g <- bit64::as.integer64(rep(-1, 4))
  expect_error(rpanelrev::panelrev(d,"y",c("g","t")), "unique observation")
})
