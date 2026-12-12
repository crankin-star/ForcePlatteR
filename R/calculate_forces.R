#' Use the matrix cross product to calculate forces from channel inputs and a
#' calibration input file.
#'
#' @param df dataframe of channel inputs (including time)
#' @param S The calibration matrix
#' @param offset offset of channel inputs from zero.
#' @param correct_lbs_to_N multiply the resulting forces by 4.45 to convert pound forces to Newtons
#'
#' @returns a force_output object with forces and moments measured.
#' @export
calculate_forces <- function(df, S, offset = 0, correct_lbs_to_N = TRUE) {
  time <- df$Time
  df <- subset(df, select = -Time) |> as.matrix()

  df <- df - offset
  S <- as.matrix(S)

  result <- (df %*% t(S)) |> as.data.frame()

  if (correct_lbs_to_N){
    result <- result * 4.45
  }

  result <- cbind(time, result)
  colnames(result) <- c("Time", "Fx", "Fy", "Fz", "Mx", "My", "Mz")
  class(result) <- c("force_output", "data.frame")
  return(result)
}

#' Plotting for force_output objects
#' @param x the force_output object to plot
#' @param component Which component to plot. "forces" plots Fx,Fy,Fz. "moments" plots Mx,My,Mz. "all" plots both. An individual component plots just that component.
#' @param ... arguments passed to plot or matplot (then plot in turn)
#' @exportS3Method base::plot
#' @export
plot.force_output <- function(x, component = c("forces", "moments", "Fz", "Fx", "Fy", "Mz", "Mx", "My", "all"), ...) {
  component <- match.arg(component)
  time <- x$Time %||% x$time

  if (component == "forces") {
    matplot(x = time, y = x[, c("Fx", "Fy", "Fz")], type = "l", ylab = "Forces (N)", xlab = "Time (s)", ...)
  } else if (component == "moment") {
    matplot(x = time, y = x[, c("Mx", "My", "Mz")], type = "l", ylab = "Moments (Nm)", xlab = "Time (s)", ...)
  } else if (component == "all") {
    matplot(x = time, y = x[, c("Fx", "Fy", "Fz", "Mx", "My", "Mz")], type = "l", ylab = "Forces (N) and Moments (Nm)", xlab = "Time (s)", ...)
  } else {
    plot(x[["Time"]], x[[component]], type = "l", xlab = "Time (s)", ylab = component, ...)
  }
}
