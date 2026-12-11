#' calculate area under a data curve with trapezoid rule
#' @param x x axis variable to integrate over
#' @param y y axis variable to calculate heights
#' @export
trapz <- function(x, y) {
  sum(diff(x) * (head(y, -1) + tail(y, -1)) / 2)
}

#' calculate cumulative area under a data curve with trapezoid rule
#' @param x x axis variable to integrate over
#' @param y y axis variable to calculate heights
#' @export
cumtrapz <- function(x, y) {
  c(0, cumsum(diff(x) * (head(y, -1) + tail(y, -1)) / 2))
}
