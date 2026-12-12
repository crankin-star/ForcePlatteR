HE6x6_gui <- function() {
  HE6X6_ui <- shiny::fluidPage(
    shiny::titlePanel("Plot Z-Force Data"),
    shiny::sidebarLayout(
      shiny::sidebarPanel(
        shiny::fileInput("file", "Choose Force File", accept = ".au2"),
        shiny::fileInput("meta", "Choose Event Digitization File", accept = c(".xlsx", ".csv")),
        shiny::verbatimTextOutput("meta_status"),
        shiny::selectInput("xcol", "X-Axis Variable", choices = NULL),
        shiny::selectInput("ycol", "Y-Axis Variable", choices = NULL),
        shiny::hr(),
        shiny::radioButtons(
          "brush_mode",
          "Drag Action:",
          choices = c(
            "Zoom In" = "zoom",
            "Select Offset" = "offset",
            "Select Weight" = "weight",
            "Select Pre-Action Drift" = "pre_drift",
            "Select Post-Action Drift" = "post_drift"
          ),
          selected = "zoom"
        ),
        shiny::helpText("Select a mode above, then click and drag across the plot. Double-click anywhere to reset zoom."),
        shiny::fluidRow(
          shiny::column(6, shiny::actionButton("reset_zoom", "Reset Zoom", width = "100%")),
          shiny::column(6, shiny::actionButton("clear_regions", "Clear Regions", width = "100%"))
        ),
        shiny::hr(),
        shiny::strong("Saved Offset Range (Global Env):"),
        shiny::verbatimTextOutput("offset_coords"),
        shiny::strong("Saved Weight Range (Global Env):"),
        shiny::verbatimTextOutput("weight_coords"),
        shiny::strong("Saved Pre Drift Range (Global Env):"),
        shiny::verbatimTextOutput("pre_drift_coords"),
        shiny::strong("Saved Post Drift Range (Global Env):"),
        shiny::verbatimTextOutput("post_drift_coords"),
        shiny::hr(),
        shiny::downloadButton("download_forces", "Download Transformed Forces (.csv)", width = "100%")
      ),
      shiny::mainPanel(
        shiny::plotOutput(
          "plot",
          brush = shiny::brushOpts(id = "plot_brush", direction = "x", resetOnNew = TRUE),
          dblclick = "plot_dblclick"
        )
      )
    )
  )

  HE6X6_server <- function(input, output, session) {
    ranges <- shiny::reactiveValues(x = NULL)
    regions <- shiny::reactiveValues(
      offset = NULL,
      weight = NULL,
      pre_drift = NULL,
      post_drift = NULL
    )

    forcedata <- shiny::reactive({
      shiny::req(input$file)

      headers <- c("Useless", "Time", "Ch.00", "Ch.01", "Ch.02", "Ch.03", "Ch.04", "Ch.05", "Ch.06", "Ch.07")

      readr::read_delim(
        input$file$datapath,
        delim = "\t",
        skip = 12,
        col_names = headers,
        show_col_types = FALSE
      ) %>%
        plotly::select(-Useless)
    })


    # Read metadata file and save directly to Global Env
    shiny::observeEvent(input$meta, {
      shiny::req(input$meta)
      ext <- tools::file_ext(input$meta$datapath)

      if (ext == "xlsx") {
        eventDig <- readxl::read_excel(input$meta$datapath, col_names = TRUE)
      } else {
        eventDig <- readr::read_csv(input$meta$datapath, col_names = TRUE, show_col_types = FALSE)
      }

      metadata_df <<- as.data.frame(eventDig)
    })

    shiny::observeEvent(input$file, {
      shiny::req(input$file)

      trial_name <<- tools::file_path_sans_ext(input$file$name)
    })

    shiny::observeEvent(forcedata(), {
      cols <- names(forcedata())
      shiny::updateSelectInput(session, "xcol", choices = cols, selected = "Time")
      shiny::updateSelectInput(session, "ycol", choices = cols, selected = "Ch.00")
      ranges$x <- NULL
      regions$offset <- NULL
      regions$weight <- NULL
      regions$pre_drift <- NULL
      regions$post_drift <- NULL
    })

    # Handle drag-to-brush
    shiny::observeEvent(input$plot_brush, {
      shiny::req(input$plot_brush)

      if (input$brush_mode == "zoom") {
        ranges$x <- c(input$plot_brush$xmin, input$plot_brush$xmax)
      } else if (input$brush_mode == "offset") {
        regions$offset <- c(input$plot_brush$xmin, input$plot_brush$xmax)
        min_x_offset <<- input$plot_brush$xmin
        max_x_offset <<- input$plot_brush$xmax
      } else if (input$brush_mode == "weight") {
        regions$weight <- c(input$plot_brush$xmin, input$plot_brush$xmax)
        min_x_weight <<- input$plot_brush$xmin
        max_x_weight <<- input$plot_brush$xmax
      } else if (input$brush_mode == "pre_drift") {
        regions$pre_drift <- c(input$plot_brush$xmin, input$plot_brush$xmax)
        min_x_pre_drift <<- input$plot_brush$xmin
        max_x_pre_drift <<- input$plot_brush$xmax
      } else if (input$brush_mode == "post_drift") {
        regions$post_drift <- c(input$plot_brush$xmin, input$plot_brush$xmax)
        min_x_post_drift <<- input$plot_brush$xmin
        max_x_post_drift <<- input$plot_brush$xmax
      }
    })

    # Save all 4 brushed regions into timepoints_df in Global Env whenever any region updates
    shiny::observe({
      pad_range <- function(r) if (is.null(r)) c(NA_real_, NA_real_) else r

      timepoints_df <<- data.frame(
        bound      = c("min", "max"),
        offset     = pad_range(regions$offset),
        weight     = pad_range(regions$weight),
        pre_drift  = pad_range(regions$pre_drift),
        post_drift = pad_range(regions$post_drift)
      )
    })

    shiny::observeEvent(input$plot_dblclick, {
      ranges$x <- NULL
    })
    shiny::observeEvent(input$reset_zoom, {
      ranges$x <- NULL
    })

    shiny::observeEvent(input$clear_regions, {
      regions$offset <- NULL
      regions$weight <- NULL
      regions$pre_drift <- NULL
      regions$post_drift <- NULL
    })

    output$plot <- shiny::renderPlot({
      shiny::req(forcedata(), input$xcol, input$ycol)

      p <- ggplot2::ggplot(forcedata(), ggplot2::aes(x = .data[[input$xcol]], y = .data[[input$ycol]])) +
        ggplot2::geom_point(size = 1, color = "steelblue") +
        ggplot2::coord_cartesian(xlim = ranges$x) +
        ggplot2::theme_minimal() +
        ggplot2::labs(x = input$xcol, y = input$ycol)

      if (!is.null(regions$offset)) {
        p <- p + ggplot2::annotate("rect",
          xmin = regions$offset[1], xmax = regions$offset[2],
          ymin = -Inf, ymax = Inf, fill = "forestgreen", alpha = 0.2
        )
      }
      if (!is.null(regions$weight)) {
        p <- p + ggplot2::annotate("rect",
          xmin = regions$weight[1], xmax = regions$weight[2],
          ymin = -Inf, ymax = Inf, fill = "darkorange", alpha = 0.2
        )
      }
      if (!is.null(regions$pre_drift)) {
        p <- p + ggplot2::annotate("rect",
          xmin = regions$pre_drift[1], xmax = regions$pre_drift[2],
          ymin = -Inf, ymax = Inf, fill = "purple", alpha = 0.2
        )
      }
      if (!is.null(regions$post_drift)) {
        p <- p + ggplot2::annotate("rect",
          xmin = regions$post_drift[1], xmax = regions$post_drift[2],
          ymin = -Inf, ymax = Inf, fill = "darkred", alpha = 0.2
        )
      }
      p
    })

    output$offset_coords <- shiny::renderText({
      if (is.null(regions$offset)) {
        return("Not selected yet.")
      }
      paste0(
        "min_x_offset: ", round(regions$offset[1], 4), "\n",
        "max_x_offset: ", round(regions$offset[2], 4)
      )
    })

    output$weight_coords <- shiny::renderText({
      if (is.null(regions$weight)) {
        return("Not selected yet.")
      }
      paste0(
        "min_x_weight: ", round(regions$weight[1], 4), "\n",
        "max_x_weight: ", round(regions$weight[2], 4)
      )
    })

    output$pre_drift_coords <- shiny::renderText({
      if (is.null(regions$pre_drift)) {
        return("Not selected yet.")
      }
      paste0(
        "min_x_pre_drift: ", round(regions$pre_drift[1], 4), "\n",
        "max_x_pre_drift: ", round(regions$pre_drift[2], 4)
      )
    })

    output$post_drift_coords <- shiny::renderText({
      if (is.null(regions$post_drift)) {
        return("Not selected yet.")
      }
      paste0(
        "min_x_post_drift: ", round(regions$post_drift[1], 4), "\n",
        "max_x_post_drift: ", round(regions$post_drift[2], 4)
      )
    })

    output$meta_status <- shiny::renderText({
      if (is.null(input$meta)) {
        return("No metadata loaded.")
      }
      shiny::req(exists("metadata_df", envir = .GlobalEnv))
      paste0("Loaded metadata_df (", nrow(metadata_df), " rows x ", ncol(metadata_df), " cols)")
    })

    # 4th-order zero-lag low-pass Butterworth filter (fs = 2500 Hz)
    apply_butterworth <- function(mat, cutoff = 100, fs = 2500, order = 4) {
      nyq <- fs / 2
      bf <- signal::butter(order, cutoff / nyq, type = "low")
      apply(mat, 2, function(col) as.numeric(signal::filtfilt(bf$b, bf$a, col)))
    }


    transformForces <- shiny::reactive({
      message("Starting transformation")


      shiny::req(forcedata(), regions$offset)

      df <- forcedata()
      message("Loaded force data")

      offset_subset <- df %>%
        dplyr::filter(
          Time >= regions$offset[1] &
            Time <= regions$offset[2]
        )

      message("Offset subset contains ", nrow(offset_subset), " rows")

      shiny::req(nrow(offset_subset) > 10)

      avg_offset <- colMeans(offset_subset[, 2:9], na.rm = TRUE)
      message("Calculated offset averages")

      zeroforces <- sweep(
        as.matrix(dplyr::select(df, `Ch.00`:`Ch.07`)),
        2, avg_offset, "-"
      )
      message("Zeroed force channels")

      calibrated_F <- (zeroforces %*% t(cal_matrix[1:3, ])) * 4.45
      message("Applied calibration matrix")

      smoothed_F <- apply_butterworth(
        calibrated_F,
        cutoff = 100, fs = 2500, order = 4
      )
      message("Applied Butterworth filter")


      # --- Drift correction ---

      time <- df$Time
      fz <- smoothed_F[, 3]

      # Determine which regions have been selected
      has_pre <- !is.null(regions$pre_drift) &&
        length(regions$pre_drift) == 2

      has_post <- !is.null(regions$post_drift) &&
        length(regions$post_drift) == 2

      if (has_pre) {
        # Identify samples within pre-drift region
        pre_idx <- time >= min(regions$pre_drift) &
          time <= max(regions$pre_drift)

        if (!any(pre_idx)) {
          stop("No data points found in the pre-drift region.")
        }

        if (has_post) {
          # Identify samples within post-drift region
          post_idx <- time >= min(regions$post_drift) &
            time <= max(regions$post_drift)

          if (!any(post_idx)) {
            stop("No data points found in the post-drift region.")
          }

          # Calculate mean force and time for each region
          mean_predrift <- mean(fz[pre_idx], na.rm = TRUE)
          mean_postdrift <- mean(fz[post_idx], na.rm = TRUE)

          mean_predrift_t <- mean(time[pre_idx], na.rm = TRUE)
          mean_postdrift_t <- mean(time[post_idx], na.rm = TRUE)

          # Calculate linear drift between the two regional means
          driftslope <- (mean_postdrift - mean_predrift) /
            (mean_postdrift_t - mean_predrift_t)

          driftintercept <- mean_predrift -
            (driftslope * mean_predrift_t)

          drift <- driftslope * time + driftintercept

          message("Drift correction: using pre-drift and post-drift regions.")
        } else {
          # Fit a linear regression using only the pre-drift region
          pre_data <- data.frame(
            Time = time[pre_idx],
            Fz = fz[pre_idx]
          )

          drift_model <- lm(Fz ~ Time, data = pre_data)

          # Predict the drift across the entire trial
          drift <- predict(
            drift_model,
            newdata = data.frame(Time = time)
          )

          message("Drift correction: using pre-drift region only.")
        }

        # Subtract estimated drift from Fz
        smoothed_F[, 3] <- fz - drift
      } else {
        message("Drift correction skipped: no pre-drift region selected.")
      }


      # Combine transformed forces into output dataframe
      result_df <- data.frame(
        Time = df$Time,
        zeroforces,
        Fx = smoothed_F[, 1],
        Fy = smoothed_F[, 2],
        Fz = smoothed_F[, 3]
      )

      message("Created result dataframe")

      # Save to Global Environment
      transformed_forces_df <<- result_df

      # Return dataframe for Shiny download handler
      return(result_df)
    })


    output$download_forces <- shiny::downloadHandler(
      filename = function() {
        paste0("transformed_forces_", trial_name, ".csv")
      },
      content = function(file) {
        df <- transformForces()
        readr::write_csv(as.data.frame(df), file)
      }
    )
  }


  shiny::shinyApp(HE6X6_ui, HE6X6_server)
}
