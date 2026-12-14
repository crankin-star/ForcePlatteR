
# low-pass fft ------------------------------------------------------------

#' Apply a low-pass Fourier filter to a vector
#'
#' @param x vector or dataframe to be filtered
#' @param cutoff cutoff (in Hertz) to be applied when filtering
#' @export
low_pass_fourier <- function(x, cutoff = 60, ...) UseMethod("low_pass_fourier")

#' Apply a low-pass Fourier filter to a vector
#'
#' @param time a time vector
#' @param x a forces vector to be filtered
#' @param cutoff a number (in hertz) above which frequencies will be set to 0
#' @exportS3Method ForcePlatteR::low_pass_fourier
low_pass_fourier.default <- function(x, time, cutoff = 60) {
  X <- fft(as.vector(x))
  N <- length(time)
  f <- 1 / (time[2] - time[1])

  for (i in 1:((N + 1) / 2)) {
    if (f * i / N > cutoff) {
      X[i] <- 0
      X[N - i] <- 0
    }
  }

  x2 <- Re(fft(X, inverse = TRUE)) / length(X)

  output <- structure(
    x2,
    class = c("fft_filtered", "forces"),
    cutoff = cutoff,
    time = time
  )
  # class(output) <- "fft_filtered"
  # attributes(output)$cutoff = cutoff
  # attributes(output)$time = time

  return(output)
}

#' Apply a low-pass Fourier filter to a matrix or dataframe
#'
#' @param df a dataframe of values (including time) to be filtered
#' @param cutoff a number (in hertz) above which frequencies will be set to 0
#' @exportS3Method ForcePlatteR::low_pass_fourier
low_pass_fourier.data.frame <- function(df, cutoff = 60) {
  time <- df$Time %||% df$time
  data_cols <- df[, colnames(df) != "Time"] |> as.matrix()
  N <- length(time)
  f <- 1 / (time[2] - time[1])


  m <- mvfft(data_cols)

  N <- nrow(data_cols)
  i <- seq_len(ceiling((N + 1) / 2))

  idx <- i[f * i / N > cutoff]

  m[idx, ] <- 0
  m[N + 1 - idx, ] <- 0

  x2 <- fft(m, inverse = TRUE) |>
    Re() |>
    as.data.frame() / nrow(m)

  x2 <- cbind(time, x2)

  output <- structure(
    x2,
    class = c("fft_filtered_df", "force_output", "data.frame"),
    cutoff = cutoff
  )
  # class(output) <- c("fft_filtered_df", "data.frame")
  # attributes(output)$cutoff = cutoff

  return(output)
}

#' plot filtered data
#'
#' @param output The data to plot
#' @param ... other aesthetic information
#'
#' @exportS3Method base::plot
plot.fft_filtered <- function(output, ...) {
  cutoff <- attributes(output)$cutoff
  plot(
    x = attributes(output)$time,
    y = output,
    type = "l",
    main = glue::glue("cutoff={cutoff}"),
    ...
  )
}

#' plot filtered data
#'
#' @param output The data to plot
#' @param ... other aesthetic information
#'
#' @exportS3Method base::plot
plot.fft_filtered_df <- function(output, component = c("Fz", "Fx", "Fy", "Mz", "Mx", "My"), ...) {
  component <- match.arg(component)
  cutoff <- attributes(output)$cutoff
  plot(
    x = output$Time %||% output$time,
    y = output[, component],
    type = "l",
    main = glue::glue("cutoff={cutoff}"),
    ylab = component,
    xlab = "Time",
    ...
  )
}


# Butter filters ----------------------------------------------------------

#' Apply a Butterworth filter to a dataframe
#'
#' @param df The dataframe to filter (Time will be ignored)
#' @param sampling_frequency frames per second on the sensor
#' @param name description
#' @export
butter_filter <- function(df, sampling_frequency = 2500, frequency_cutoff = 100){
  # Create Butterworth filter
  bf <- signal::butter(4, frequency_cutoff / (sampling_frequency / 2), type = "low")

  time <- df$Time %||% df$time
  datacols <- df[, !colnames(df) %in% c("Time", "time")]
  datacols <- lapply(datacols, function(x) as.numeric(signal::filtfilt(bf, x)))

  df2 <- data.frame(Time = time, datacols)
  class(df2) <- c("bf_filtered_df", "forces", "data.frame")

  return(df2)
}
