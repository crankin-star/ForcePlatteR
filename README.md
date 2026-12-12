
<!-- README.md is generated from README.Rmd. Please edit that file -->

<!-- Render to README.md with `devtools::build_readme()` -->

# ForcePlatteR

<!-- badges: start -->

<!-- badges: end -->

The goal of ForcePlatteR is to simplify processing force plate data from
comparative experiments as performed in the Granatosky lab (University
of Tennessee Knoxville).

## Installation

This package is not currently published to CRAN, but you can install the
development version of ForcePlatteR from [GitHub](https://github.com/)
with:

``` r
# install.packages("pak")
pak::pak("crankin-star/ForcePlatteR")
```

To contribute (e.g. by adding a function to solve a common problem we
come across or fix a bug that you find), clone this repository, add the
necessary code, and push the changes to github.

## Example

This is a basic example with placing masses on the force plate and
taking them back off:

``` r
library(ForcePlatteR)

masses
#> Force plate data with 8 channels
#>          Time CZ(Volts) DZ(Volts)  AZ(Volts)  BZ(Volts)  YAC(Volts) XDC(Volts)
#> 0       0e+00 -0.115422 -0.148921 -0.0452042 -0.0619534 -0.00204257 0.00246685
#> 1       2e-04 -0.115422 -0.148921 -0.0461705 -0.0609871 -0.00236467 0.00278895
#> 2       4e-04 -0.114778 -0.148599 -0.0458484 -0.0619534 -0.00236467 0.00343315
#> 3       6e-04 -0.115744 -0.148599 -0.0455263 -0.0603429 -0.00204257 0.00375525
#> 4       8e-04 -0.115100 -0.148599 -0.0461705 -0.0613092 -0.00139837 0.00472156
#> 5       1e-03 -0.115422 -0.147954 -0.0461705 -0.0606650 -0.00139837 0.00472156
#>         XAB(Volts) YBD(Volts)
#> 0       0.00504366  0.0494936
#> 1       0.00504366  0.0491715
#> 2       0.00472156  0.0475610
#> 3       0.00439946  0.0472389
#> 4       0.00472156  0.0462726
#> 5       0.00472156  0.0446621
#> Scan rate: 5000  Scans per Frame:10  Total scans: 51460
str(A1840)
#> List of 9
#>  $ SN     : num 1840
#>  $ MN     : chr "HE6X6-1"
#>  $ DATE   : chr "10/26/2020"
#>  $ LENGTH : num 6
#>  $ WIDTH  : num 6
#>  $ XOFFSET: num 0
#>  $ YOFFSET: num 0
#>  $ ZOFFSET: num 0.439
#>  $ S      :'data.frame': 6 obs. of  8 variables:
#>   ..$ S1: num [1:6] 0.002506 0.000255 -0.078075 0.222765 0.231821 ...
#>   ..$ S2: num [1:6] -0.00518 -0.00167 -0.07582 0.22614 -0.22936 ...
#>   ..$ S3: num [1:6] -0.003 -0.00194 -0.07525 -0.21823 0.21446 ...
#>   ..$ S4: num [1:6] 0.00177 0.00436 -0.07685 -0.22592 -0.21582 ...
#>   ..$ S5: num [1:6] 2.71e-05 5.32e-02 3.31e-04 0.00 0.00 ...
#>   ..$ S6: num [1:6] -0.053293 0.000195 0.001248 0 0 ...
#>   ..$ S7: num [1:6] 0.053113 -0.000194 -0.000154 0 0 ...
#>   ..$ S8: num [1:6] 2.78e-05 5.47e-02 1.42e-05 0.00 0.00 ...

df <- masses$data
S <- A1840$S

# We can usually get offsets from the GUI selector
offset <- c(-0.002, -0.169, -0.204, -0.218, 0.006, -0.041, -0.046, -0.017)
df[-1] <- sweep(df[-1], 2, offset, `-`) # excluding time column

forces <- calculate_forces(df, S)

plot(forces)
```

<img src="man/figures/README-example-1.png" alt="" width="100%" />

## Typical workflow

1.  read in your au2 file

``` r
fp <- au2_example("jump.au2")
au2 <- read_au2(fp)

au2
#> Force plate data with 8 channels
#>          Time CZ(Volts) DZ(Volts)  AZ(Volts)  BZ(Volts)  YAC(Volts) XDC(Volts)
#> 0       0e+00 -0.115422 -0.148921 -0.0452042 -0.0619534 -0.00204257 0.00246685
#> 1       2e-04 -0.115422 -0.148921 -0.0461705 -0.0609871 -0.00236467 0.00278895
#> 2       4e-04 -0.114778 -0.148599 -0.0458484 -0.0619534 -0.00236467 0.00343315
#> 3       6e-04 -0.115744 -0.148599 -0.0455263 -0.0603429 -0.00204257 0.00375525
#> 4       8e-04 -0.115100 -0.148599 -0.0461705 -0.0613092 -0.00139837 0.00472156
#> 5       1e-03 -0.115422 -0.147954 -0.0461705 -0.0606650 -0.00139837 0.00472156
#>         XAB(Volts) YBD(Volts)
#> 0       0.00504366  0.0494936
#> 1       0.00504366  0.0491715
#> 2       0.00472156  0.0475610
#> 3       0.00439946  0.0472389
#> 4       0.00472156  0.0462726
#> 5       0.00472156  0.0446621
#> Scan rate: 5000  Scans per Frame:10  Total scans: 51460

df <- au2$data
```

2.  Find your calibration file or use one of the pre-loaded files (A1840
    for analog, D1840 for digital)

``` r
cfg <- read_config("calibration_data/A1840_1.acl")
S <- cfg$S
```

3.  Select the offset interval and weight intervals

``` r
offset_interval <- select_range_gui(
  df,
  x = "Time", y = "Ch.00",
  viewer = "browser"
)
df <- apply_offsets(df, offset_interval)
```

4.  Calculate forces

``` r
forces <- calculate_forces(df, S)
```

``` r
weight_interval <- select_range_gui(
  forces,
  x = "Time",
  y = "Fz",
  viewer = "browser"
)
weight_interval <- list(upper = 4, lower = 3)

# Calculate weight
get_time_range(forces, weight_interval)$Fz |> mean()
```

5.  Filter high frequencies.

``` r
time <- df$Time
forces[, colnames(forces) != "Time"] |>
  lapply(\(x) low_pass_fourier(time = time, x = x, cutoff = 60)) |>
  do.call(cbind, args = _) |>
  as.data.frame() |>
  head()
#>            Fx         Fy          Fz         Mx          My          Mz
#> 1 -0.03977506 0.03085058 -0.05626845 -0.2212446 -0.04724640 -0.05752350
#> 2 -0.04075117 0.02998382 -0.05684403 -0.2307081 -0.04953760 -0.06099711
#> 3 -0.04150725 0.02910866 -0.05733607 -0.2400881 -0.05190125 -0.06452971
#> 4 -0.04204779 0.02822901 -0.05774448 -0.2493678 -0.05433351 -0.06811430
#> 5 -0.04237800 0.02734866 -0.05806940 -0.2585312 -0.05683027 -0.07174368
#> 6 -0.04250376 0.02647134 -0.05831124 -0.2675624 -0.05938716 -0.07541045
# OR
filtered_forces <- low_pass_fourier(forces)
head(filtered_forces)
#>          time         Fx        Fy         Fz        Mx         My        Mz
#> 0       0e+00 -0.3879851 0.2165548 -0.1951342 0.1040818 -0.1955799 0.2199636
#> 1       2e-04 -0.4070267 0.2252371 -0.2024436 0.1143995 -0.2032617 0.2291539
#> 2       4e-04 -0.4258313 0.2340302 -0.2094230 0.1249332 -0.2106088 0.2384328
#> 3       6e-04 -0.4443641 0.2429112 -0.2160651 0.1356528 -0.2176119 0.2477747
#> 4       8e-04 -0.4625910 0.2518568 -0.2223636 0.1465279 -0.2242626 0.2571534
#> 5       1e-03 -0.4804792 0.2608434 -0.2283136 0.1575276 -0.2305540 0.2665433
```

6.  Visualize and analyze as needed.

``` r
plot(filtered_forces)
```

<img src="man/figures/README-unnamed-chunk-8-1.png" alt="" width="100%" />

``` r
plot(filtered_forces, component = "Fz")
```

## Full GUI process

- upload file
- select offset
- select weight
- select drift range (two ranges: latest zero before action and first
  zero afterwards)
- calculations happen in the background
- download csv/xlsx with forces (and maybe add a checkbox to include
  moments?)

## TODOs

- ask if we have a really good mass, else select weight range on
  z-forces
- add ‘all’ or ‘forces’ option to plotting methods to plot all forces at
  once with different colors.
