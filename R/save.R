file_name <- function(main, class, sub, x_name, ext, protect = "none") {
  dir <- file_path(main, class, sub)
  dir_create(dir)
  x_name <- chk::unbacktick_chk(x_name)
  file <- file_path(dir, x_name)
  ext <- sub("[.]$", "", ext)
  if (!identical(ext, file_ext(x_name))) {
    file <- paste0(file, ".", ext)
  }
  if (protect != "none" && file.exists(file)) {
    abort_chk(
      "File '",
      file,
      "' already exists and `protect` is \"",
      protect,
      "\".",
      call = NULL
    )
  }

  file
}

chk_protect <- function(protect) {
  chk_string(protect)
  chk_subset(protect, c("none", "files", "all"))
}

save_rds <- function(x, class, main, sub, x_name, protect) {
  file <- file_name(main, class, sub, x_name, "rds", protect = protect)
  saveRDS(x, file)
  invisible(file)
}

save_csv <- function(x, class, sub, main, x_name, protect) {
  x[vapply(x, is.list, TRUE)] <- NULL
  x <- remove_geometry(x)
  file <- file_name(main, class, sub, x_name, "csv", protect = protect)
  readr::write_csv(x, file)
  invisible(file)
}

save_txt <- function(txt, class, sub, main, x_name, ext = "txt", protect) {
  file <- file_name(main, class, sub, x_name, ext, protect = protect)
  writeLines(txt, file)
  invisible(file)
}

# a stale md from a previous save must not outlive the data it represented
rm_md <- function(class, sub, main, x_name) {
  unlink(file_name(main, class, sub, x_name, "md"))
}

save_meta <- function(meta, class, sub, main, x_name, protect) {
  file <- file_name(main, class, sub, x_name, "yaml", protect = protect)
  meta <- lapply(meta, unname)
  yaml::write_yaml(meta, file)
  invisible(file)
}

# Reads a single metadata file, preferring the `.yaml` file and falling back to
# the legacy `.rda` (an RDS file) for backwards compatibility with output
# created before metadata was stored as YAML.
read_meta <- function(x) {
  yaml_file <- replace_ext(x, "yaml")
  if (file.exists(yaml_file)) {
    return(yaml::read_yaml(yaml_file))
  }
  readRDS(replace_ext(x, "rda"))
}

read_metas <- function(x) {
  lapply(x, read_meta)
}

save_xlsx <- function(x, class, main, sub, x_name, protect) {
  x <- purrr::map(x, remove_geometry)
  file <- file_name(main, class, sub, x_name, "xlsx", protect = protect)
  writexl::write_xlsx(x, file)
  invisible(file)
}

# to drop geometry columns before saving data as csv or xlsx
remove_geometry <- function(x) {
  x <- sf::st_drop_geometry(x)
  # st_drop_geometry() isn't enough when elements coerced with as.data.frame()
  if (ncol(x)) {
    # to avoid failures with zero-column data.frames
    spatial <- grepl(
      "sfc",
      purrr::map_chr(seq(ncol(x)), function(.col_id) {
        paste(class(x[[.col_id]]), collapse = " ")
      })
    )
    x <- x[, !spatial, drop = FALSE] # drop = FALSE to keep data.frame structure
  }
  x
}

save_gpkg <- function(x, class, main, sub, x_name, protect) {
  file <- file_name(main, class, sub, x_name, "gpkg", protect = protect)
  x <- hms_to_text(x)
  utils::capture.output(sf::st_write(x, file, delete_layer = TRUE))
  invisible(file)
}

# this finds which columns have a sfc geomertry other then points
# returns the names of the columns
find_sfc_columns_to_drop <- function(table) {
  col_drop <- character()
  for (i in colnames(table)) {
    if (inherits(table[[i]], "sfc")) {
      if (!any(grepl("^sfc_POINT$", class(table[[i]])))) {
        col_drop <- c(col_drop, i)
      }
    }
  }
  col_drop
}

## this finds which columns have a point sfc column
## returns the names of the columns
find_columns_points <- function(table) {
  col_point <- character()
  for (i in colnames(table)) {
    if (inherits(table[[i]], "sfc_POINT")) {
      col_point <- c(col_point, i)
    }
  }
  col_point
}

## this finds which columns have class blob
## returns the names of the columns
find_blob_columns_to_drop <- function(table) {
  col_blob <- character()
  for (i in colnames(table)) {
    if (inherits(table[[i]], "blob")) {
      col_blob <- c(col_blob, i)
    }
  }
  col_blob
}

# converts the coords to a different projection
convert_coords <- function(table, epgs) {
  points <- find_columns_points(table)
  for (i in points) {
    table <- sf::st_set_geometry(table, i)
    table <- sf::st_transform(table, epgs)
  }
  table
}

process_sf_columns <- function(table, epgs) {
  # identify names of columns with point geometry
  points <- find_columns_points(table)

  # convert coords to other formats
  if (!is.null(epgs)) {
    table <- convert_coords(table, epgs)
  }

  # convert from sfc object to normal df
  table <- tibble::as_tibble(table)

  # this drops any sfc columns that are not point geometry
  drop_columns <- find_sfc_columns_to_drop(table)
  table <- table[, !names(table) %in% drop_columns, drop = FALSE]

  # this drops columns that are blobs
  drop_blob_columns <- find_blob_columns_to_drop(table)
  table <- table[, !names(table) %in% drop_blob_columns, drop = FALSE]

  # this converts point columns into their X, Y and Z coordinates
  # robust for multiple point columns
  for (column in points) {
    X <- paste0(column, "_X")
    Y <- paste0(column, "_Y")
    Z <- paste0(column, "_Z")
    table <- convert_sfc_to_coords(table, column, X, Y, Z)
  }
  table
}

split_excel_large <- function(x, x_name, max_sheets) {
  # this function is for splitting large tables into smaller tables
  # as excel has a maximum number of rows allowed per sheet
  # split into enough new dataframes
  x_split <- split(x, (as.numeric(rownames(x)) - 1) %/% 1048575L)
  # error catching for giving more sheets then have been split into
  len_x_split <- length(x_split)
  if (max_sheets > len_x_split) {
    max_sheets <- len_x_split
  }
  x_split <- x_split[seq_len(max_sheets)]
  # don't append numbers if only 1 sheet
  if (max_sheets == 1) {
    x_names <- x_name
  } else {
    x_names <- character(length(x_split))
    for (i in seq_along(x_split)) {
      x_names[i] <- paste0(x_name, "_", i)
    }
  }
  # rename them
  names(x_split) <- x_names
  # return named list of dataframes
  x_split
}

save_workbook <- function(x, sub, main, workbook_name, epgs, protect) {
  x <- lapply(x, function(i) {
    process_sf_columns(i, epgs)
  })

  save_rds(
    x,
    "excel",
    sub = sub,
    main = main,
    x_name = workbook_name,
    protect = protect
  )
  save_xlsx(
    x,
    "excel",
    sub = sub,
    main = main,
    x_name = workbook_name,
    protect = protect
  )
}

#' Save Object
#'
#' @param x The object to save.
#' @param x_name A string of the name.
#' @param sub A string or character vector specifying the path to the sub folder (by default the
#' current sub folder).
#' @param main A string specifying the path to the main folder (by default the
#' current main folder)
#' @param protect A string specifying which existing output is protected
#' (by default `getOption("sbf.protect", "none")`).
#' If `"none"` an existing file with the same name is replaced.
#' If `"files"` or `"all"` an error is thrown instead.
#' @return An invisible string of the path to the saved object.
#' @family save functions
#' @export
sbf_save_object <- function(
  x,
  x_name = substitute(x),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  x_name <- chk_deparse(x_name)
  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  save_rds(
    x,
    "objects",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
}

#' Save Data
#'
#' @param x The data frame to save.
#' @inheritParams sbf_save_object
#' @return An invisible string of the path to the saved data.frame
#' @family save functions
#' @export
sbf_save_data <- function(
  x,
  x_name = substitute(x),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_s3_class(x, "data.frame")
  x_name <- chk_deparse(x_name)
  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  save_rds(
    x,
    "data",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
}

#' Save Spatial Data
#'
#' Saves an sf tbl with at least one row
#' for which the first column (not a geometry) is unique
#' with no missing values and only one geometry column which must have a defined projection.
#'
#' @param x The sf tbl to save.
#' @inheritParams sbf_save_object
#' @return An invisible string of the path to the saved data.frame
#' @family save functions
#' @export
sbf_save_spatial <- function(
  x,
  x_name = NULL,
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  if (is.null(x_name)) {
    x_name <- chk::deparse_backtick_chk(substitute(x))
  }

  chk_data(x, x_name = x_name)
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)

  check_spatial(x, x_name = x_name)

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  save_rds(
    x,
    "spatial",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
}

check_spatial <- function(x, x_name = NULL) {
  rlang::check_installed("sf")

  if (is.null(x_name)) {
    x_name <- chk::deparse_backtick_chk(substitute(x))
  }
  chk_s3_class(x, "sf", x_name = x_name)

  check_dim(x, nrow, values = c(1L, Inf), x_name = x_name)
  check_dim(x, ncol, values = c(2L, Inf), x_name = x_name)

  if (is.na(sf::st_crs(x))) {
    err(x_name, " must not have a missing projection")
  }

  geom_name <- dplyr::select(x, dplyr::where(is.sfc)) |>
    colnames()

  if (length(geom_name) != 1L) {
    err(x_name, " must have exactly one geometry column")
  }

  index_name <- colnames(x)[1]

  if (index_name == geom_name) {
    err(
      x_name,
      " must not have a first (index) column that is also the geometry column"
    )
  }

  if (!chk::vld_not_any_na(x[[index_name]])) {
    err(x_name, " must not have a first (index) column with missing values")
  }

  if (!chk::vld_unique(x[[index_name]])) {
    err(x_name, " must not have a first (index) column with duplicated values")
  }

  invisible(x)
}

valid_spatial <- function(x) {
  rlang::check_installed("sf")

  if (!vld_s3_class(x, "sf")) {
    return(FALSE)
  }

  try <- try(check_dim(x, nrow, values = c(1L, Inf)), silent = TRUE)
  if (inherits(try, "try-error")) {
    return(FALSE)
  }

  try <- try(check_dim(x, ncol, values = c(2L, Inf)), silent = TRUE)
  if (inherits(try, "try-error")) {
    return(FALSE)
  }

  if (is.na(sf::st_crs(x))) {
    return(FALSE)
  }

  geom_name <- dplyr::select(x, dplyr::where(is.sfc)) |>
    colnames()

  if (length(geom_name) != 1L) {
    return(FALSE)
  }

  index_name <- colnames(x)[1]

  if (index_name == geom_name) {
    return(FALSE)
  }

  if (!chk::vld_not_any_na(x[[index_name]])) {
    return(FALSE)
  }

  if (!chk::vld_unique(x[[index_name]])) {
    return(FALSE)
  }

  return(TRUE)
}


#' Save Number
#'
#' @param x The number to save.
#' @inheritParams sbf_save_object
#' @param report A flag specifying whether to include in a report.
#' @param tag A string of the tag.
#' @param notes A string of additional notes to save with the metadata.
#' @param signif A positive whole number specifying the number of significant digits to round by.
#' @return An invisible string of the path to the saved object.
#' @family save functions
#' @export
sbf_save_number <- function(
  x,
  x_name = substitute(x),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  report = TRUE,
  tag = "",
  notes = "",
  signif = getOption("sbf.signif", 22),
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  x_name <- chk_deparse(x_name)
  chk_number(x)
  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)

  chk_flag(report)
  chk_string(tag)
  chk_string(notes)
  chk_whole_number(signif)
  chk_gt(signif)

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  x <- as.double(x)
  x <- signif(x, digits = signif)
  data <- data.frame(x = x)

  meta <- list(report = report, tag = tag, notes = notes)
  save_meta(
    meta,
    "numbers",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  save_csv(
    data,
    "numbers",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  save_rds(
    x,
    "numbers",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
}

#' Save String
#'
#' A string in this context is a character vector of length one of inline text.
#'
#' @param x The string to save.
#' @inheritParams sbf_save_object
#' @param report A flag specifying whether to include in a report.
#' @param tag A string of the tag.
#' @param notes A string of additional notes to save with the metadata.
#' @return An invisible string of the path to the saved object.
#' @family save functions
#' @export
sbf_save_string <- function(
  x,
  x_name = substitute(x),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  report = TRUE,
  tag = "",
  notes = "",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  x_name <- chk_deparse(x_name)
  chk_string(x)
  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)

  chk_flag(report)
  chk_string(tag)
  chk_string(notes)

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  meta <- list(report = report, tag = tag, notes = notes)
  save_meta(
    meta,
    "strings",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  save_txt(
    x,
    "strings",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  save_rds(
    x,
    "strings",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
}

#' Save Table
#'
#' Saves a data frame as `.rds` and `.csv` files with the unrounded values
#' and as a `.md` file with the values rounded and formatted for display.
#'
#' In the `.md` file, estimates are rounded following the rounding policy in
#' the usepois report template, which is adapted from Cole (2015).
#' The column `estimate` is rounded to the second significant digit of the
#' column `sd` if present and otherwise of 1/4 of the interval between the
#' columns `lower` and `upper`.
#' The columns `lower` and `upper` are rounded to one fewer decimal place than
#' the estimate but to at least two significant digits.
#' Estimates without an `sd` or interval are rounded to three significant
#' digits.
#' The column `svalue` is rounded to one decimal place.
#' Other double columns are rounded to four significant digits, without
#' adding trailing zeros beyond the digits of the value, while integer columns
#' are not rounded.
#' Significant trailing zeros are retained, commas are used as thousands
#' separators for numbers of 1000 or more except in the columns named by
#' `no_big_mark` and, if `no_big_mark_year` is `TRUE`, the year columns, and
#' numeric columns are padded with spaces to align their decimal points.
#' The `.md` file is not saved if `getOption("sbf.save_md")` is `FALSE`, in
#' which case any existing `.md` file for the table is deleted.
#'
#' @param x The data frame to save.
#' @inheritParams sbf_save_object
#' @param caption A string of the caption.
#' @param report A flag specifying whether to include in a report.
#' @param tag A string of the tag.
#' @param notes A string of additional notes to save with the metadata.
#' @param proportion A flag specifying whether the columns `estimate`,
#'   `lower`, `upper` and `sd` are proportions, in which case significant
#'   digits are counted from the nearer of 0 and 1 in the `.md` file.
#'   The `sd` must not exceed `sd(c(0, 1))`.
#' @param format_column A list of two-sided formulas of the form
#'   `column ~ fun(.)` specifying how to round and format numeric columns
#'   other than `estimate`, `lower`, `upper` and `sd` in the `.md` file.
#'   The function can return a numeric vector, which is formatted without
#'   further rounding, or a character vector, which is used as is.
#'   The values in the `.rds` and `.csv` files are not altered.
#' @param round_as_estimate A character vector of numeric columns, other than
#'   `estimate`, `lower`, `upper`, `sd` and `svalue`, to round in the `.md`
#'   file to the same number of decimal places as `estimate` in the same row
#'   (e.g. an `observed` value compared with the estimate). Rows with a
#'   missing estimate are formatted as data. If `proportion = TRUE` the
#'   columns must also be proportions.
#' @param no_big_mark A character vector of numeric columns (e.g. `tag`) to
#'   format without commas as thousands separators in the `.md` file.
#' @param no_big_mark_year A flag specifying whether to also format the year
#'   columns without commas as thousands separators in the `.md` file.
#'   The year columns are the numeric columns with year as a word of their
#'   name (e.g. `Year`, `brood_year`, and `StartYear` but not `Yearlings`)
#'   whose values are all whole numbers from 1900 to 2100.
#' @param drop_sd A flag specifying whether to drop the `sd` column from the
#'   `.md` file after using it to round `estimate`, `lower` and `upper`.
#'   If `TRUE` there must be a numeric `sd` column.
#'   The `.rds` and `.csv` files retain the `sd` column.
#' @return An invisible string of the path to the saved object.
#' @references Cole, T.J. 2015. Too many digits: the presentation of
#'   numerical data. Archives of Disease in Childhood 100(7): 608-609.
#'   \doi{10.1136/archdischild-2014-307149}.
#' @family save functions
#' @export
#' @examples
#' \dontrun{
#' sbf_save_table(
#'   coef,
#'   caption = "Parameter estimates.",
#'   format_column = list(zscore ~ round(., 1))
#' )
#' sbf_save_table(ppc, round_as_estimate = "observed")
#' sbf_save_table(counts, no_big_mark = "tag")
#' sbf_save_table(counts, no_big_mark_year = FALSE)
#' }
sbf_save_table <- function(
  x,
  x_name = substitute(x),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  caption = "",
  report = TRUE,
  tag = "",
  notes = "",
  proportion = FALSE,
  format_column = list(),
  round_as_estimate = character(0),
  no_big_mark = character(0),
  no_big_mark_year = TRUE,
  drop_sd = FALSE,
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  x_name <- chk_deparse(x_name)
  chk_s3_class(x, "data.frame")
  valid <- vapply(x, is_valid_table_column, TRUE)
  if (any(!valid)) {
    abort_chk(
      "the following columns in `x` are not logical, numeric, character, factor, Date, hms or POSIXct: ",
      cc(names(x)[!valid], " and ")
    )
  }
  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)

  chk_string(caption)
  chk_flag(report)
  chk_string(tag)
  chk_string(notes)
  chk_flag(proportion)
  chk_list(format_column)
  chk_format_column(format_column, x)
  chk_character(round_as_estimate)
  chk_not_any_na(round_as_estimate)
  chk_unique(round_as_estimate)
  chk_round_as_estimate(round_as_estimate, x, format_column)
  if (proportion) {
    chk_proportion_cols(x, round_as_estimate)
  }
  chk_character(no_big_mark)
  chk_not_any_na(no_big_mark)
  chk_unique(no_big_mark)
  chk_no_big_mark(no_big_mark, x)
  chk_flag(no_big_mark_year)
  if (no_big_mark_year) {
    no_big_mark <- union(no_big_mark, year_columns(x))
  }
  chk_flag(drop_sd)
  chk_drop_sd(drop_sd, x)
  save_md <- getOption("sbf.save_md", TRUE)
  chk_flag(save_md, x_name = "`getOption(\"sbf.save_md\")`")
  md <- if (save_md) {
    md_table(
      x,
      proportion,
      format_column,
      round_as_estimate,
      no_big_mark,
      drop_sd = drop_sd
    )
  }

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  meta <- list(caption = caption, report = report, tag = tag, notes = notes)
  save_meta(
    meta,
    "tables",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  if (save_md) {
    save_txt(
      md,
      "tables",
      sub = sub,
      main = main,
      x_name = x_name,
      ext = "md",
      protect = protect
    )
  } else {
    rm_md("tables", sub = sub, main = main, x_name = x_name)
  }
  save_csv(
    x,
    "tables",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  save_rds(
    x,
    "tables",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
}

#' Save Block
#'
#' A block in this context is a character vector of length one of.
#'
#' @param x A string of the block to save.
#' @inheritParams sbf_save_object
#' @inheritParams sbf_save_table
#' @return An invisible string of the path to the saved object.
#' @family save functions
#' @export
sbf_save_block <- function(
  x,
  x_name = substitute(x),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  caption = "",
  report = TRUE,
  tag = "",
  notes = "",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_string(x)
  chk_gt(nchar(x))
  x_name <- chk_deparse(x_name)
  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)

  chk_string(caption)
  chk_flag(report)
  chk_string(tag)
  chk_string(notes)

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  meta <- list(caption = caption, report = report, tag = tag, notes = notes)
  save_meta(
    meta,
    "blocks",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  save_txt(
    x,
    "blocks",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  save_rds(
    x,
    "blocks",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
}

#' Unstitch patches
#'
#' Separates patches from a multi-panel plot created via `{patchwork}` into a
#' list of the individual plots.
#'
#' @param x An object of class `"ggplot"` and generally also `"patchwork"`.
#'
#' @details
#' Iteratively splits `patchwork` objects into smaller elements until a list of
#' simple `ggplot` plots is created.
#' If `x` is a `ggplot` object but not a `patchwork` object, it is simply
#' returned.
#'
#' @keywords internal
#' @examples
#' p <- ggplot2::ggplot() + ggplot2::ggtitle("1")
#' # combine into a patchwork then split it back into its individual plots
#' if (requireNamespace("patchwork", quietly = TRUE)) {
#'   pw <- patchwork::wrap_plots(p, p)
#'   length(subfoldr2:::unstitch_patches(pw))
#' }
unstitch_patches <- function(x) {
  chk_s3_class(x, "ggplot") # update to S7 check once available in {chk}
  if (!inherits(x, "patchwork")) {
    return(x)
  }
  plot_list <- list()
  for (i in seq_along(x)) {
    if (inherits(x[[i]], "patchwork")) {
      plot_list <- c(plot_list, unstitch_patches(x[[i]]))
    } else {
      plot_list <- c(plot_list, list(x[[i]]))
    }
  }
  plot_list
}

# Named list (one element) of the data passed to `ggplot()` for a single plot,
# or an empty list when there is no informative data frame. The sheet is named
# "<prefix>_0_data".
get_plot_data_sheet <- function(p, prefix, drop_uninformative_cols) {
  data <- p@data
  if (!is.data.frame(data)) {
    return(list())
  }
  if (drop_uninformative_cols) {
    data <- tidyplus::drop_uninformative_columns(data)
  }
  if (!nrow(data) || !ncol(data)) {
    return(list())
  }
  stats::setNames(list(data), paste0(prefix, "_0_data"))
}

# Named list of the data for each geom layer of a single plot, named
# "<prefix>_<layer>_<geom>". Layers whose data is not a data frame or exceeds
# `csv` rows are returned as `NULL` and dropped by the caller. Uninformative
# columns are not dropped from single-row layers. Position aesthetics are
# back-transformed to the original scale of the data.
get_plot_layer_sheets <- function(p, prefix, csv, drop_uninformative_cols) {
  n_layers <- length(p@layers)
  if (!n_layers) {
    return(list())
  }
  built <- ggplot2::ggplot_build(p)
  sheets <- purrr::map(seq_len(n_layers), function(layer) {
    data <- built@data[[layer]]
    if (!is.data.frame(data) || nrow(data) > csv) {
      return(NULL)
    }
    data <- untransform_layer_data(data, built@layout)
    # every column of a single-row layer (e.g. a reference line) is constant
    # so dropping uninformative columns would drop the whole sheet
    if (drop_uninformative_cols && nrow(data) > 1) {
      data <- tidyplus::drop_uninformative_columns(data)
    }
    data
  })
  names(sheets) <- purrr::map_chr(seq_len(n_layers), function(layer) {
    geom <- tolower(gsub("Geom", "", class(p@layers[[layer]]$geom)[1]))
    paste0(prefix, "_", layer, "_", geom)
  })

  # geom_blank() layers (e.g. from expand_limits()) contain no plotted data
  is_blank <- purrr::map_lgl(p@layers, function(layer) {
    inherits(layer$geom, "GeomBlank")
  })
  sheets[is_blank] <- list(NULL)

  # clean up boxplot layers with outliers, if any
  for (.sheet in which(grepl("_boxplot", names(sheets)))) {
    if ("outliers" %in% colnames(sheets[[.sheet]])) {
      if (inherits(sheets[[.sheet]]$outliers, "list")) {
        sheets[[.sheet]]$outliers <-
          purrr::map_chr(sheets[[.sheet]]$outliers, function(.chr) {
            paste(.chr, collapse = ", ")
          })
      }
    }
  }
  sheets
}

# Back-transforms the position aesthetics of a layer's data (e.g. y, ymin,
# yintercept) from the scale of a transformed continuous position scale such as
# `scale_y_log10()` to the original scale of the data. The transformation is
# the same for every panel so the first panel's scales are used.
untransform_layer_data <- function(data, layout) {
  scales <- c(layout$panel_scales_x[1], layout$panel_scales_y[1])
  for (scale in scales) {
    if (is.null(scale) || scale$is_discrete()) {
      next
    }
    transformation <- scale$get_transformation()
    if (transformation$name == "identity") {
      next
    }
    cols <- intersect(scale$aesthetics, colnames(data))
    cols <- cols[vapply(data[cols], is.numeric, logical(1))]
    data[cols] <- lapply(data[cols], transformation$inverse)
  }
  data
}

#' Save Plot
#'
#' Saves a ggplot object.
#' By default it saves the last plot to be modified or created.
#'
#' @param x The ggplot object to save.
#' @inheritParams sbf_save_object
#' @inheritParams sbf_save_table
#' @inheritParams ggplot2::ggsave
#' @param width A number of the plot width in inches.
#' @param height A number of the plot width in inches.
#' @param units A string of the units. Can be "in" (default) or "mm" or "cm".
#' @param dpi A number of the resolution in dots per inch.
#' @param csv A count specifying the maximum number of rows to save as a csv
#' file.
#' @param drop_uninformative_cols A flag indicating whether to drop
#' uninformative columns via `tidyplus::drop_uninformative_columns()`
#' (`TRUE`; default) or not (`FALSE`).
#' Currently soft-deprecated.
#' Will be fully deprecated in future versions so that uninformative columns are
#' always dropped in csv files and always kept in xlsx files.
#' @details
#' The function saves:
#'
#' 1. A `png` file of the plot.
#' 2. A `yaml` file of the plot metadata.
#' 3. An `rds` file of the plot.
#' 4. A `csv` of the data passed to `ggplot()`, provided it has at least one row
#' and no more than `csv` rows. If `x` is a `patchwork` object, only the data
#' for the first patch is saved, to maintain compatibility with previous
#' versions.
#' 5. An `xlsx` workbook with a sheet for the data passed to each `ggplot()`
#' call and a sheet for each geom layer. Sheets are labelled `<p>_<l>_<geom>`,
#' where `<p>` is the patch index (1 for a simple `ggplot`), `<l>` is the layer
#' index (`0` for the `ggplot()` data), and `<geom>` is the layer type (e.g.
#' `point`, `line`). Layers with more than `csv` rows are omitted.
#' 6. An `md` file of the same data as the `csv` with the values rounded and
#' formatted for display as described in [sbf_save_table()]. The values in the
#' plot are not rounded. The `md` file is not saved if there is no `ggplot()`
#' data or `getOption("sbf.save_md")` is `FALSE`, in which case any existing
#' `md` file for the plot is deleted.
#'
#' The `csv`, `xlsx` and `md` files are named using the `x_name` argument. Not
#' specifying `x` overwrites existing files that used `x_name = "plot"`.
#'
#' @family save functions
#' @export
#' @examples
#' \dontrun{
#' require(ggplot2)
#' require(patchwork)
#' ggplot(mtcars) +
#'   geom_line(aes(mpg, cyl, color = cyl), mtcars) +
#'   ggtitle("1")
#' sbf_save_plot()
#'
#' p_patches <-
#'   ((ggplot(mtcars) +
#'       geom_line(aes(mpg, cyl, color = cyl), mtcars) +
#'       ggtitle("1")) +
#'      (ggplot() +
#'         geom_line(aes(Sepal.Length, Petal.Length), iris) +
#'         ggtitle("2"))) /
#'   ((ggplot() +
#'       geom_point(aes(mpg, cyl, color = cyl), mtcars) +
#'       ggtitle("3")) +
#'      ((ggplot(iris) +
#'          geom_point(aes(Sepal.Length, Petal.Length)) +
#'          ggtitle("4")) +
#'         (ggplot() +
#'            geom_point(aes(Sepal.Length, Petal.Length, color = Species),
#'                       iris) +
#'            ggtitle("5") +
#'            theme(legend.position = "none"))))
#' p_patches
#' sbf_save_plot(p_patches)
#' }
#'
sbf_save_plot <- function(
  x = ggplot2::last_plot(),
  x_name = substitute(x),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  caption = "",
  report = TRUE,
  tag = "",
  notes = "",
  units = "in",
  width = NA,
  height = width,
  dpi = 300,
  limitsize = TRUE,
  csv = 1000L,
  drop_uninformative_cols = TRUE,
  proportion = FALSE,
  format_column = list(),
  round_as_estimate = character(0),
  no_big_mark = character(0),
  no_big_mark_year = TRUE,
  drop_sd = FALSE,
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  if (!missing(drop_uninformative_cols)) {
    lifecycle::deprecate_warn(
      "1.0.1.9010",
      "sbf_save_plot(drop_uninformative_cols)"
    )
  }

  chk_s3_class(x, "ggplot")
  x_name <- chk_deparse(x_name)
  if (identical(x_name, "ggplot2::last_plot()")) {
    x_name <- "plot"
  }
  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)

  chk_string(caption)
  chk_flag(report)
  chk_string(tag)
  chk_string(notes)
  chk_string(units)
  chk_subset(units, c("in", "mm", "cm"))
  chk_flag(drop_uninformative_cols)

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  chk_number(dpi)
  chk_gt(dpi)
  chk_whole_number(csv)
  chk_gte(csv)

  csv <- as.integer(csv)

  chk_flag(proportion)
  chk_list(format_column)
  chk_character(round_as_estimate)
  chk_not_any_na(round_as_estimate)
  chk_unique(round_as_estimate)
  chk_character(no_big_mark)
  chk_not_any_na(no_big_mark)
  chk_unique(no_big_mark)
  chk_flag(no_big_mark_year)
  chk_flag(drop_sd)

  # patchwork plots are split into their individual plots; a simple ggplot is
  # treated as a single-element list. Note that cowplot::plot_grid() has no
  # distinguishing class and is not supported; use {patchwork} instead.
  plot_list <- if (inherits(x, "patchwork")) unstitch_patches(x) else list(x)

  # only the first plot's data is saved as a csv, to maintain previous behaviour
  data <- plot_list[[1]]@data
  if (is.data.frame(data)) {
    data_name <- "the `ggplot()` data of `x`"
    chk_format_column(format_column, data, data_name)
    chk_round_as_estimate(round_as_estimate, data, format_column, data_name)
    if (proportion) {
      chk_proportion_cols(data, round_as_estimate, data_name)
    }
    chk_no_big_mark(no_big_mark, data, data_name)
    chk_drop_sd(drop_sd, data, data_name)
  } else if (
    length(format_column) ||
      length(round_as_estimate) ||
      length(no_big_mark) ||
      drop_sd
  ) {
    abort_chk(
      "`format_column`, `round_as_estimate` and `no_big_mark` must be empty and `drop_sd` must be FALSE when `x` has no `ggplot()` data.",
      call = rlang::current_call()
    )
  }
  save_md <- getOption("sbf.save_md", TRUE)
  chk_flag(save_md, x_name = "`getOption(\"sbf.save_md\")`")

  filename <- file_name(main, "plots", sub, x_name, "png", protect = protect)

  dim <- plot_size(c(width, height), units = units)

  ggplot2::ggsave(
    filename,
    plot = x,
    width = dim[1],
    height = dim[2],
    dpi = dpi,
    limitsize = limitsize
  )

  meta <- list(
    caption = caption,
    report = report,
    tag = tag,
    notes = notes,
    width = dim[1],
    height = dim[2],
    dpi = dpi
  )
  save_meta(
    meta,
    "plots",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )

  if (is.data.frame(data)) {
    sd <- data[["sd"]]
    if (drop_uninformative_cols) {
      data <- tidyplus::drop_uninformative_columns(data)
    }
    # an empty csv is still written so a stale file from a previous save
    # cannot outlive the data it represented
    if (nrow(data) > csv) {
      data <- data[integer(0), , drop = FALSE]
    }
    save_csv(
      data,
      "plots",
      sub = sub,
      main = main,
      x_name = x_name,
      protect = protect
    )
    if (save_md) {
      # formulas and columns for columns dropped as uninformative are ignored
      cols <- names(data)
      format_column <- format_column[vapply(
        format_column,
        function(f) rlang::as_string(rlang::f_lhs(f)) %in% cols,
        TRUE
      )]
      round_as_estimate <- intersect(round_as_estimate, cols)
      no_big_mark <- intersect(no_big_mark, cols)
      if (no_big_mark_year) {
        no_big_mark <- union(no_big_mark, year_columns(data))
      }
      # an sd dropped as uninformative is still used for rounding
      if (drop_sd && nrow(data) && !"sd" %in% cols) {
        data$sd <- sd
      }
      md <- md_table(
        data,
        proportion,
        format_column,
        round_as_estimate,
        no_big_mark,
        drop_sd = drop_sd
      )
      save_txt(
        md,
        "plots",
        sub = sub,
        main = main,
        x_name = x_name,
        ext = "md",
        protect = protect
      )
    }
  }
  if (!save_md || !is.data.frame(data)) {
    rm_md("plots", sub = sub, main = main, x_name = x_name)
  }

  sheet_list <- purrr::imap(plot_list, function(p, i) {
    c(
      get_plot_data_sheet(p, i, drop_uninformative_cols),
      get_plot_layer_sheets(p, i, csv, drop_uninformative_cols)
    )
  })
  sheet_list <- purrr::compact(purrr::list_flatten(sheet_list))
  # a plot with data or layers always gets an xlsx, even an empty one,
  # so a stale file from a previous save cannot outlive its sheets
  has_sheet_source <- !ggplot2::is_waiver(data) ||
    any(vapply(plot_list, function(p) length(p@layers) > 0L, TRUE))
  if (has_sheet_source) {
    save_xlsx(
      sheet_list,
      "plots",
      sub = sub,
      main = main,
      x_name = x_name,
      protect = protect
    )
  }

  save_rds(
    x,
    "plots",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
}

#' Save Window
#'
#' Saves the current graphics device to a png file.
#'
#' @inheritParams sbf_save_object
#' @inheritParams sbf_save_table
#' @inheritParams sbf_save_plot
#' @family save functions
#' @export
sbf_save_window <- function(
  x_name = "window",
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  caption = "",
  report = TRUE,
  tag = "",
  notes = "",
  width = NA,
  height = width,
  units = "in",
  dpi = 300,
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)
  chk_string(caption)
  chk_flag(report)
  chk_string(tag)
  chk_string(notes)

  chk_string(units)
  chk_subset(units, c("in", "mm", "cm"))
  chk_number(dpi)
  chk_gt(dpi)

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  device <- grDevices::dev.cur()
  if (identical(device, c("null device" = 1L))) {
    err("no such device")
  }

  filename <- file_name(main, "windows", sub, x_name, "png", protect = protect)

  dim <- plot_size(c(width, height), units = units)

  grDevices::dev.print(
    device = grDevices::png,
    filename = filename,
    width = dim[1],
    height = dim[2],
    units = "in",
    res = dpi
  )

  meta <- list(
    caption = caption,
    report = report,
    tag = tag,
    notes = notes,
    width = dim[1],
    height = dim[2],
    dpi = dpi
  )
  save_meta(
    meta,
    "windows",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  invisible(filename)
}

#' Extension-less Base File Names
#'
#' Just a wrapper on [basename()] and
#' [tools::file_path_sans_ext()].
#'
#' @param x A character vector of file paths.
#' @return A character vector of extension-less base file names.
#' @family save functions
#' @export
#' @examples
#' sbf_basename_sans_ext("path/file.ext")
sbf_basename_sans_ext <- function(x) {
  x <- basename(x)
  x <- tools::file_path_sans_ext(x)
  x
}

#' Save png File
#'
#' Saves a png file to the windows.
#'
#' @param x A string of the path to the png file to save.
#' @inheritParams sbf_save_object
#' @inheritParams sbf_save_table
#' @inheritParams sbf_save_plot
#' @family save functions
#' @export
sbf_save_png <- function(
  x,
  x_name = sbf_basename_sans_ext(x),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  caption = "",
  report = TRUE,
  tag = "",
  notes = "",
  width = NA,
  units = "in",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_file(x)
  chk_ext(x, "png")
  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)

  chk_string(caption)
  chk_flag(report)
  chk_string(tag)
  chk_string(notes)

  chk_string(units)
  chk_subset(units, c("in", "mm", "cm"))

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  dim <- plot_size(c(width, height = NA), units = units)
  png_dim <- png_dim(x)
  dim[2] <- dim[1] * png_dim[2] / png_dim[1]
  dpi <- png_dim[1] / dim[1]

  filename <- file_name(main, "windows", sub, x_name, "png", protect = protect)
  file.copy(x, filename, overwrite = TRUE)

  meta <- list(
    caption = caption,
    report = report,
    tag = tag,
    notes = notes,
    width = dim[1],
    height = dim[2],
    dpi = dpi
  )
  save_meta(
    meta,
    "windows",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  invisible(filename)
}

#' Save Dataframe to Excel Workbook
#'
#' @details This takes a data frame and saves it to their own excel workbook.
#'
#' This function will split up large dataframes into smaller tables for writing
#' to excel because excel only allows a maximum number of 1,048,576. For the
#' `max_sheets` argument you can pass a number higher then the required
#' and it will only return as many sheets as there is data.
#'
#' @param x The data frame to save.
#' @param max_sheets An integer specifying the maximum number of sheets to split
#' your table into for writing to excel. The default is 1.
#' @param epgs The projection to convert to
#' @inheritParams sbf_save_object
#' @family save functions
#' @family excel
#' @return An invisible string of the path to the saved data.frame
#' @examples
#' \dontrun{
#' sbf_save_excel()
#' }
#' @export
sbf_save_excel <- function(
  x,
  x_name = substitute(x),
  max_sheets = 1L,
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  epgs = NULL,
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_s3_class(x, "data.frame")
  x_name <- chk_deparse(x_name)
  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_integer(max_sheets)
  chk_gt(max_sheets)
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)
  chk_null_or(epgs, vld = vld_number)

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  x <- process_sf_columns(x, epgs)
  x <- split_excel_large(x, x_name, max_sheets)

  save_rds(
    x,
    "excel",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  save_xlsx(
    x,
    "excel",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
}

#' Save sf data frame to Geopackage
#'
#' @details This takes an sf data frame and saves as geopackage.
#'
#' @param x The sf data frame to save.
#' @inheritParams sbf_save_object
#' @family save functions
#' @family gpkg
#' @return An invisible string of the path to the saved geopackage
#' @examples
#' \dontrun{
#' sbf_save_gpkg()
#' }
#' @export
sbf_save_gpkg <- function(
  x,
  x_name = substitute(x),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_s3_class(x, "data.frame")
  chk_s3_class(x, "sf")
  x_name <- chk_deparse(x_name)

  chk_string(x_name)
  chk_gt(nchar(x_name))
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)

  if (x_name == "gpkg") {
    chk::abort_chk("'gpkg' is a reserved geopackage prefix")
  }

  sub <- sanitize_sub(sub)
  main <- sanitize_path(main, rm_leading = FALSE)

  save_rds(
    x,
    "gpkg",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
  save_gpkg(
    x,
    "gpkg",
    sub = sub,
    main = main,
    x_name = x_name,
    protect = protect
  )
}

#' Save Dataframes to Excel Workbook
#'
#' This takes the data frames from the environment and saves them to a
#' single excel workbook where each table is its own spreadsheet.
#'
#' @param epgs The projection to convert to
#' @param workbook_name The name of the excel workbook you are creating. Default
#'  is the base name of the current working directory.
#' @inheritParams sbf_save_objects
#' @family excel
#' @return An invisible string of the path to the saved data.frame
#' @family save functions
#' @examples
#' \dontrun{
#' sbf_save_workbook()
#' }
#' @export
sbf_save_workbook <- function(
  workbook_name = basename(getwd()),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  env = parent.frame(),
  epgs = NULL,
  x_name = ".*",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_string(workbook_name)
  chk_character(sub)
  chk_not_any_na(sub)
  chk_string(main)
  chk_null_or(epgs, vld = vld_number)
  chk_s3_class(env, "environment")
  chk_string(x_name)
  sub <- sanitize_sub(sub)

  names <- objects(envir = env)
  names <- names[grepl(x_name, names, perl = TRUE)]
  is <- vector("logical", length(names))

  datas <- list()
  # create named list of all dataframes in the environment
  for (i in seq_along(names)) {
    x_name <- names[i]
    x <- get(x = x_name, envir = env)
    is[i] <- is.data.frame(x)
    if (is[i]) {
      datas[[x_name]] <- x
    }
  }

  names <- names[is]
  if (!length(names)) {
    warning("no datas to save")
    return(invisible(character(0)))
  }

  save_workbook(datas, sub, main, workbook_name, epgs, protect = protect)

  names <- file_path(main, "excel", sub, workbook_name)
  names <- p0(names, ".xlsx")
  invisible(names)
}

#' Save Data Frame to Existing Database
#'
#' @inheritParams sbf_save_object
#' @param x_name A string of the table name.
#' @param db_name A string of the database name.
#' @inheritParams sbf_open_db
#' @inheritParams readwritesqlite::rws_write
#' @return An invisible character vector of the paths to the saved objects.
#' @family save functions
#' @export
sbf_save_data_to_db <- function(
  x,
  x_name = substitute(x),
  db_name = sbf_get_db_name(),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  commit = TRUE,
  strict = TRUE,
  silent = getOption("rws.silent", FALSE)
) {
  chk_s3_class(x, "data.frame")
  x_name <- chk_deparse(x_name)
  chk_string(x_name)
  chk_gt(nchar(x_name))
  sub <- sanitize_sub(sub)

  conn <- sbf_open_db(db_name, sub = sub, main = main, exists = TRUE)
  on.exit(sbf_close_db(conn))

  rws_write(
    x,
    x_name = x_name,
    exists = TRUE,
    commit = commit,
    strict = strict,
    conn = conn,
    silent = silent
  )
  invisible(file_name(
    main,
    "dbs",
    sub,
    db_name,
    ext = "sqlite"
  ))
}

#' Saves Meta Table Descriptions to Database
#'
#' Saves meta table descriptions to a database.
#' Its important to note that if overwrite = TRUE and x includes
#' blank descriptions then existing non-blank descriptions will be overwritten.
#'
#' @inheritParams sbf_save_object
#' @inheritParams sbf_save_data_to_db
#' @param x A data.frame with Table, Column and Description columns.
#' @param strict A flag specifying whether to error if x has extraneous
#' descriptions.
#' @param overwrite A flag specifying whether to overwrite existing
#' descriptions.
#' @return A invisible data.frame of the altered descriptions.
#' @family save functions
#' @export
sbf_save_db_metatable_descriptions <- function(
  x,
  db_name = sbf_get_db_name(),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  overwrite = FALSE,
  strict = TRUE
) {
  check_data(x, values = list(Table = "", Column = "", Description = c("", NA)))
  chk_flag(overwrite)
  chk_flag(strict)

  conn <- sbf_open_db(db_name, sub = sub, main = main, exists = TRUE)
  on.exit(sbf_close_db(conn))

  x <- x[c("Table", "Column", "Description")]
  if (!nrow(x)) {
    return(invisible(x))
  }

  meta <- sbf_load_db_metatable(db_name, sub = sub, main = main)
  x$TableColumn <- paste(x$Table, x$Column)
  meta$TableColumn <- paste(meta$Table, meta$Column)
  if (strict && !vld_subset(x$TableColumn, meta$TableColumn)) {
    stop("All Table and Column names must be in db.", call. = FALSE)
  }

  if (!overwrite) {
    meta <- meta[is.na(meta$Description), , drop = FALSE]
  }
  x <- x[x$TableColumn %in% meta$TableColumn, , drop = FALSE]
  x$TableColumn <- NULL
  if (nrow(x)) {
    rws_describe_meta(x, conn = conn)
  }
  invisible(x)
}

#' Save Objects
#'
#' @inheritParams sbf_save_object
#' @param env An environment.
#' @param x_name A string of the Perl-compatible regular expression to match.
#' @return An invisible character vector of the paths to the saved objects.
#' @family save functions
#' @export
sbf_save_objects <- function(
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  env = parent.frame(),
  x_name = ".*",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_s3_class(env, "environment")
  chk_string(x_name)

  sub <- sanitize_sub(sub)

  names <- objects(envir = env)
  names <- names[grepl(x_name, names, perl = TRUE)]
  if (!length(names)) {
    warning("no objects to save")
    return(invisible(character(0)))
  }
  for (x_name in names) {
    x <- get(x = x_name, envir = env)
    sbf_save_object(x, x_name, sub, main, protect = protect)
  }
  names <- file_path(main, "objects", sub, names)
  names <- p0(names, ".rds")
  invisible(names)
}

#' Save Data Frames
#'
#' @inheritParams sbf_save_objects
#' @inheritParams sbf_save_object
#' @return An invisible character vector of the paths to the saved objects.
#' @family save functions
#' @export
#' @examples
#' \dontrun{
#' sbf_set_main(file.path(tempdir(), "output"))
#' outing <- data.frame(x = 1)
#' capture <- data.frame(x = 2)
#' captures <- data.frame(x = 3)
#'
#' # matches anywhere in the name
#' sbf_save_datas(x_name = "capture") # capture, captures
#'
#' # ^ and $ match the whole name
#' sbf_save_datas(x_name = "^capture$") # capture
#' sbf_save_datas(x_name = "^(outing|capture)$") # capture, outing
#'
#' # (?! ) excludes names
#' sbf_save_datas(x_name = "^(?!capture$)") # captures, outing
#'
#' sbf_reset()
#' }
sbf_save_datas <- function(
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  env = parent.frame(),
  x_name = ".*",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_s3_class(env, "environment")
  chk_string(x_name)
  sub <- sanitize_sub(sub)

  names <- objects(envir = env)
  names <- names[grepl(x_name, names, perl = TRUE)]
  is <- vector("logical", length(names))
  for (i in seq_along(names)) {
    x_name <- names[i]
    x <- get(x = x_name, envir = env)
    is[i] <- is.data.frame(x)
    if (is[i]) sbf_save_data(x, x_name, sub, main, protect = protect)
  }
  names <- names[is]
  if (!length(names)) {
    warning("no datas to save")
    return(invisible(character(0)))
  }
  names <- file_path(main, "data", sub, names)
  names <- p0(names, ".rds")
  invisible(names)
}

#' Save Spatial Data Frames
#'
#' Saves sf tbls each with at least one row
#' for which the first column (not a geometry) is unique
#' with no missing values and only one geometry column which must have a defined projection.
#' The functions expects that all data frames in the environment meet these requirements.
#'
#' @inheritParams sbf_save_objects
#' @inheritParams sbf_save_object
#' @return An invisible character vector of the paths to the saved objects.
#' @family save functions
#' @export
sbf_save_spatials <- function(
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  env = parent.frame(),
  x_name = ".*",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_s3_class(env, "environment")
  chk_string(x_name)
  sub <- sanitize_sub(sub)

  names <- objects(envir = env)
  names <- names[grepl(x_name, names, perl = TRUE)]
  is <- vector("logical", length(names))
  for (i in seq_along(names)) {
    x_name <- names[i]
    x <- get(x = x_name, envir = env)
    is[i] <- is.data.frame(x)
    if (is[i]) {
      x_name <- chk::backtick_chk(x_name)
      sbf_save_spatial(x, x_name, sub, main, protect = protect)
    }
  }
  names <- names[is]
  if (!length(names)) {
    warning("no spatial datas to save")
    return(invisible(character(0)))
  }
  names <- file_path(main, "spatial", sub, names)
  names <- p0(names, ".rds")
  invisible(names)
}

#' Save Numbers
#'
#' @inheritParams sbf_save_objects
#' @inheritParams sbf_save_number
#' @return An invisible character vector of the paths to the saved objects.
#' @family save functions
#' @export
sbf_save_numbers <- function(
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  signif = getOption("sbf.signif", 22),
  env = parent.frame(),
  x_name = ".*",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_s3_class(env, "environment")
  chk_string(x_name)
  sub <- sanitize_sub(sub)

  names <- objects(envir = env)
  names <- names[grepl(x_name, names, perl = TRUE)]
  is <- vector("logical", length(names))
  for (i in seq_along(names)) {
    x_name <- names[i]
    x <- get(x = x_name, envir = env)
    is[i] <- is_number(x)
    if (is[i]) {
      sbf_save_number(
        x,
        x_name,
        sub = sub,
        main = main,
        signif = signif,
        protect = protect
      )
    }
  }
  names <- names[is]
  if (!length(names)) {
    warning("no numbers to save")
    return(invisible(character(0)))
  }
  names <- file_path(main, "numbers", sub, names)
  names <- p0(names, ".rds")
  invisible(names)
}

#' Save Strings
#'
#' @inheritParams sbf_save_objects
#' @inheritParams sbf_save_object
#' @return An invisible character vector of the paths to the saved objects.
#' @family save functions
#' @export
sbf_save_strings <- function(
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  env = parent.frame(),
  x_name = ".*",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_s3_class(env, "environment")
  chk_string(x_name)
  sub <- sanitize_sub(sub)

  names <- objects(envir = env)
  names <- names[grepl(x_name, names, perl = TRUE)]
  is <- vector("logical", length(names))
  for (i in seq_along(names)) {
    x_name <- names[i]
    x <- get(x = x_name, envir = env)
    is[i] <- is_string(x)
    if (is[i]) sbf_save_string(x, x_name, sub, main, protect = protect)
  }
  names <- names[is]
  if (!length(names)) {
    warning("no strings to save")
    return(invisible(character(0)))
  }
  names <- file_path(main, "strings", sub, names)
  names <- p0(names, ".rds")
  invisible(names)
}

#' Save Excels
#'
#' Saves data frames from the environment to their own excel workbook. Each table
#'   will be its own excel workbook.
#'
#' @param epgs The projection to convert to
#' @inheritParams sbf_save_datas
#' @family excel
#' @return An invisible string of the path to the saved data.frame
#' @family save functions
#' @examples
#' \dontrun{
#' sbf_save_excels()
#' }
#' @export
sbf_save_excels <- function(
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  env = parent.frame(),
  epgs = NULL,
  x_name = ".*",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_s3_class(env, "environment")
  chk_string(x_name)
  sub <- sanitize_sub(sub)

  names <- objects(envir = env)
  names <- names[grepl(x_name, names, perl = TRUE)]
  is <- vector("logical", length(names))
  for (i in seq_along(names)) {
    x_name <- names[i]
    x <- get(x = x_name, envir = env)
    is[i] <- is.data.frame(x)
    if (is[i]) {
      sbf_save_excel(x, x_name, 1L, sub, main, epgs = epgs, protect = protect)
    }
  }
  names <- names[is]
  if (!length(names)) {
    warning("no datas to save")
    return(invisible(character(0)))
  }
  names <- file_path(main, "excel", sub, names)
  names <- p0(names, ".xlsx")
  invisible(names)
}

save_gpkgs <- function(x, x_name, sub, main, all_sfcs, protect) {
  files <- character()
  active_sfc_column_name <- active_sfc_column_name(x)
  if (is.sf(x)) {
    files <- c(
      sbf_save_gpkg(
        x,
        x_name = x_name,
        main = main,
        sub = sub,
        protect = protect
      ),
      files
    )
    if (!all_sfcs) {
      return(files)
    }
  }
  sfc_column_names <- sfc_column_names(x)
  sfc_column_names <- setdiff(sfc_column_names, active_sfc_column_name)
  for (sfc_column_name in sfc_column_names) {
    x <- sf::st_set_geometry(x, sfc_column_name)
    x_name_column_name <- snakecase::to_snake_case(paste(
      x_name,
      sfc_column_name,
      "_"
    ))
    files <- c(
      sbf_save_gpkg(
        x,
        x_name = x_name_column_name,
        main = main,
        sub = sub,
        protect = protect
      ),
      files
    )
  }
  files
}

#' Save sf data frames to Geopackages
#'
#' An sf object of file name file_name is saved as file_name.gpkg.
#'
#' By default (`all_sfcs = TRUE`) non-active sfc columns are saved
#' as file_name_geometry_column_name.gpkg this includes data frames with
#' no active sfc column.
#'
#' @inheritParams sbf_save_objects
#' @inheritParams sbf_save_object
#' @param all_sfcs A flag specifying whether to save non-active sfc columns as geopackages.
#' @return An invisible character vector of the paths to the saved objects.
#' @family save functions
#' @export
sbf_save_gpkgs <- function(
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  env = parent.frame(),
  all_sfcs = TRUE,
  x_name = ".*",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  chk_s3_class(env, "environment")
  chk_string(x_name)
  sub <- sanitize_sub(sub)

  files <- character(0)
  names <- objects(envir = env)
  names <- names[grepl(x_name, names, perl = TRUE)]
  for (i in seq_along(names)) {
    x_name <- names[i]
    x <- get(x = x_name, envir = env)
    if (any_sfc(x)) {
      files <- c(
        files,
        save_gpkgs(
          x,
          sub = sub,
          main = main,
          x_name = x_name,
          all_sfcs = all_sfcs,
          protect = protect
        )
      )
    }
  }
  if (!length(files)) {
    warning("no sfs to save")
    return(invisible(character(0)))
  }
  files <- basename(files)
  names <- file_path(main, "gpkg", sub, files)
  invisible(names)
}

#' Save Data Frames to Existing Database
#'
#' By default, every table in the database must have a matching data frame
#' in `env`. To save a subset of the tables, specify `x_name` to match their
#' names.
#'
#' @inheritParams sbf_save_objects
#' @inheritParams sbf_save_object
#' @inheritParams sbf_open_db
#' @param db_name A string of the database name.
#' @inheritParams readwritesqlite::rws_write
#' @return An invisible character vector of the names of the tables saved.
#' @family save functions
#' @export
sbf_save_datas_to_db <- function(
  db_name = sbf_get_db_name(),
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  commit = TRUE,
  strict = TRUE,
  env = parent.frame(),
  silent = getOption("rws.silent", FALSE),
  x_name = ".*"
) {
  chk_s3_class(env, "environment")
  chk_string(x_name)
  chk_flag(silent)

  names <- objects(envir = env)
  names <- names[grepl(x_name, names, perl = TRUE)]

  datas <- mget(names, envir = env)
  datas <- datas[vapply(datas, is.data.frame, TRUE)]
  if (!length(datas)) {
    if (!silent) {
      warning("no datas matching regular expression '", x_name, "' to save")
    }
    return(invisible(character(0)))
  }

  conn <- sbf_open_db(db_name, sub = sub, main = main, exists = TRUE)
  on.exit(sbf_close_db(conn))

  rws_write(
    datas,
    exists = TRUE,
    commit = commit,
    strict = strict,
    conn = conn,
    silent = silent,
    # every table must be represented unless saving a subset
    all = missing(x_name),
    x_name = "x"
  )
}

#' Save Database to Excel Workbook
#'
#' Converts a database to an single excel workbook where each table is its own
#' spreadsheet.
#' @param exclude_tables A regular expression listing tables to be excluded.
#' Currently soft-deprecated. Use `x_name` instead.
#' @inheritParams sbf_save_workbook
#' @inheritParams sbf_open_db
#' @family excel
#' @family save functions
#' @examples
#' \dontrun{
#' sbf_save_db_to_workbook()
#'
#' # exclude the sites table
#' sbf_save_db_to_workbook(x_name = "^(?!sites$)")
#'
#' # exclude the sites and species table
#' sbf_save_db_to_workbook(x_name = "^(?!(sites|species)$)")
#' }
#' @export

sbf_save_db_to_workbook <- function(
  workbook_name = sbf_get_workbook_name(),
  db_name = sbf_get_db_name(),
  exclude_tables = "^$",
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  epgs = NULL,
  x_name = ".*",
  protect = getOption("sbf.protect", "none")
) {
  chk_protect(protect)
  if (!missing(exclude_tables)) {
    lifecycle::deprecate_soft(
      "1.0.1.9019",
      "sbf_save_db_to_workbook(exclude_tables)",
      "sbf_save_db_to_workbook(x_name)"
    )
  }

  chk_string(exclude_tables)
  chk_string(x_name)
  sub <- sanitize_sub(sub)

  conn <- sbf_open_db(db_name, sub = sub, main = main)
  on.exit(sbf_close_db(conn))
  datas <- rws_read(conn)
  datas <- datas[grepl(x_name, names(datas), perl = TRUE)]
  # exclude listed tables
  datas <- datas[!grepl(exclude_tables, names(datas), perl = TRUE)]
  if (!length(datas)) {
    warning("no datas to save")
    return(invisible(character(0)))
  }
  save_workbook(datas, sub, main, workbook_name, epgs, protect = protect)

  names <- file_path(main, "excel", sub, workbook_name)
  names <- p0(names, ".xlsx")
  invisible(names)
}

#' Download files from AWS S3
#'
#' @description
#' `r lifecycle::badge("deprecated")`
#'
#' `sbf_save_aws_files()` was moved to `subfoldr2ext::sbfx_save_aws_files()`.
#'
#' Download files from an AWS S3 bucket into the analysis.
#'
#' @param bucket_name A string of the AWS S3 bucket name.
#' @param data_type A string (by default `NULL`) for which data type to return.
#' Check the folder names within the shiny-upload in AWS for options common
#'   examples include punch-data, tracks, logger, image and pdf.
#' @param year A whole number (by default `NULL`) indicating which year to
#'   return. Format YYYY.
#' @param month A whole number (by default `NULL`) indicating which month to
#'   return. Format MM.
#' @param day A whole number (by default `NULL`) indicating which day to return.
#'   Format DD.
#' @param file_name A string (by default `NULL`) containing the name of the file
#'   to return. Do not include extension type.
#' @param file_extension A string (by default `NULL`) with the file extension to
#'   return. Do not include period.
#' @param max_request_size A whole number (by default `1000`) indicating the
#'   maximum number of files to be returned.
#' @param ask A flag specifying whether to ask before overwriting files.
#' @param silent A flag (by default `FALSE`) to silence messages about number of
#'   files returned. Set to `TRUE` to silence messages.
#' @param aws_access_key_id A string of your AWS user access key ID. The default
#'   is the environment variable named `AWS_ACCESS_KEY_ID`.
#' @param aws_secret_access_key A string of your AWS user secret access key. The
#'   default is the environment variable named `AWS_SECRET_ACCESS_KEY`.
#' @param region A string of the AWS region. The default is the environment
#'   variable named `AWS_REGION`.
#' @inheritParams sbf_save_object
#' @family save functions
#' @examples
#' \dontrun{
#' sbf_save_aws_files(
#'   bucket_name = "exploit-upload-poissonconsulting",
#'   data_type = "upload-recapture",
#'   year = 2021,
#'   file_name = "processed_data",
#'   file_extension = "csv"
#' )
#' }
#' @export
sbf_save_aws_files <- function(
  bucket_name,
  sub = sbf_get_sub(),
  main = sbf_get_main(),
  data_type = NULL,
  year = NULL,
  month = NULL,
  day = NULL,
  file_name = NULL,
  file_extension = NULL,
  max_request_size = 1000,
  ask = getOption("sbf.ask", TRUE),
  silent = TRUE,
  aws_access_key_id = Sys.getenv("AWS_ACCESS_KEY_ID"),
  aws_secret_access_key = Sys.getenv("AWS_SECRET_ACCESS_KEY"),
  region = Sys.getenv("AWS_REGION", "ca-central-1")
) {
  lifecycle::deprecate_stop(
    "0.2.0",
    "sbf_save_aws_files()",
    "subfoldr2ext::sbfx_save_aws_files()"
  )
}
