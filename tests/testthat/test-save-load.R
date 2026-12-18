withr::local_options(sbf.quiet = TRUE)

test_that("object", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- 1
  expect_warning(sbf_load_objects(), "no objects to load")

  expect_error(
    sbf_save_object(x_name = "x"),
    "argument \"x\" is missing, with no default"
  )
  expect_error(
    sbf_save_object(),
    "^`nchar[(]x_name[)]` must be greater than 0, not 0[.]$",
    class = "chk_error"
  )
  expect_identical(
    sbf_save_object(x),
    file.path(sbf_get_main(), "objects/x.rds")
  )
  expect_identical(sbf_load_object("x"), x)
  expect_identical(sbf_load_object("x", exists = NA), x)
  chk::expect_chk_error(sbf_load_object("x", exists = FALSE))
  chk::expect_chk_error(sbf_load_object("x2"))
  expect_null(sbf_load_object("x2", exists = FALSE))
  expect_null(sbf_load_object("x2", exists = NA))

  y <- 2
  expect_identical(
    sbf_save_objects(env = as.environment(list(x = x, y = y))),
    c(
      file.path(sbf_get_main(), "objects/x.rds"),
      file.path(sbf_get_main(), "objects/y.rds")
    )
  )
  expect_identical(
    sbf_save_objects(env = as.environment(list(x = x, y = y)), x_name = "^y$"),
    file.path(sbf_get_main(), "objects/y.rds")
  )
  x <- 0
  y <- 0
  expect_identical(sbf_load_objects(), c("x", "y"))
  expect_identical(x, 1)
  expect_identical(y, 2)

  expect_identical(sbf_reset_sub(), character(0))
  expect_identical(sbf_load_object("x"), x)

  expect_identical(
    list.files(file.path(sbf_get_main(), "objects")),
    sort(c("x.rds", "y.rds"))
  )

  data <- sbf_load_objects_recursive(".rds", sub = character(0))

  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("objects", "name", "sub", "file"))
  expect_identical(nrow(data), 0L)
  expect_type(data$objects, "list")

  data <- sbf_load_objects_recursive(
    include_root = FALSE,
    sub = character(0)
  )
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("objects", "name", "sub", "file"))
  expect_identical(nrow(data), 0L)

  data <- sbf_load_objects_recursive(sub = character(0))
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("objects", "name", "sub", "file"))
  expect_identical(unlist(data$objects), c(x, y))
  expect_identical(data$name, c("x", "y"))
  expect_identical(data$sub, c("", ""))
  expect_identical(
    data$file,
    c(
      file.path(sbf_get_main(), "objects/x.rds"),
      file.path(sbf_get_main(), "objects/y.rds")
    )
  )

  expect_identical(
    sbf_save_object(x, sub = "t2/t3"),
    file.path(sbf_get_main(), "objects/t2/t3/x.rds")
  )

  data <- sbf_load_objects_recursive(sub = character(0))
  expect_s3_class(data, "tbl_df")
  expect_identical(
    colnames(data),
    c("objects", "name", "sub", "sub1", "sub2", "file")
  )
  expect_type(data$objects, "list")
  expect_identical(unlist(data$objects), c(x, x, y))
  expect_identical(data$name, c("x", "x", "y"))
  expect_identical(data$sub1, c("t2", NA, NA))
  expect_identical(data$sub2, c("t3", NA, NA))
  expect_identical(data$sub, c("t2/t3", "", ""))
  expect_identical(
    data$file,
    c(
      file.path(sbf_get_main(), "objects/t2/t3/x.rds"),
      file.path(sbf_get_main(), "objects/x.rds"),
      file.path(sbf_get_main(), "objects/y.rds")
    )
  )

  data <- sbf_load_objects_recursive(sub = character(0), include_root = FALSE)
  expect_s3_class(data, "tbl_df")
  expect_identical(
    colnames(data),
    c("objects", "name", "sub", "sub1", "sub2", "file")
  )
  expect_identical(unlist(data$objects), x)
  expect_identical(data$name, "x")
  expect_identical(data$sub, "t2/t3")
  expect_identical(data$sub1, "t2")
  expect_identical(data$sub2, "t3")
  expect_identical(
    data$file,
    file.path(sbf_get_main(), "objects/t2/t3/x.rds")
  )

  data2 <- sbf_load_objects_recursive(
    "^x",
    sub = character(0),
    include_root = FALSE
  )
  expect_identical(data2, data)

  data <- sbf_load_objects_recursive(sub = "t2")
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("objects", "name", "sub", "file"))
  expect_identical(unlist(data$objects), x)
  expect_identical(data$name, "x")
  expect_identical(data$sub, "t3")
  expect_identical(
    data$file,
    file.path(sbf_get_main(), "objects/t2/t3/x.rds")
  )

  expect_message(expect_identical(
    sbf_reset_sub(rm = TRUE, ask = FALSE),
    character(0)
  ))
  chk::expect_chk_error(sbf_load_object("x"))
  expect_identical(sbf_set_sub("sub"), "sub")
  expect_identical(
    sbf_save_object(x),
    file.path(sbf_get_main(), "objects/sub/x.rds")
  )
  expect_identical(sbf_load_object("x"), x)
  expect_identical(sbf_load_object("x", exists = NA), x)
  chk::expect_chk_error(sbf_load_object("x", exists = FALSE))
  chk::expect_chk_error(sbf_load_object("x2"))
  expect_null(sbf_load_object("x2", exists = NA))
  expect_null(sbf_load_object("x2", exists = FALSE))
})

test_that("object", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- 1
  sbf_set_sub("one")
  sbf_save_object(x)

  data <- sbf_load_objects_recursive(sub = character(0))
  expect_s3_class(data, "tbl_df")
  expect_identical(
    colnames(data),
    c("objects", "name", "sub", "file")
  )
  expect_identical(data$sub, c("one"))

  sbf_set_sub("one", "two")
  sbf_save_object(x)

  data <- sbf_load_objects_recursive(sub = character(0))
  expect_s3_class(data, "tbl_df")
  expect_identical(
    colnames(data),
    c("objects", "name", "sub", "sub1", "sub2", "file")
  )
  expect_identical(data$sub, c("one/two", "one"))

  expect_identical(
    sbf_subs_object_recursive("x", sub = character(0)),
    c("one/two", "one")
  )
  expect_identical(
    sbf_subs_object_recursive("x2", sub = character(0)),
    character(0)
  )
})

test_that("spatial", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  # test empty batch load while folder empty
  expect_warning(sbf_load_spatials(), "no spatial to load")

  # test spatial checks
  y <- 1
  expect_error(check_spatial(), "argument \"x\" is missing, with no default")
  expect_error(
    check_spatial(y),
    "^`y` must inherit from S3 class 'sf', not S3 class 'numeric'[.]$"
  )
  expect_false(valid_spatial(y))

  y <- sf::st_point(c(0, 1)) |>
    sf::st_sfc() |>
    sf::st_as_sf()
  y <- y[0, ]
  expect_error(
    check_spatial(y),
    "^`nrow\\(y\\)` must be between 1 and Inf, not 0[.]$"
  )
  expect_false(valid_spatial(y))

  y <- sf::st_point(c(0, 1)) |>
    sf::st_sfc() |>
    sf::st_as_sf()
  expect_error(
    check_spatial(y),
    "^`ncol\\(y\\)` must be between 2 and Inf, not 1[.]$"
  )
  expect_false(valid_spatial(y))

  y <- data.frame(index = c(1, 2))
  y$geometry <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y <- sf::st_as_sf(y)
  expect_error(check_spatial(y), "^`y` must not have a missing projection[.]$")
  expect_false(valid_spatial(y))

  y <- data.frame(index = c(1, 2))
  y$geometry <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y$geometry2 <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y <- sf::st_as_sf(y, crs = 3264)
  expect_error(
    check_spatial(y),
    "^`y` must have exactly one geometry column[.]$"
  )
  expect_false(valid_spatial(y))

  y <- data.frame(index = c(1, 2))
  y$geometry <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y <- sf::st_as_sf(y, crs = 3264)
  y <- y[, 2:1]
  expect_error(
    check_spatial(y),
    "^`y` must not have a first \\(index\\) column that is also the geometry column[.]$"
  )
  expect_false(valid_spatial(y))

  y <- data.frame(index = c(1, NA))
  y$geometry <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y <- sf::st_as_sf(y, crs = 3264)
  expect_error(
    check_spatial(y),
    "^`y` must not have a first \\(index\\) column with missing values[.]$"
  )
  expect_false(valid_spatial(y))

  y <- data.frame(index = c(1, 1))
  y$geometry <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y <- sf::st_as_sf(y, crs = 3264)
  expect_error(
    check_spatial(y),
    "^`y` must not have a first \\(index\\) column with duplicated values[.]$"
  )
  expect_false(valid_spatial(y))
  # test that spatial check remains within context of higher function
  expect_error(
    sbf_save_spatial(y),
    "^`y` must not have a first \\(index\\) column with duplicated values[.]$"
  )

  # test case where checks pass
  y <- data.frame(index = c(1, 2))
  y$geometry <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y <- sf::st_as_sf(y, crs = 3264)
  expect_identical(check_spatial(y), y)
  expect_true(valid_spatial(y))

  # test save/load spatial
  expect_error(sbf_save_spatial(), "argument \"x\" is missing, with no default")

  y <- data.frame(index = c(1, 2))
  y$geometry <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y <- sf::st_as_sf(y, crs = 3264)
  sbf_save_spatial(y)
  expect_identical(
    sbf_save_spatial(y),
    file.path(sbf_get_main(), "spatial/y.rds")
  )
  expect_identical(sbf_load_spatial("y"), y)
  chk::expect_chk_error(sbf_load_spatial("y2"))
  expect_true(file.exists(file.path(sbf_get_main(), "spatial", "y.rds")))
  expect_false(file.exists(file.path(sbf_get_main(), "spatial", "y2.rds")))
  suppressMessages(sbf_rm_main(ask = FALSE))

  # overwrite good obj with bad, then check load in warnings
  y <- data.frame(index = c(1, 2))
  y$geometry <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y <- sf::st_as_sf(y, crs = 3264)
  sbf_save_spatial(y)

  y <- data.frame(x = 1)
  saveRDS(y, file = file.path(sbf_get_main(), "spatial", "y.rds"))
  saveRDS(y, file = file.path(sbf_get_main(), "spatial", "x.rds"))
  expect_warning(sbf_load_spatial("y"), "^`y`is not a valid spatial object[.]$")

  warnings <- capture_warnings(sbf_load_spatials())
  expect_identical(warnings[1], "`x`is not a valid spatial object.")
  expect_identical(warnings[2], "`y`is not a valid spatial object.")
  suppressMessages(sbf_rm_main(ask = FALSE))

  # test pluralised spatial funs
  y <- data.frame(index = c(1, 2))
  y$geometry <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y <- sf::st_as_sf(y, crs = 3264)
  z <- y

  expect_identical(
    sbf_save_spatials(env = as.environment(list(y = y, z = z))),
    c(
      file.path(sbf_get_main(), "spatial/y.rds"),
      file.path(sbf_get_main(), "spatial/z.rds")
    )
  )

  expect_identical(
    list.files(file.path(sbf_get_main(), "spatial")),
    sort(c("y.rds", "z.rds"))
  )

  expect_identical(
    sbf_save_spatials(env = as.environment(list(y = y, z = z)), x_name = "^z$"),
    file.path(sbf_get_main(), "spatial/z.rds")
  )
  y <- 0
  z <- 0
  expect_identical(sbf_load_spatials(), c("y", "z"))
  y2 <- data.frame(index = c(1, 2))
  y2$geometry <- sf::st_point(c(0, 1)) |> sf::st_sfc()
  y2 <- sf::st_as_sf(y, crs = 3264)
  z2 <- y2
  expect_identical(y, y2)
  expect_identical(z, z2)
  suppressMessages(sbf_rm_main(ask = FALSE))
})

test_that("data", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  y <- 1
  expect_warning(sbf_load_datas(), "no data to load")

  expect_error(sbf_save_data(), "argument \"x\" is missing, with no default")
  expect_error(
    sbf_save_data(y),
    "^`x` must inherit from S3 class 'data.frame', not S3 class 'numeric'[.]$",
    class = "chk_error"
  )
  x <- data.frame(x = 1)
  expect_identical(sbf_save_data(x), file.path(sbf_get_main(), "data/x.rds"))
  expect_identical(sbf_load_data("x"), x)
  chk::expect_chk_error(sbf_load_data("x2"))

  expect_true(file.exists(file.path(sbf_get_main(), "data", "x.rds")))
  expect_false(file.exists(file.path(sbf_get_main(), "data", "x2.rds")))

  y <- data.frame(z = 3)
  expect_identical(
    sbf_save_datas(env = as.environment(list(x = x, y = y))),
    c(
      file.path(sbf_get_main(), "data/x.rds"),
      file.path(sbf_get_main(), "data/y.rds")
    )
  )
  expect_identical(
    list.files(file.path(sbf_get_main(), "data")),
    sort(c("x.rds", "y.rds"))
  )
  x <- 0
  y <- 0
  expect_identical(sbf_load_datas(x_name = "^y$"), "y")
  expect_identical(x, 0)
  expect_identical(y, data.frame(z = 3))

  y <- 0
  expect_identical(sbf_load_datas(x_name = "^(?!y$)"), "x")
  expect_identical(x, data.frame(x = 1))
  expect_identical(y, 0)

  x <- 0
  y <- 0
  expect_identical(sbf_load_datas(), c("x", "y"))
  expect_identical(x, data.frame(x = 1))
  expect_identical(y, data.frame(z = 3))

  z <- data.frame(z = 3)
  expect_identical(
    sbf_save_datas(x_name = "x|z"),
    c(
      file.path(sbf_get_main(), "data/x.rds"),
      file.path(sbf_get_main(), "data/z.rds")
    )
  )

  data <- sbf_load_datas_recursive()
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("data", "name", "sub", "file"))
  expect_identical(data$data[[1]], data.frame(x = 1))
  expect_identical(data$name, c("x", "y", "z"))
  expect_identical(
    data$file,
    c(
      file.path(sbf_get_main(), "data/x.rds"),
      file.path(sbf_get_main(), "data/y.rds"),
      file.path(sbf_get_main(), "data/z.rds")
    )
  )

  expect_identical(sbf_reset_sub(), character(0))
  expect_identical(sbf_load_data("x"), x)
  expect_message(expect_identical(
    sbf_reset_sub(rm = TRUE, ask = FALSE),
    character(0)
  ))
  chk::expect_chk_error(sbf_load_data("x"))
  expect_identical(sbf_set_sub("sub"), "sub")
  expect_identical(
    sbf_save_data(x),
    file.path(sbf_get_main(), "data/sub/x.rds")
  )
  expect_identical(sbf_load_data("x"), x)
  expect_identical(sbf_load_data("x", exists = NA), x)
  chk::expect_chk_error(sbf_load_data("x", exists = FALSE))
  chk::expect_chk_error(sbf_load_data("x2"))
  expect_null(sbf_load_data("x2", exists = NA))
  expect_null(sbf_load_data("x2", exists = FALSE))
})

test_that("number", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  y <- numeric(0)
  expect_warning(sbf_load_numbers(), "no numbers to load")
  expect_error(
    sbf_save_number(),
    "argument \"x\" is missing, with no default"
  )
  expect_error(
    sbf_save_number(y),
    "^`x` must be a number [(]non-missing numeric scalar[)][.]$",
    class = "chk_error"
  )
  x <- 1L
  expect_identical(
    sbf_save_number(x),
    file.path(sbf_get_main(), "numbers/x.rds")
  )

  expect_true(file.exists(file.path(sbf_get_main(), "numbers", "x.rds")))
  expect_false(file.exists(file.path(sbf_get_main(), "numbers", "x2.rds")))

  expect_identical(sbf_load_number("x"), 1)
  expect_identical(
    list.files(file.path(sbf_get_main(), "numbers")),
    sort(c("x.csv", "x.yaml", "x.rds"))
  )
  csv <- read.csv(file.path(sbf_get_main(), "numbers", "x.csv"))
  expect_equal(csv, data.frame(x = 1))

  y <- 3
  expect_identical(
    sbf_save_numbers(env = as.environment(list(x = x, y = y))),
    c(
      file.path(sbf_get_main(), "numbers/x.rds"),
      file.path(sbf_get_main(), "numbers/y.rds")
    )
  )
  expect_identical(
    list.files(file.path(sbf_get_main(), "numbers")),
    sort(c("x.csv", "x.yaml", "x.rds", "y.csv", "y.yaml", "y.rds"))
  )
  expect_identical(
    sbf_save_numbers(env = as.environment(list(x = x, y = y)), x_name = "^y$"),
    file.path(sbf_get_main(), "numbers/y.rds")
  )
  x <- 0
  y <- 0
  expect_identical(sbf_load_numbers(), c("x", "y"))
  expect_identical(x, 1)
  expect_identical(y, 3)

  data <- sbf_load_numbers_recursive()
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("numbers", "name", "sub", "file"))
  expect_identical(data$numbers, c(1, 3))
  expect_identical(data$name, c("x", "y"))
  expect_identical(
    data$file,
    c(
      file.path(sbf_get_main(), "numbers/x.rds"),
      file.path(sbf_get_main(), "numbers/y.rds")
    )
  )

  chk::expect_chk_error(sbf_load_number("x2"))
  expect_identical(sbf_reset_sub(), character(0))
  expect_identical(sbf_load_number("x"), 1)
  expect_message(expect_identical(
    sbf_reset_sub(rm = TRUE, ask = FALSE),
    character(0)
  ))
  chk::expect_chk_error(sbf_load_number("x"))
  expect_identical(sbf_set_sub("sub"), "sub")
  expect_identical(
    sbf_save_number(x),
    file.path(sbf_get_main(), "numbers/sub/x.rds")
  )
  expect_identical(sbf_load_number("x"), 1)
  expect_identical(sbf_load_number("x", exists = NA), 1)
  chk::expect_chk_error(sbf_load_number("x2", exists = TRUE))
  expect_null(sbf_load_number("x2", exists = NA))
  expect_null(sbf_load_number("x2", exists = FALSE))

  z <- 4L
  expect_identical(
    sbf_save_number(z, x_name = "important_num"),
    file.path(sbf_get_main(), "numbers/sub/important_num.rds")
  )
  expect_true(file.exists(file.path(
    sbf_get_main(),
    "numbers/sub/important_num.rds"
  )))
  expect_false(file.exists(file.path(sbf_get_main(), "numbers/sub/z.rds")))
  expect_identical(sbf_load_number("important_num"), 4)
  csv <- read.csv(file.path(sbf_get_main(), "numbers/sub/important_num.csv"))
  expect_equal(csv, data.frame(x = 4))

  sbf_save_number(66666.6666, x_name = "sixes")
  expect_identical(sbf_load_number("sixes"), 66666.6666)

  sbf_save_number(66666.6666, x_name = "sixes", signif = 4)
  expect_identical(sbf_load_number("sixes"), 66670)

  withr::local_options(list(sbf.signif = 5))
  sbf_save_number(66666.6666, x_name = "sixes")
  expect_identical(sbf_load_number("sixes"), 66667)
})

test_that("string", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  y <- "two words"
  expect_warning(sbf_load_strings(), "no strings to load")
  expect_error(
    sbf_save_string(),
    "argument \"x\" is missing, with no default"
  )
  expect_identical(
    sbf_save_string(y),
    file.path(sbf_get_main(), "strings/y.rds")
  )

  expect_true(file.exists(file.path(sbf_get_main(), "strings", "y.rds")))
  expect_false(file.exists(file.path(sbf_get_main(), "strings", "x2.rds")))

  expect_identical(sbf_load_string("y"), "two words")
  expect_identical(
    list.files(file.path(sbf_get_main(), "strings")),
    sort(c("y.yaml", "y.rds", "y.txt"))
  )
  txt <- readLines(file.path(sbf_get_main(), "strings", "y.txt"), warn = FALSE)
  expect_equal(txt, "two words")

  x <- "one"
  expect_identical(
    sbf_save_strings(env = as.environment(list(x = x, y = y))),
    c(
      file.path(sbf_get_main(), "strings/x.rds"),
      file.path(sbf_get_main(), "strings/y.rds")
    )
  )
  expect_identical(
    list.files(file.path(sbf_get_main(), "strings")),
    sort(c("x.yaml", "x.rds", "x.txt", "y.yaml", "y.rds", "y.txt"))
  )
  expect_identical(
    sbf_save_strings(env = as.environment(list(x = x, y = y)), x_name = "^y$"),
    file.path(sbf_get_main(), "strings/y.rds")
  )
  x <- 0
  y <- 0
  expect_identical(sbf_load_strings(), c("x", "y"))
  expect_identical(x, "one")
  expect_identical(y, "two words")

  data <- sbf_load_strings_recursive()
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("strings", "name", "sub", "file"))
  expect_identical(data$strings, c("one", "two words"))
  expect_identical(data$name, c("x", "y"))
  expect_identical(
    data$file,
    c(
      file.path(sbf_get_main(), "strings/x.rds"),
      file.path(sbf_get_main(), "strings/y.rds")
    )
  )

  chk::expect_chk_error(sbf_load_string("x2"))
  expect_identical(sbf_reset_sub(), character(0))
  expect_identical(sbf_load_string("y"), "two words")
  expect_message(expect_identical(
    sbf_reset_sub(rm = TRUE, ask = FALSE),
    character(0)
  ))
  chk::expect_chk_error(sbf_load_string("x"))
  expect_identical(sbf_set_sub("sub"), "sub")
  expect_identical(
    sbf_save_string(y),
    file.path(sbf_get_main(), "strings/sub/y.rds")
  )
  expect_identical(sbf_load_string("y"), "two words")
  expect_identical(sbf_load_string("y", exists = NA), "two words")
  chk::expect_chk_error(sbf_load_string("y", exists = FALSE))
  chk::expect_chk_error(sbf_load_string("x2"))
  expect_null(sbf_load_string("x2", exists = NA))
  expect_null(sbf_load_string("x2", exists = FALSE))

  data <- sbf_load_strings_recursive()
  expect_identical(colnames(data), c("strings", "name", "sub", "file"))
  expect_identical(data$strings, "two words")
  expect_identical(data$name, "y")
  expect_identical(sbf_load_strings_recursive(tag = "y"), data[-1, ])
})

test_that("datas_to_db", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- data.frame(x = 1)
  y <- data.frame(z = 3)
  expect_error(
    sbf_save_datas_to_db(env = as.environment(list(x = x, y = y))),
    "^`file` must specify an existing file [(]'.*dbs/database.sqlite' can't be found[)].$",
    class = "chk_error"
  )

  conn <- sbf_open_db(exists = NA)
  withr::defer(suppressWarnings(DBI::dbDisconnect(conn)))
  expect_identical(
    list.files(file.path(sbf_get_main(), "dbs")),
    "database.sqlite"
  )

  expect_error(
    sbf_save_datas_to_db(env = as.environment(list(x = x, y = y))),
    "The following data frames in 'x' are unrecognised: 'x' and 'y'; but exists = TRUE."
  )

  DBI::dbExecute(
    conn,
    "CREATE TABLE x (
                  x INTEGER PRIMARY KEY NOT NULL)"
  )

  sbf_execute_db(
    "CREATE TABLE y (
                  z INTEGER PRIMARY KEY NOT NULL)"
  )

  expect_identical(
    sbf_save_datas_to_db(env = as.environment(list(x = x, y = y))),
    c("x", "y")
  )

  expect_error(
    sbf_save_datas_to_db(env = as.environment(list(x = x, y = y))),
    "UNIQUE constraint failed: x.x"
  )

  expect_true(sbf_close_db(conn))
  x <- 0
  y <- 0

  expect_error(
    sbf_load_datas_from_db("z"),
    "^`file` must specify an existing file [(]'.*dbs/z.sqlite' can't be found[)].$",
    class = "chk_error"
  )
  expect_identical(sbf_load_datas_from_db(), c("x", "y"))
  expect_identical(x, tibble::tibble(x = 1L))
  expect_identical(y, tibble::tibble(z = 3L))
  expect_identical(
    sbf_load_datas_from_db(rename = function(x) paste0("db", x)),
    c("dbx", "dby")
  )
  expect_identical(dbx, tibble::tibble(x = 1L))
  expect_identical(dby, tibble::tibble(z = 3L))

  x <- 0
  y <- 0
  expect_identical(sbf_load_datas_from_db(x_name = "^(?!y$)"), "x")
  expect_identical(x, tibble::tibble(x = 1L))
  expect_identical(y, 0)
  expect_warning(
    expect_identical(sbf_load_datas_from_db(x_name = "^nope$"), character(0)),
    "no data to load"
  )

  expect_error(
    sbf_save_data_to_db(x, db_name = "database"),
    "UNIQUE constraint failed: x.x"
  )
  x$x <- 4
  file <- sbf_save_data_to_db(x, db_name = "database")
  expect_match(file, ".+/dbs/database.sqlite")
  expect_identical(sbf_load_data_from_db("x"), tibble::tibble(x = c(1L, 4L)))

  expect_identical(
    sbf_load_db_metatable(),
    tibble::tibble(
      Table = c("X", "Y"),
      Column = c("X", "Z"),
      Meta = c(NA_character_, NA_character_),
      Description = c(NA_character_, NA_character_)
    )
  )

  x <- sbf_load_db_metatable()
  x$Description <- c("xy", "the End.")
  expect_identical(
    sbf_save_db_metatable_descriptions(x),
    x[c("Table", "Column", "Description")]
  )
  expect_identical(x, sbf_load_db_metatable())
  expect_identical(
    sbf_save_db_metatable_descriptions(x),
    x[0, c("Table", "Column", "Description")]
  )
  expect_identical(
    sbf_save_db_metatable_descriptions(x, overwrite = TRUE),
    x[c("Table", "Column", "Description")]
  )
  x$Description <- c("xzy", NA)
  expect_identical(
    sbf_save_db_metatable_descriptions(x),
    x[0, c("Table", "Column", "Description")]
  )
  expect_identical(
    sbf_save_db_metatable_descriptions(x, overwrite = TRUE),
    x[c("Table", "Column", "Description")]
  )
  expect_identical(x, sbf_load_db_metatable())
  x$Description <- c("notxzy", "yes")
  expect_identical(sbf_save_db_metatable_descriptions(x)$Description, "yes")
  expect_identical(
    sbf_save_db_metatable_descriptions(x),
    x[0, c("Table", "Column", "Description")]
  )
  expect_identical(
    sbf_save_db_metatable_descriptions(x, overwrite = TRUE),
    x[c("Table", "Column", "Description")]
  )

  x$Table[1] <- "NotTable"
  expect_error(sbf_save_db_metatable_descriptions(x))
  expect_identical(
    sbf_save_db_metatable_descriptions(x, strict = FALSE),
    x[0, c("Table", "Column", "Description")]
  )
  expect_identical(
    sbf_save_db_metatable_descriptions(
      x,
      strict = FALSE,
      overwrite = TRUE
    )$Description,
    "yes"
  )

  x$Table[1] <- "X"
  x$Description <- NA_character_
  expect_identical(
    sbf_save_db_metatable_descriptions(x, overwrite = TRUE),
    x[c("Table", "Column", "Description")]
  )

  expect_identical(sbf_load_db_metatable(), x)

  expect_identical(
    sbf_save_db_metatable_descriptions(x),
    x[c("Table", "Column", "Description")]
  )
})

test_that("sbf_save_datas_to_db saves a subset of tables with x_name", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  conn <- sbf_open_db(exists = NA)
  withr::defer(suppressWarnings(DBI::dbDisconnect(conn)))
  DBI::dbExecute(conn, "CREATE TABLE x (x INTEGER PRIMARY KEY NOT NULL)")
  DBI::dbExecute(conn, "CREATE TABLE y (z INTEGER PRIMARY KEY NOT NULL)")

  # n is not a data frame and should be ignored
  env <- as.environment(list(
    x = data.frame(x = 1),
    y = data.frame(z = 3),
    n = 1
  ))

  expect_error(
    sbf_save_datas_to_db(env = as.environment(list(x = data.frame(x = 1)))),
    "not represented"
  )
  expect_identical(
    sbf_save_datas_to_db(env = env, x_name = "^(x|n)$"),
    "x"
  )
  expect_identical(DBI::dbReadTable(conn, "x"), data.frame(x = 1L))
  expect_identical(nrow(DBI::dbReadTable(conn, "y")), 0L)

  expect_warning(
    expect_identical(
      sbf_save_datas_to_db(env = env, x_name = "^nope$"),
      character(0)
    ),
    "no datas matching regular expression '\\^nope\\$' to save"
  )
  expect_no_warning(
    sbf_save_datas_to_db(env = env, x_name = "^nope$", silent = TRUE)
  )
})

test_that("table", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  y <- 1
  expect_warning(sbf_load_tables(), "no tables to load")
  expect_error(
    sbf_save_table(),
    "argument \"x\" is missing, with no default"
  )
  expect_error(
    sbf_save_table(y),
    "^`x` must inherit from S3 class 'data.frame', not S3 class 'numeric'[.]$",
    class = "chk_error"
  )
  x <- data.frame(x = 1)
  expect_error(
    sbf_save_table(data.frame(zz = I(list(t = 3))), x_name = "y"),
    "^The following columns in `x` are not logical, numeric, character, factor, Date, hms or POSIXct: 'zz'[.]$",
    class = "chk_error"
  )

  expect_identical(sbf_save_table(x), file.path(sbf_get_main(), "tables/x.rds"))

  expect_true(file.exists(file.path(sbf_get_main(), "tables/x.rds")))
  expect_false(file.exists(file.path(sbf_get_main(), "tables/x2.rds")))

  expect_identical(sbf_load_table("x"), x)
  expect_identical(
    list.files(file.path(sbf_get_main(), "tables")),
    sort(c("x.yaml", "x.csv", "x.md", "x.rds"))
  )
  csv <- read.csv(file.path(sbf_get_main(), "tables", "x.csv"))
  expect_equal(csv, x)
  meta <- yaml::read_yaml(file.path(sbf_get_main(), "tables", "x.yaml"))
  expect_identical(
    meta,
    list(caption = "", report = TRUE, tag = "", notes = "")
  )

  y <- data.frame(z = 2L)
  expect_identical(
    sbf_save_table(y, report = FALSE, caption = "A caption"),
    file.path(sbf_get_main(), "tables/y.rds")
  )
  x <- 0
  y <- 0
  expect_identical(sbf_load_tables(), c("x", "y"))
  expect_identical(x, data.frame(x = 1))
  expect_identical(y, data.frame(z = 2L))

  data <- sbf_load_tables_recursive()
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("tables", "name", "sub", "file"))
  expect_identical(data$tables[[1]], data.frame(x = 1))
  expect_identical(data$name, c("x", "y"))
  expect_identical(
    data$file,
    c(
      file.path(sbf_get_main(), "tables/x.rds"),
      file.path(sbf_get_main(), "tables/y.rds")
    )
  )

  data2 <- sbf_load_tables_recursive(meta = TRUE)
  expect_identical(
    colnames(data2),
    c(
      "tables",
      "name",
      "sub",
      "file",
      "caption",
      "report",
      "tag",
      "notes"
    )
  )
  expect_identical(data2[c("tables", "name", "sub", "file")], data)
  expect_identical(data2$caption, c("", "A caption"))
  expect_identical(data2$report, c(TRUE, FALSE))

  expect_identical(data$tables[[1]], data.frame(x = 1))
  expect_identical(data$name, c("x", "y"))
  expect_identical(
    data$file,
    c(
      file.path(sbf_get_main(), "tables/x.rds"),
      file.path(sbf_get_main(), "tables/y.rds")
    )
  )

  chk::expect_chk_error(sbf_load_table("x2"))
  expect_identical(sbf_reset_sub(), character(0))
  expect_identical(sbf_load_table("x"), x)
  expect_message(expect_identical(
    sbf_reset_sub(rm = TRUE, ask = FALSE),
    character(0)
  ))
  chk::expect_chk_error(sbf_load_table("x"))
  expect_identical(sbf_set_sub("sub"), "sub")
  expect_identical(
    sbf_save_table(x),
    file.path(sbf_get_main(), "tables/sub/x.rds")
  )
  expect_identical(sbf_load_table("x"), x)
  expect_identical(sbf_load_table("x", exists = NA), x)
  chk::expect_chk_error(sbf_load_table("x", exists = FALSE))
  chk::expect_chk_error(sbf_load_table("x2"))
  expect_null(sbf_load_table("x2", exists = NA))
  chk::expect_chk_error(sbf_load_table("x2", exists = TRUE))
})

test_that("block", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  y <- "two words"
  expect_warning(sbf_load_blocks(), "no blocks to load")
  expect_error(sbf_save_block(), "argument \"x\" is missing, with no default")
  expect_identical(sbf_save_block(y), file.path(sbf_get_main(), "blocks/y.rds"))

  expect_true(file.exists(file.path(sbf_get_main(), "blocks/y.rds")))
  expect_false(file.exists(file.path(sbf_get_main(), "blocks/x2.rds")))

  expect_identical(sbf_load_block("y"), "two words")
  expect_identical(
    list.files(file.path(sbf_get_main(), "blocks")),
    sort(c("y.yaml", "y.rds", "y.txt"))
  )
  txt <- readLines(file.path(sbf_get_main(), "blocks", "y.txt"), warn = FALSE)
  expect_equal(txt, "two words")

  one <- "some code"
  expect_identical(
    sbf_save_block(one, tag = "R"),
    file.path(sbf_get_main(), "blocks/one.rds")
  )
  one <- 0
  y <- 0
  expect_identical(sbf_load_blocks(), c("one", "y"))
  expect_identical(one, "some code")
  expect_identical(y, "two words")

  data <- sbf_load_blocks_recursive()
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("blocks", "name", "sub", "file"))
  expect_identical(data$blocks, c("some code", "two words"))
  expect_identical(data$name, c("one", "y"))
  expect_identical(
    data$file,
    c(
      file.path(sbf_get_main(), "blocks/one.rds"),
      file.path(sbf_get_main(), "blocks/y.rds")
    )
  )

  data2 <- sbf_load_blocks_recursive(meta = TRUE)
  expect_identical(
    colnames(data2),
    c(
      "blocks",
      "name",
      "sub",
      "file",
      "caption",
      "report",
      "tag",
      "notes"
    )
  )
  expect_identical(data2[c("blocks", "name", "sub", "file")], data)
  expect_identical(data2$tag, c("R", ""))

  data3 <- sbf_load_blocks_recursive(meta = TRUE, tag = "R")
  expect_identical(data3, data2[1, ])

  chk::expect_chk_error(sbf_load_block("x2"))
  expect_identical(sbf_reset_sub(), character(0))
  expect_identical(sbf_load_block("y"), "two words")
  expect_message(expect_identical(
    sbf_reset_sub(rm = TRUE, ask = FALSE),
    character(0)
  ))
  chk::expect_chk_error(sbf_load_block("x"))
  expect_identical(sbf_set_sub("sub"), "sub")
  expect_identical(
    sbf_save_block(y),
    file.path(sbf_get_main(), "blocks/sub/y.rds")
  )
  expect_identical(sbf_load_block("y"), "two words")
  expect_identical(sbf_load_block("y", exists = NA), "two words")
  chk::expect_chk_error(sbf_load_block("y", exists = FALSE))
  chk::expect_chk_error(sbf_load_block("x2"))
  expect_null(sbf_load_block("x2", exists = NA))
  expect_null(sbf_load_block("x2", exists = FALSE))
})

test_that("plot", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  sbf_close_windows()

  y <- 1
  expect_error(
    sbf_save_plot(y),
    "^`x` must inherit from S3 class 'ggplot', not S3 class 'numeric'[.]$",
    class = "chk_error"
  )

  x <- ggplot2::ggplot()
  expect_identical(sbf_save_plot(x), file.path(sbf_get_main(), "plots/x.rds"))
  expect_true(all.equal(sbf_load_plot("x"), x))
  expect_identical(sbf_load_plot_data("x"), data.frame())

  expect_true(file.exists(file.path(sbf_get_main(), "plots/x.rds")))
  expect_false(file.exists(file.path(sbf_get_main(), "plots/x2.rds")))

  # x has no csv or xlsx because it has no main data or layers
  expect_identical(
    list.files(file.path(sbf_get_main(), "plots")),
    c("x.png", "x.rds", "x.yaml")
  )

  y <- ggplot2::ggplot(
    data = data.frame(x = 1, y = 2, z = NA_real_),
    ggplot2::aes(x = x, y = y)
  )
  expect_identical(sbf_save_plot(y), file.path(sbf_get_main(), "plots/y.rds"))
  expect_false(file.exists(paste0(sbf_get_main(), "plots/y.csv")))

  y <- ggplot2::ggplot(
    data = data.frame(x = 1:3, y = 2:4, z = NA_real_),
    ggplot2::aes(x = x, y = y)
  )
  expect_identical(sbf_save_plot(y), file.path(sbf_get_main(), "plots/y.rds"))
  expect_identical(
    list.files(file.path(sbf_get_main(), "plots")),
    sort(c(
      # x has no csv or xlsx because it has no main data or layers
      "x.png",
      "x.yaml",
      "x.rds",
      # y has a csv and xlsx because it has main data despite having no layers
      "y.csv",
      "y.md",
      "y.png",
      "y.yaml",
      "y.rds",
      "y.xlsx"
    ))
  )
  expect_identical(
    read.csv(file.path(sbf_get_main(), "plots/y.csv")),
    data.frame(x = 1:3, y = 2:4)
  )

  expect_identical(sbf_save_plot(y), file.path(sbf_get_main(), "plots/y.rds"))
  expect_true(all.equal(sbf_load_plot("y"), y))
  expect_identical(
    sbf_load_plot_data("y"),
    data.frame(x = 1:3, y = 2:4, z = NA_real_)
  )
  expect_identical(
    read.csv(file.path(sbf_get_main(), "plots", "y.csv")),
    data.frame(x = 1:3, y = 2:4)
  )
  expect_identical(
    readxl::read_xlsx(file.path(sbf_get_main(), "plots", "y.xlsx")),
    dplyr::tibble(x = as.numeric(1:3), y = as.numeric(2:4))
  )
  expect_identical(
    readxl::excel_sheets(file.path(sbf_get_main(), "plots", "y.xlsx")),
    "1_0_data"
  )

  expect_identical(sbf_load_plots_data(), c("x", "y"))
  expect_identical(x, data.frame())
  expect_identical(y, data.frame(x = 1:3, y = 2:4, z = NA_real_))

  z <- ggplot2::ggplot(
    data = data.frame(x = 2, y = 3),
    ggplot2::aes(x = x, y = y)
  )
  expect_identical(sbf_save_plot(z), file.path(sbf_get_main(), "plots/z.rds"))
  expect_true(all.equal(sbf_load_plot("z"), z))

  t <- ggplot2::ggplot(
    data = data.frame(x = c(2, 3), y = c(3, 2)),
    ggplot2::aes(x = x, y = y)
  )
  expect_identical(
    sbf_save_plot(
      # saves last plot as "plot"
      csv = 1L,
      dpi = 320L,
      caption = "one c",
      report = FALSE,
      width = 2.55,
      height = 3L,
      units = "cm"
    ),
    file.path(sbf_get_main(), "plots/plot.rds")
  )
  expect_true(all.equal(sbf_load_plot("plot"), t))

  expect_identical(
    list.files(file.path(sbf_get_main(), "plots")),
    c(
      "plot.csv", # empty as data exceeds csv row limit
      "plot.md",
      "plot.png",
      "plot.rds",
      "plot.xlsx",
      "plot.yaml", # has data but no layers
      "x.png",
      "x.rds",
      "x.yaml", # no data or layers
      "y.csv",
      "y.md",
      "y.png",
      "y.rds",
      "y.xlsx",
      "y.yaml", # has data but no layers
      "z.csv", # empty as one-row data is uninformative
      "z.md",
      "z.png",
      "z.rds",
      "z.xlsx", # empty as one-row data is uninformative
      "z.yaml" # dataset has only one row and no layers
    )
  )

  data <- sbf_load_plots_recursive()
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("plots", "name", "sub", "file"))
  expect_s3_class(data$plots[[2]], "ggplot")
  expect_identical(data$name, c("plot", "x", "y", "z"))
  expect_identical(
    data$file,
    c(
      file.path(sbf_get_main(), "plots/plot.rds"),
      file.path(sbf_get_main(), "plots/x.rds"),
      file.path(sbf_get_main(), "plots/y.rds"),
      file.path(sbf_get_main(), "plots/z.rds")
    )
  )

  data2 <- sbf_load_plots_recursive(meta = TRUE)
  expect_identical(
    colnames(data2),
    c(
      "plots",
      "name",
      "sub",
      "file",
      "caption",
      "report",
      "tag",
      "notes",
      "width",
      "height",
      "dpi"
    )
  )
  expect_identical(data2$caption[1:2], c("one c", ""))
  expect_identical(data2$report[1:2], c(FALSE, TRUE))
  expect_equal(data2$width[1:2], c(1.003937, 6.000000))
  expect_equal(data2$height[1:2], c(1.181102, 6.000000), tolerance = 1e-06)
  expect_identical(data2$dpi[1:2], c(320, 300))

  data <- sbf_load_plots_data_recursive()
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("plots_data", "name", "sub", "file"))
  expect_identical(data$plots_data[[2]], data.frame())
  expect_identical(data$name, c("plot", "x", "y", "z"))
  expect_identical(
    data$file,
    c(
      file.path(sbf_get_main(), "plots/plot.rds"),
      file.path(sbf_get_main(), "plots/x.rds"),
      file.path(sbf_get_main(), "plots/y.rds"),
      file.path(sbf_get_main(), "plots/z.rds")
    )
  )

  # tests for checking that data for different layers save individually
  # and redundantly
  p_layers <- ggplot2::ggplot() +
    ggplot2::facet_wrap(~Species) +
    ggplot2::geom_point(ggplot2::aes(mpg, cyl), datasets::mtcars) +
    ggplot2::geom_line(ggplot2::aes(mpg, cyl), datasets::mtcars) +
    ggplot2::geom_line(
      ggplot2::aes(Sepal.Length, Petal.Length),
      datasets::iris
    ) +
    ggplot2::geom_smooth(
      ggplot2::aes(Sepal.Length, Petal.Length),
      datasets::iris,
      method = "loess",
      formula = y ~ x
    )

  expect_identical(
    sbf_save_plot(p_layers),
    file.path(sbf_get_main(), "plots", "p_layers.rds")
  )
  expect_identical(
    list.files(file.path(sbf_get_main(), "plots")),
    c(
      "p_layers.png",
      "p_layers.rds",
      "p_layers.xlsx",
      "p_layers.yaml", # has data & layers
      "plot.csv", # empty as data exceeds csv row limit
      "plot.md",
      "plot.png",
      "plot.rds",
      "plot.xlsx",
      "plot.yaml", # has data but no layers
      "x.png",
      "x.rds",
      "x.yaml", # no data or layers
      "y.csv",
      "y.md",
      "y.png",
      "y.rds",
      "y.xlsx",
      "y.yaml", # has data but no layers
      "z.csv", # empty as one-row data is uninformative
      "z.md",
      "z.png",
      "z.rds",
      "z.xlsx", # empty as one-row data is uninformative
      "z.yaml" # has one-row data and no layers
    )
  )
  expect_equal(
    readxl::excel_sheets(file.path(sbf_get_main(), "plots", "p_layers.xlsx")),
    c("1_1_point", "1_2_line", "1_3_line", "1_4_smooth")
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_layers.xlsx"),
      "1_1_point"
    ),
    tidyplus::drop_uninformative_columns(ggplot2::ggplot_build(p_layers)@data[[
      1
    ]]) |>
      dplyr::tibble() |>
      dplyr::mutate(PANEL = as.character(PANEL))
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_layers.xlsx"),
      "1_2_line"
    ),
    tidyplus::drop_uninformative_columns(ggplot2::ggplot_build(p_layers)@data[[
      2
    ]]) |>
      dplyr::tibble() |>
      dplyr::mutate(PANEL = as.character(PANEL))
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_layers.xlsx"),
      "1_3_line"
    ),
    tidyplus::drop_uninformative_columns(ggplot2::ggplot_build(p_layers)@data[[
      3
    ]]) |>
      dplyr::tibble() |>
      dplyr::mutate(PANEL = as.character(PANEL))
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_layers.xlsx"),
      "1_4_smooth"
    ),
    tidyplus::drop_uninformative_columns(ggplot2::ggplot_build(p_layers)@data[[
      4
    ]]) |>
      dplyr::tibble() |>
      dplyr::mutate(PANEL = as.character(PANEL))
  )

  expect_error(
    # datasets are redundant but different because of row order
    expect_equal(
      readxl::read_xlsx(
        file.path(sbf_get_main(), "plots", "p_layers.xlsx"),
        "1_1_point"
      ),
      readxl::read_xlsx(
        file.path(sbf_get_main(), "plots", "p_layers.xlsx"),
        "1_2_line"
      )
    ),
    "Expected `readxl::read_xlsx\\(...\\)` to equal `readxl::read_xlsx\\(...\\)`."
  )

  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_layers.xlsx"),
      "1_1_point"
    ) |>
      dplyr::select(x, y, PANEL) |>
      dplyr::arrange(x, y),
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_layers.xlsx"),
      "1_2_line"
    ) |>
      dplyr::select(x, y, PANEL) |>
      dplyr::arrange(x, y)
  )

  # tests for checking that data for different patchwork patches save
  # individually and redundantly
  skip_if_not_installed("patchwork")
  p_patch1 <- ggplot2::ggplot(datasets::mtcars) +
    ggplot2::geom_line(ggplot2::aes(mpg, cyl, color = cyl))
  p_patch2 <- ggplot2::ggplot() +
    ggplot2::geom_line(
      ggplot2::aes(Sepal.Length, Petal.Length),
      datasets::iris
    )
  p_patch3 <- ggplot2::ggplot() +
    ggplot2::geom_point(
      ggplot2::aes(mpg, cyl, color = cyl),
      datasets::mtcars
    )
  p_patch4 <- ggplot2::ggplot(datasets::iris) +
    ggplot2::geom_point(ggplot2::aes(Sepal.Length, Petal.Length))
  p_patch5 <- ggplot2::ggplot() +
    ggplot2::geom_point(
      ggplot2::aes(Sepal.Length, Petal.Length, color = Species),
      datasets::iris
    )
  p_patches <- (p_patch1 + p_patch2) / (p_patch3 + (p_patch4 + p_patch5))

  expect_identical(
    sbf_save_plot(p_patches),
    file.path(sbf_get_main(), "plots", "p_patches.rds")
  )
  expect_identical(
    list.files(file.path(sbf_get_main(), "plots")),
    c(
      "p_layers.png",
      "p_layers.rds",
      "p_layers.xlsx",
      "p_layers.yaml", # has data & layers
      "p_patches.csv",
      "p_patches.md",
      "p_patches.png",
      "p_patches.rds",
      "p_patches.xlsx",
      "p_patches.yaml",
      "plot.csv", # empty as data exceeds csv row limit
      "plot.md",
      "plot.png",
      "plot.rds",
      "plot.xlsx",
      "plot.yaml", # has data but no layers
      "x.png",
      "x.rds",
      "x.yaml", # no data or layers
      "y.csv",
      "y.md",
      "y.png",
      "y.rds",
      "y.xlsx",
      "y.yaml", # has data but no layers
      "z.csv", # empty as one-row data is uninformative
      "z.md",
      "z.png",
      "z.rds",
      "z.xlsx", # empty as one-row data is uninformative
      "z.yaml" # has one-row data and no layers
    )
  )
  expect_equal(
    readxl::excel_sheets(file.path(sbf_get_main(), "plots", "p_patches.xlsx")),
    c(
      "1_0_data",
      "1_1_line",
      "2_1_line",
      "3_1_point",
      "4_0_data",
      "4_1_point",
      "5_1_point"
    )
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_patches.xlsx"),
      "1_0_data"
    ),
    dplyr::tibble(datasets::mtcars)
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_patches.xlsx"),
      "1_1_line"
    ),
    tidyplus::drop_uninformative_columns(ggplot2::ggplot_build(p_patches[[1]][[
      1
    ]])@data[[1]]) |>
      dplyr::tibble()
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_patches.xlsx"),
      "2_1_line"
    ),
    tidyplus::drop_uninformative_columns(ggplot2::ggplot_build(p_patches[[1]][[
      2
    ]])@data[[1]]) |>
      dplyr::tibble()
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_patches.xlsx"),
      "3_1_point"
    ),
    tidyplus::drop_uninformative_columns(ggplot2::ggplot_build(p_patches[[2]][[
      1
    ]])@data[[1]]) |>
      dplyr::tibble()
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_patches.xlsx"),
      "4_0_data"
    ),
    dplyr::tibble(datasets::iris) |>
      dplyr::mutate(Species = as.character(Species))
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_patches.xlsx"),
      "4_1_point"
    ),
    tidyplus::drop_uninformative_columns(ggplot2::ggplot_build(p_patches[[2]][[
      2
    ]][[1]])@data[[1]]) |>
      dplyr::tibble()
  )
  expect_equal(
    readxl::read_xlsx(
      file.path(sbf_get_main(), "plots", "p_patches.xlsx"),
      "5_1_point"
    ),
    tidyplus::drop_uninformative_columns(ggplot2::ggplot_build(p_patches[[2]][[
      2
    ]][[2]])@data[[1]]) |>
      dplyr::tibble() |>
      dplyr::mutate(group = `attr<-`(group, "n", NULL))
  )

  # saves boxplots correctly (outlier column is a list of vectors)
  d <- data.frame(x = 1:10, y = 1:100)
  ggplot2::ggplot(d, ggplot2::aes(x, y, group = x)) + ggplot2::geom_boxplot()
  expect_no_error(withr::with_tempdir(sbf_save_plot(x_name = "test")))

  d$y[1] <- -100 # only one outlier across groups
  ggplot2::ggplot(d, ggplot2::aes(x, y, group = x)) + ggplot2::geom_boxplot()
  expect_no_error(withr::with_tempdir(sbf_save_plot(x_name = "test")))

  d$y[1:9] <- -100 # several outliers but not all layers
  ggplot2::ggplot(d, ggplot2::aes(x, y, group = x)) + ggplot2::geom_boxplot()
  expect_no_error(withr::with_tempdir(sbf_save_plot(x_name = "test")))

  d$y[1:10] <- -100 # all the same outlier: dropped uninformative col
  ggplot2::ggplot(d, ggplot2::aes(x, y, group = x)) + ggplot2::geom_boxplot()
  expect_no_error(withr::with_tempdir(sbf_save_plot(x_name = "test")))

  d$y[1:10] <- -101:-110 # all different outliers
  ggplot2::ggplot(d, ggplot2::aes(x, y, group = x)) + ggplot2::geom_boxplot()
  expect_no_error(withr::with_tempdir(sbf_save_plot(x_name = "test")))

  sbf_reset()
  sbf_close_windows()
})

test_that("clean after up previous test block in case errored, cant use defer with ggplot", {
  expect_identical(1, 1)
  sbf_reset()
  sbf_close_windows()
})

test_that("sbf_save_plot does not save sheets for blank layers", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  sbf_close_windows()

  p_blank <- ggplot2::ggplot(
    data.frame(x = 1:3, y = 1:3),
    ggplot2::aes(x = x, y = y)
  ) +
    ggplot2::geom_point() +
    ggplot2::expand_limits(y = 0) +
    ggplot2::expand_limits(x = c(0, 10), y = c(0, 10))

  sbf_save_plot(p_blank)

  expect_identical(
    readxl::excel_sheets(file.path(sbf_get_main(), "plots", "p_blank.xlsx")),
    c("1_0_data", "1_1_point")
  )

  sbf_reset()
  sbf_close_windows()
})

test_that("sbf_save_plot keeps single-row layer sheets", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  sbf_close_windows()

  p_hline <- ggplot2::ggplot(
    data.frame(x = 1:3, y = 1:3),
    ggplot2::aes(x = x, y = y)
  ) +
    ggplot2::geom_point() +
    ggplot2::geom_hline(
      data = data.frame(yintercept = 2.5),
      ggplot2::aes(yintercept = yintercept)
    )

  sbf_save_plot(p_hline)

  file <- file.path(sbf_get_main(), "plots", "p_hline.xlsx")
  expect_identical(
    readxl::excel_sheets(file),
    c("1_0_data", "1_1_point", "1_2_hline")
  )
  expect_identical(readxl::read_xlsx(file, "1_2_hline")$yintercept, 2.5)

  sbf_reset()
  sbf_close_windows()
})

test_that("sbf_save_plot saves layer data on the untransformed scale", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  sbf_close_windows()

  p_log <- ggplot2::ggplot(
    data.frame(x = c(1, 10, 100), y = c(10, 100, 1000)),
    ggplot2::aes(x = x, y = y)
  ) +
    ggplot2::geom_pointrange(ggplot2::aes(ymin = y / 2, ymax = y * 2)) +
    ggplot2::geom_hline(yintercept = 50) +
    ggplot2::scale_x_sqrt() +
    ggplot2::scale_y_log10()

  sbf_save_plot(p_log)

  file <- file.path(sbf_get_main(), "plots", "p_log.xlsx")
  pointrange <- readxl::read_xlsx(file, "1_1_pointrange")
  expect_equal(pointrange$x, c(1, 10, 100))
  expect_equal(pointrange$y, c(10, 100, 1000))
  expect_equal(pointrange$ymin, c(5, 50, 500))
  expect_equal(pointrange$ymax, c(20, 200, 2000))
  expect_equal(readxl::read_xlsx(file, "1_2_hline")$yintercept, 50)

  sbf_reset()
  sbf_close_windows()
})

test_that("`sbf_load_plots_recursive()` loads all possible plots when `drop = NULL` (default), `drop = \"\"`, or `drop = character(0)`.", {
  p1 <- ggplot2::ggplot() +
    ggplot2::geom_point(ggplot2::aes(1, 1)) +
    ggplot2::ggtitle("Plot 1")
  p2 <- ggplot2::ggplot() +
    ggplot2::geom_point(ggplot2::aes(2, 2)) +
    ggplot2::ggtitle("Plot 2")
  p3 <- ggplot2::ggplot() +
    ggplot2::geom_point(ggplot2::aes(3, 3)) +
    ggplot2::ggtitle("Plot 3")

  temp_dir <- withr::local_tempdir("test-files-", tmpdir = ".")

  sbf_save_plot(x = p1, x_name = "plot-1", sub = "sub", main = temp_dir)
  sbf_save_plot(x = p2, x_name = "plot-2", sub = "sub", main = temp_dir)
  sbf_save_plot(x = p3, x_name = "plot-3", sub = "sub", main = temp_dir)

  input <- sbf_load_plots_recursive(sub = "sub", main = temp_dir)

  expect_equal(nrow(input), 3L)
  expect_s3_class(input$plots[[1]], "ggplot")
  expect_equal(input$plots[[1]]@labels$title, p1@labels$title)
  expect_equal(input$plots[[2]]@labels$title, p2@labels$title)
  expect_equal(input$plots[[3]]@labels$title, p3@labels$title)

  expect_warning(
    {
      input <- sbf_load_plots_recursive(sub = "sub", main = temp_dir, drop = "")
    },
    "No files or folders matched `drop`, so no files were dropped."
  )

  expect_equal(nrow(input), 3L)
  expect_s3_class(input$plots[[1]], "ggplot")
  expect_equal(input$plots[[1]]@labels$title, p1@labels$title)
  expect_equal(input$plots[[2]]@labels$title, p2@labels$title)
  expect_equal(input$plots[[3]]@labels$title, p3@labels$title)

  input <- sbf_load_plots_recursive(
    sub = "sub",
    main = temp_dir,
    drop = character(0)
  )

  expect_equal(nrow(input), 3L)
  expect_s3_class(input$plots[[1]], "ggplot")
  expect_equal(input$plots[[1]]@labels$title, p1@labels$title)
  expect_equal(input$plots[[2]]@labels$title, p2@labels$title)
  expect_equal(input$plots[[3]]@labels$title, p3@labels$title)
})

test_that("`sbf_load_plots_recursive()` only loads plot that do not match the patterns in `drop`.", {
  p1 <- ggplot2::ggplot() +
    ggplot2::geom_point(ggplot2::aes(1, 1)) +
    ggplot2::ggtitle("Plot 1")
  p2 <- ggplot2::ggplot() +
    ggplot2::geom_point(ggplot2::aes(2, 2)) +
    ggplot2::ggtitle("Plot 2")
  p3 <- ggplot2::ggplot() +
    ggplot2::geom_point(ggplot2::aes(3, 3)) +
    ggplot2::ggtitle("Plot 3")

  temp_dir <- withr::local_tempdir("test-files-", tmpdir = ".")

  sbf_save_plot(x = p1, x_name = "plot-1", sub = "sub", main = temp_dir)
  sbf_save_plot(x = p2, x_name = "plot-2", sub = "sub", main = temp_dir)
  sbf_save_plot(x = p3, x_name = "plot-3", sub = "sub", main = temp_dir)

  input <- sbf_load_plots_recursive(
    sub = "sub",
    main = temp_dir,
    drop = "plot-3"
  )

  expect_equal(input$plots[[1]]@labels$title, p1@labels$title)
  expect_equal(input$plots[[2]]@labels$title, p2@labels$title)
  expect_equal(nrow(input), length(c(1, 2)))
})

test_that("`sbf_load_plots_recursive()` drops relevant plots *before* loading them.", {
  p <- ggplot2::ggplot() + ggplot2::geom_point(ggplot2::aes(1, 1))

  temp_dir <- withr::local_tempdir("test-files-", tmpdir = ".")

  i <- vapply(
    1:3,
    function(i) {
      sbf_save_plot(
        x = p + ggplot2::ggtitle(paste("Plot", i)),
        x_name = paste0("plot-", i),
        sub = paste0("sub", i),
        main = temp_dir
      )
      return(i)
    },
    integer(1)
  )

  t_dropped <- suppressWarnings(microbenchmark::microbenchmark(
    {
      plot_subset <- sbf_load_plots_recursive(
        main = temp_dir,
        drop = c("sub1", "sub2")
      )
    },
    unit = "millisecond"
  ))

  t_all <- suppressWarnings(microbenchmark::microbenchmark(
    {
      plot_all <- sbf_load_plots_recursive(main = temp_dir)
    },
    unit = "millisecond"
  ))

  expect_lt(median(t_dropped$time), median(t_all$time))
  expect_lt(nrow(plot_subset), nrow(plot_all))
})

test_that("`sbf_load_plots_recursive()` returns an error if `drop` is not `NULL` or a character vector with non-empty strings.", {
  expect_error(
    sbf_load_plots_recursive(drop = 1),
    regexp = "`drop` must be character or NULL."
  )
  expect_error(
    sbf_load_plots_recursive(drop = NA),
    regexp = "`drop` must be character or NULL."
  )
  expect_error(
    sbf_load_plots_recursive(drop = data.frame()),
    regexp = "`drop` must be character or NULL."
  )
  expect_error(
    sbf_load_plots_recursive(drop = NA_character_),
    regexp = "`drop` must not have any missing values."
  )
})

test_that("`sbf_load_plots_recursive()` returns a table with no rows if no objects are in the sub.", {
  out <- sbf_load_plots_recursive(drop = NULL)
  expect_equal(nrow(out), 0L)
  expect_s3_class(out, "tbl_df")
  expect_equal(colnames(out), c("plots", "name", "sub", "file"))
})

test_that("sbf_load_plots_recursive() fails if at least one sub is populated and we drop all subs.", {
  temp_dir <- withr::local_tempdir(pattern = "test-files-", tmpdir = ".")
  temp_dir <- gsub("./", "", temp_dir, fixed = TRUE)
  sbf_set_main(temp_dir)

  p1 <- ggplot2::ggplot() +
    ggplot2::geom_point(ggplot2::aes(1, 1)) +
    ggplot2::ggtitle("Plot 1")
  p2 <- ggplot2::ggplot() +
    ggplot2::geom_point(ggplot2::aes(2, 2)) +
    ggplot2::ggtitle("Plot 2")
  p3 <- ggplot2::ggplot() +
    ggplot2::geom_point(ggplot2::aes(3, 3)) +
    ggplot2::ggtitle("Plot 3")

  expect_identical(
    sbf_load_plots_recursive(main = "nonexistent"),
    tibble(
      plots = list(),
      name = character(0),
      sub = character(0),
      file = character(0)
    )
  )

  expect_identical(
    sbf_load_plots_recursive(main = "nonexistent", sub = "nope"),
    tibble(
      plots = list(),
      name = character(0),
      sub = character(0),
      file = character(0)
    )
  )

  dir.create(paste0(sbf_get_main(), "/plots/sub"), recursive = TRUE)

  # succeeds because the "sub" sub is empty
  expect_warning(
    {
      expect_equal(
        sbf_load_plots_recursive(main = temp_dir, drop = "sub"),
        tibble(
          plots = list(),
          name = character(0),
          sub = character(0),
          file = character(0)
        )
      )
    },
    "No files found, so no files were dropped."
  )

  sbf_save_plot(x = p1, x_name = "plot-1", sub = "sub", main = temp_dir)
  expect_equal(
    sbf_load_plots_recursive(sub = "", main = temp_dir, drop = "sub"),
    tibble(
      plots = list(),
      name = character(0),
      sub = character(0),
      file = character(0)
    )
  )

  sbf_save_plot(x = p2, x_name = "plot-2", sub = "sub", main = temp_dir)
  sbf_save_plot(x = p3, x_name = "plot-3", sub = "sub", main = temp_dir)
  sbf_save_plot(x = p2, x_name = "plot-2", sub = "sub2", main = temp_dir)
  sbf_save_plot(x = p3, x_name = "plot-3", sub = "sub3", main = temp_dir)

  expect_snapshot({
    out <- sbf_load_plots_recursive(main = temp_dir)
    out$file <- NULL
    out
  })

  expect_snapshot({
    out <- sbf_load_plots_recursive(main = temp_dir, drop = "sub")
    out$file <- NULL
    out
  })
})

test_that("window", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  sbf_close_windows()
  withr::defer(sbf_close_windows())
  expect_error(sbf_save_window(), "^No such device[.]$")

  skip("run locally as uses screen devices")
  expect_identical(sbf_reset_main(rm = TRUE, ask = FALSE), "output")
  sbf_open_window()
  plot(x ~ y, data = data.frame(x = c(5, 4), y = c(6, 7)))
  expect_identical(
    sbf_save_window(height = 7L, dpi = 300L),
    file.path(sbf_get_main(), "windows/window.png")
  )
  sbf_close_window()
  expect_identical(
    list.files(file.path(sbf_get_main(), "windows")),
    sort(c("window.yaml", "window.png"))
  )

  meta <- yaml::read_yaml(file.path(sbf_get_main(), "windows", "window.yaml"))
  expect_identical(
    meta,
    list(
      caption = "",
      report = TRUE,
      tag = "",
      notes = "",
      width = 6,
      height = 7,
      dpi = 300
    )
  )

  gp <- ggplot2::ggplot(
    data = data.frame(x = c(4, 5), y = c(6, 7)),
    ggplot2::aes(x = x, y = y)
  )
  gp <- gp + ggplot2::geom_point()
  sbf_open_window(4, 3)
  print(gp)
  expect_identical(
    sbf_save_window("t2", dpi = 72, caption = "nice one", report = FALSE),
    file.path(sbf_get_main(), "windows/t2.png")
  )

  expect_identical(
    list.files(file.path(sbf_get_main(), "windows")),
    sort(c("t2.yaml", "window.yaml", "t2.png", "window.png"))
  )

  meta <- yaml::read_yaml(file.path(sbf_get_main(), "windows", "t2.yaml"))
  expect_identical(
    meta,
    list(
      caption = "nice one",
      report = FALSE,
      tag = "",
      notes = "",
      width = 4,
      height = 3,
      dpi = 72
    )
  )

  data <- sbf_load_windows_recursive(sub = character(0))
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("windows", "name", "file"))
  expect_identical(data$name, c("t2", "window"))
  expect_identical(data$windows[1], "output/windows/t2.png")
  expect_identical(data$windows, data$file)

  data2 <- sbf_load_windows_recursive(sub = character(0), meta = TRUE)

  expect_identical(
    colnames(data2),
    c(
      "windows",
      "name",
      "file",
      "caption",
      "report",
      "width",
      "height",
      "dpi"
    )
  )
  expect_identical(data2[c("windows", "name", "file")], data)
  expect_identical(data2$caption, c("nice one", ""))
  expect_identical(data2$report, c(FALSE, TRUE))
  expect_identical(data2$width, c(4, 6))
  expect_identical(data2$height, c(3, 7))
  expect_identical(data2$dpi, c(72, 300))
})

test_that("png", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- system.file(
    "extdata",
    "example.png",
    package = "subfoldr2",
    mustWork = TRUE
  )

  sbf_save_png(x, caption = "map")

  expect_identical(
    list.files(file.path(sbf_get_main(), "windows")),
    sort(c("example.yaml", "example.png"))
  )

  meta <- yaml::read_yaml(file.path(sbf_get_main(), "windows", "example.yaml"))
  expect_identical(
    meta,
    list(
      caption = "map",
      report = TRUE,
      tag = "",
      notes = "",
      width = 6,
      height = 5.992,
      dpi = 125
    )
  )

  data <- sbf_load_windows_recursive(sub = character(0))
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("windows", "name", "sub", "file"))
  expect_identical(data$name, c("example"))

  data <- sbf_load_windows_recursive(sub = character(0), meta = TRUE)
  expect_s3_class(data, "tbl_df")
  expect_identical(
    colnames(data),
    c(
      "windows",
      "name",
      "sub",
      "file",
      "caption",
      "report",
      "tag",
      "notes",
      "width",
      "height",
      "dpi"
    )
  )
  expect_identical(data$name, c("example"))
})

test_that("png2", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- system.file(
    "extdata",
    "example.png",
    package = "subfoldr2",
    mustWork = TRUE
  )

  sbf_save_png(x, caption = "map")
  sbf_save_png(x, x_name = "x2", caption = "map2")

  expect_identical(
    list.files(file.path(sbf_get_main(), "windows")),
    sort(c("example.yaml", "example.png", "x2.png", "x2.yaml"))
  )

  meta <- yaml::read_yaml(file.path(sbf_get_main(), "windows", "example.yaml"))
  expect_identical(
    meta,
    list(
      caption = "map",
      report = TRUE,
      tag = "",
      notes = "",
      width = 6,
      height = 5.992,
      dpi = 125
    )
  )

  data <- sbf_load_windows_recursive(sub = character(0))
  expect_s3_class(data, "tbl_df")
  expect_identical(colnames(data), c("windows", "name", "sub", "file"))
  expect_identical(data$name, c("example", "x2"))

  data <- sbf_load_windows_recursive(sub = character(0), meta = TRUE)
  expect_s3_class(data, "tbl_df")
  expect_identical(
    colnames(data),
    c(
      "windows",
      "name",
      "sub",
      "file",
      "caption",
      "report",
      "tag",
      "notes",
      "width",
      "height",
      "dpi"
    )
  )
  expect_identical(data$name, c("example", "x2"))
})

test_that("load_rdss_recursive() lists non-rds files without reading them", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  sbf_save_table(data.frame(z = 1L), x_name = "x", caption = "cap")
  sbf_save_table(data.frame(z = 1L), x_name = "x2", caption = "cap")

  # non-rds extensions (e.g. yaml metadata) are listed but not deserialized,
  # so this does not attempt readRDS() on a yaml file
  data <- load_rdss_recursive(class = "tables", ext = "yaml")
  expect_identical(nrow(data), 2L)
  expect_identical(data$name, c("x", "x2"))
  expect_identical(data$tables, list(NULL, NULL))
})

test_that("load_rdss_recursive() informs user on which folders were dropped.", {
  withr::local_options(sbf.quiet = FALSE)
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  expect_warning(
    sbf_load_tables_recursive(drop = "bad-dir"),
    "No files found, so no files were dropped\\."
  )

  for (i in 1:3) {
    for (j in 1:4) {
      sbf_save_table(
        data.frame(z = i),
        x_name = p0("t", j),
        sub = p0("sub", i),
        caption = "cap"
      )
    }
  }

  expect_identical(
    list.files(
      file.path(sbf_get_main(), "tables"),
      pattern = "rds",
      recursive = TRUE
    ),
    c(
      "sub1/t1.rds",
      "sub1/t2.rds",
      "sub1/t3.rds",
      "sub1/t4.rds",
      "sub2/t1.rds",
      "sub2/t2.rds",
      "sub2/t3.rds",
      "sub2/t4.rds",
      "sub3/t1.rds",
      "sub3/t2.rds",
      "sub3/t3.rds",
      "sub3/t4.rds"
    )
  )

  expect_identical(
    sbf_load_tables_recursive()$name,
    c("t1", "t2", "t3", "t4", "t1", "t2", "t3", "t4", "t1", "t2", "t3", "t4")
  )

  expect_snapshot(
    # to deal with multiline message
    expect_identical(
      sbf_load_tables_recursive(drop = "t1")$name,
      c("t2", "t3", "t4", "t2", "t3", "t4", "t2", "t3", "t4")
    )
  )

  expect_message(sbf_load_tables_recursive(drop = "t1"))
  expect_no_message(sbf_load_tables_recursive(drop = "t1", quiet = TRUE))
  expect_warning(
    sbf_load_tables_recursive(drop = "fake-dir", quiet = TRUE),
    "No files or folders matched `drop`, so no files were dropped\\."
  )

  expect_identical(
    suppressMessages(sbf_load_tables_recursive(drop = c("t1", "t2"))),
    suppressMessages(sbf_load_tables_recursive(drop = c("t2", "t1"))),
  )

  # none dropped because the files are searched for within "output/tables"
  expect_warning(
    sbf_load_tables_recursive(drop = "tables"),
    "No files or folders matched `drop`, so no files were dropped\\."
  )

  # none dropped because "sub" != "sub\d"
  expect_warning(
    sbf_load_tables_recursive(drop = "sub"),
    "No files or folders matched `drop`, so no files were dropped\\."
  )

  expect_snapshot(
    sbf_load_tables_recursive(drop = "sub1") %>%
      dplyr::mutate(file = gsub(".*tables.", "", file))
  )
  expect_message(sbf_load_tables_recursive(drop = "sub1"))
  expect_identical(
    nrow(suppressMessages(sbf_load_tables_recursive(drop = "sub1"))),
    2L * 4L
  )

  expect_snapshot(
    sbf_load_tables_recursive(drop = c("sub1", "sub2")) %>%
      dplyr::mutate(file = gsub(".*tables.", "", file))
  )
  expect_message(sbf_load_tables_recursive(drop = c("sub1", "sub2")))
  expect_identical(
    nrow(
      suppressMessages(
        sbf_load_tables_recursive(drop = c("sub1", "sub2"))
      )
    ),
    1L * 4L
  )
})

test_that("save table glue", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  data <- data.frame(x = 1)
  sbf_save_table(data, caption = "character")
  sbf_save_table(data, x_name = "data2", caption = glue::glue("glue"))

  expect_identical(
    sbf_load_tables_recursive(meta = TRUE)$caption,
    c("character", "glue")
  )
})

test_that("save df as excel no sf columns", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing")
  )
  sbf_save_excel(data)
  data_test <- readxl::read_excel(file.path(path, "excel/data.xlsx"))

  expect_identical(colnames(data_test), c("Places", "Activity"))
  expect_identical(data[["Places"]], c("Yakoun Lake", "Meyer Lake"))
  expect_identical(data[["Activity"]], c("boating", "fishing"))
})

test_that("save df as excel with sf point column", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing"),
    X = c(53.350808, 53.640981),
    Y = c(-132.280579, -132.055175)
  )

  data <- convert_coords_to_sfc(data)

  sbf_save_excel(data)
  data <- readxl::read_excel(file.path(path, "excel/data.xlsx"))

  expect_identical(
    colnames(data),
    c(
      "Places",
      "Activity",
      "geometry_X",
      "geometry_Y"
    )
  )
  expect_identical(data[["Places"]], c("Yakoun Lake", "Meyer Lake"))
  expect_identical(data[["Activity"]], c("boating", "fishing"))
  expect_equal(data[["geometry_X"]], c(53.350808, 53.640981))
  expect_equal(data[["geometry_Y"]], c(-132.280579, -132.055175))
})

test_that("save df as excel with multiple sf point columns", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing"),
    X = c(53.350808, 53.640981),
    Y = c(-132.280579, -132.055175),
    X2 = c(53.350808, 53.640981),
    Y2 = c(-132.280579, -132.055175)
  )

  data <- convert_coords_to_sfc(data)
  data <- convert_coords_to_sfc(
    data,
    coords = c("X2", "Y2"),
    sfc_name = "geometry2"
  )

  sbf_save_excel(data)
  data <- readxl::read_excel(file.path(path, "excel/data.xlsx"))

  expect_identical(
    colnames(data),
    c(
      "Places",
      "Activity",
      "geometry_X",
      "geometry_Y",
      "geometry2_X",
      "geometry2_Y"
    )
  )
  expect_identical(data[["Places"]], c("Yakoun Lake", "Meyer Lake"))
  expect_identical(data[["Activity"]], c("boating", "fishing"))
  expect_equal(data[["geometry_X"]], c(53.350808, 53.640981))
  expect_equal(data[["geometry_Y"]], c(-132.280579, -132.055175))
  expect_equal(data[["geometry2_X"]], c(53.350808, 53.640981))
  expect_equal(data[["geometry2_Y"]], c(-132.280579, -132.055175))
})

test_that("save df as excel with multiple sf linstring columns", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing"),
    X = c(53.350808, 53.640981),
    Y = c(-132.280579, -132.055175),
    X2 = c(53.350808, 53.640981),
    Y2 = c(-132.280579, -132.055175)
  )

  data <- convert_coords_to_sfc(data)
  data <- convert_coords_to_sfc(
    data,
    coords = c("X2", "Y2"),
    sfc_name = "geometry2"
  )

  data <- sf::st_cast(data, "LINESTRING")
  data <- sf::st_set_geometry(data, "geometry")
  data <- sf::st_cast(data, "LINESTRING")

  sbf_save_excel(data)
  data <- readxl::read_excel(file.path(path, "excel/data.xlsx"))

  expect_identical(colnames(data), c("Places", "Activity"))
})

test_that("save df as excel with linstring column and sf point", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing"),
    X = c(53.350808, 53.640981),
    Y = c(-132.280579, -132.055175),
    X2 = c(53.350808, 53.640981),
    Y2 = c(-132.280579, -132.055175)
  )

  data <- convert_coords_to_sfc(data)
  data <- convert_coords_to_sfc(
    data,
    coords = c("X2", "Y2"),
    sfc_name = "geometry2"
  )

  data <- sf::st_cast(data, "LINESTRING")

  sbf_save_excel(data)
  data <- readxl::read_excel(file.path(path, "excel/data.xlsx"))

  expect_identical(
    colnames(data),
    c(
      "Places",
      "Activity",
      "geometry_X",
      "geometry_Y"
    )
  )
})

test_that("save df as excel with blob column", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  expect_output(
    data <- data.frame(
      Places = c("Yakoun Lake", "Meyer Lake"),
      Activity = c("boating", "fishing"),
      Blob = c(
        create_blob_object("hidden"),
        create_blob_object("text")
      )
    )
  )

  sbf_save_excel(data)
  data <- readxl::read_excel(file.path(path, "excel/data.xlsx"))

  expect_identical(colnames(data), c("Places", "Activity"))
  expect_identical(data[["Places"]], c("Yakoun Lake", "Meyer Lake"))
  expect_identical(data[["Activity"]], c("boating", "fishing"))
})

test_that("checking return value for sbf_save_excel", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(x = seq(100))
  return_path <- sbf_save_excel(data)
  expect_match(return_path, "output/excel/data.xlsx$")
})

test_that("two spreadsheets are created due to long table with correct sheet
          pairing", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(x = seq(2097150))
  sbf_save_excel(data, max_sheets = 2L)

  data_1 <- readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = 1
  )
  data_2 <- readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = 2
  )

  expect_error(readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = 3
  ))

  expect_equal(nrow(data_1), 1048575L)
  expect_equal(nrow(data_2), 1048575L)
})

test_that("two spreadsheets are created due to long table when only 1 sheet
          requested", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(x = seq(2097150))
  sbf_save_excel(data, max_sheets = 1L)

  data_1 <- readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = 1
  )

  expect_error(readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = 2
  ))

  expect_equal(nrow(data_1), 1048575L)
})

test_that("two spreadsheets are created due to long table when extra sheets
          requested", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(x = seq(2097150))
  sbf_save_excel(data, max_sheets = 5L)

  data_1 <- readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = 1
  )

  data_2 <- readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = 2
  )

  expect_error(readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = 3
  ))

  expect_equal(nrow(data_1), 1048575L)
  expect_equal(nrow(data_2), 1048575L)
})


test_that("save two tables from the environment to separate excel files", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  sites <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing")
  )

  species <- data.frame(
    Species = c("Rainbow Trout", "Coho"),
    Code = c("RT", "CO")
  )

  sbf_save_excels(
    env = as.environment(list(
      sites = sites,
      species = species
    ))
  )

  site_data <- readxl::read_excel(file.path(path, "excel/sites.xlsx"))
  species_data <- readxl::read_excel(file.path(path, "excel/species.xlsx"))

  expect_identical(colnames(site_data), c("Places", "Activity"))
  expect_identical(colnames(species_data), c("Species", "Code"))
})

test_that("checking return value for sbf_save_excels", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(x = seq(100))
  return_path <- sbf_save_excels(env = as.environment(list(data = data)))

  expect_match(return_path, "output/excel/data.xlsx$")

  return_path <- sbf_save_excels(
    env = as.environment(list(data = data, other = data)),
    x_name = "^other$"
  )
  expect_length(return_path, 1L)
  expect_match(return_path, "output/excel/other.xlsx$")
})

test_that("save two dataframes as excel workbook", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  sites <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing")
  )

  species <- data.frame(
    Species = c("Rainbow Trout", "Coho"),
    Code = c("RT", "CO")
  )

  sbf_save_workbook("data")

  site_data <- readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = "sites"
  )
  species_data <- readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = "species"
  )

  expect_identical(colnames(site_data), c("Places", "Activity"))
  expect_identical(colnames(species_data), c("Species", "Code"))

  expect_match(
    sbf_save_workbook("sites_only", x_name = "^sites$"),
    "output/excel/sites_only.xlsx$"
  )
  expect_identical(
    readxl::excel_sheets(file.path(path, "excel/sites_only.xlsx")),
    "sites"
  )
  expect_warning(
    expect_identical(
      sbf_save_workbook("none", x_name = "^nope$"),
      character(0)
    ),
    "no datas to save"
  )
  expect_false(file.exists(file.path(path, "excel/none.xlsx")))
})

test_that("checking return value for sbf_save_workbook", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(x = seq(100))
  return_path <- sbf_save_workbook("data")

  expect_match(return_path, "output/excel/data.xlsx$")
})

test_that("database can be written to excel workbook", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  # create test data
  sites <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing")
  )

  species <- data.frame(
    Species = c("Rainbow Trout", "Coho"),
    Caught = c(5, 2)
  )

  sbf_create_db(db_name = "database")

  sbf_execute_db(
    "CREATE TABLE species (
                Species TEXT,
                Caught INTEGER)"
  )

  sbf_execute_db(
    "CREATE TABLE sites (
                Places TEXT,
                Activity TEXT)"
  )

  sbf_save_data_to_db(sites, db_name = "database")
  sbf_save_data_to_db(species, db_name = "database")

  # write db to excel tables
  sbf_save_db_to_workbook(workbook_name = "data", db_name = "database")
  # do tests
  site_data <- readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = "sites"
  )
  species_data <- readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = "species"
  )

  expect_identical(colnames(site_data), c("Places", "Activity"))
  expect_identical(colnames(species_data), c("Species", "Caught"))
})

test_that("exclude table function working for db to workbook", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  # create test data
  sites <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing")
  )

  species <- data.frame(
    Species = c("Rainbow Trout", "Coho"),
    Caught = c(5, 2)
  )

  sbf_create_db(db_name = "database")

  sbf_execute_db(
    "CREATE TABLE species (
                Species TEXT,
                Caught INTEGER)"
  )

  sbf_execute_db(
    "CREATE TABLE sites (
                Places TEXT,
                Activity TEXT)"
  )

  sbf_save_data_to_db(sites, db_name = "database")
  sbf_save_data_to_db(species, db_name = "database")

  # write db to excel tables
  sbf_save_db_to_workbook(
    workbook_name = "data",
    db_name = "database",
    x_name = "^(?!species$)"
  )
  # do tests
  site_data <- readxl::read_excel(file.path(path, "excel/data.xlsx"), sheet = 1)
  expect_identical(colnames(site_data), c("Places", "Activity"))

  expect_error(readxl::read_excel(
    file.path(path, "excel/data.xlsx"),
    sheet = 2
  ))
})

test_that("no workbook is written when all tables are excluded", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  # create test data
  sites <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing")
  )

  sbf_create_db(db_name = "database")

  sbf_execute_db(
    "CREATE TABLE sites (
                Places TEXT,
                Activity TEXT)"
  )

  sbf_save_data_to_db(sites, db_name = "database")

  # write db to excel tables
  expect_warning(
    expect_identical(
      sbf_save_db_to_workbook(
        workbook_name = "data",
        db_name = "database",
        x_name = "^(?!sites$)"
      ),
      character(0)
    ),
    "no datas to save"
  )
  expect_false(file.exists(file.path(path, "excel/data.xlsx")))
})

test_that("checking return value for sbf_save_data_to_db", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  # create test data
  sites <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing")
  )
  sbf_create_db(db_name = "database")
  sbf_execute_db(
    "CREATE TABLE sites (
                Places TEXT,
                Activity TEXT)"
  )
  sbf_save_data_to_db(sites, db_name = "database")
  # do tests
  return_path <- sbf_save_db_to_workbook(
    workbook_name = "data",
    db_name = "database"
  )

  expect_match(return_path, "output/excel/data.xlsx$")
})

test_that("save df as gpkg with sf point column", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing"),
    X = c(53.350808, 53.640981),
    Y = c(-132.280579, -132.055175)
  )

  sf <- convert_coords_to_sfc(data)

  sbf_save_gpkg(sf)
  expect_output(
    gpkg <- sf::st_read(file.path(path, "gpkg/sf.gpkg")),
    "^Reading layer `sf' from data source "
  )

  expect_s3_class(gpkg, "sf")

  expect_identical(colnames(gpkg), c("Places", "Activity", "geom"))
  sf <- convert_sfc_to_coords(gpkg, "geom")
  expect_identical(sf$Places, data$Places)
  expect_identical(sf$Activity, data$Activity)
  expect_identical(sf$X, data$X)
  expect_identical(sf$Y, data$Y)
})

test_that("save sf as gpkg errors if gpkg", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing"),
    X = c(53.350808, 53.640981),
    Y = c(-132.280579, -132.055175)
  )

  gpkg <- convert_coords_to_sfc(data)

  expect_error(sbf_save_gpkg(gpkg), "'gpkg' is a reserved geopackage prefix\\.")
})

test_that("save sf as gpkg time", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    time = hms::as_hms("12:01:03"),
    X = c(53.350808),
    Y = c(-132.280579)
  )

  sff <- convert_coords_to_sfc(data)

  sbf_save_gpkg(sff)
  expect_output(
    gpkg <- sf::st_read(file.path(path, "gpkg/sff.gpkg")),
    "^Reading layer `sff' from data source "
  )

  expect_s3_class(gpkg, "sf")

  expect_identical(colnames(gpkg), c("time", "geom"))
  sf <- convert_sfc_to_coords(gpkg, "geom")
  expect_identical(sf$time, as.character(data$time))
  expect_identical(sf$X, data$X)
  expect_identical(sf$Y, data$Y)
})

test_that("save df as gpkg with linstring column and sf point", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing"),
    X = c(53.350808, 53.640981),
    Y = c(-132.280579, -132.055175),
    X2 = c(53.350808, 53.640981),
    Y2 = c(-132.280579, -132.055175)
  )

  sf <- convert_coords_to_sfc(data)
  sf <- convert_coords_to_sfc(
    sf,
    coords = c("X2", "Y2"),
    sfc_name = "geometry2"
  )

  sf <- sf::st_cast(sf, "LINESTRING")

  expect_warning(
    sbf_save_gpkg(sf),
    "Dropping column\\(s\\) geometry of class\\(es\\) sfc_POINT"
  )
  expect_output(
    gpkg <- sf::st_read(file.path(path, "gpkg/sf.gpkg")),
    "^Reading layer `sf' from data source "
  )

  expect_s3_class(gpkg, "sf")

  expect_identical(
    colnames(gpkg),
    c(
      "Places",
      "Activity",
      "geom"
    )
  )
  expect_s3_class(gpkg$geom, "sfc_LINESTRING")
  expect_identical(gpkg$Places, data$Places)
  expect_identical(gpkg$Activity, data$Activity)
})

test_that("save sfs as gpkg and ignores data frame", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing"),
    X = c(53.350808, 53.640981),
    Y = c(-132.280579, -132.055175)
  )
  sf <- convert_coords_to_sfc(data)
  sf2 <- sf[1, "Activity"]
  files <- sbf_save_gpkgs()
  expect_identical(length(files), 2L)
  expect_match(files[1], "output/gpkg/sf\\.gpkg")
  expect_match(files[2], "output/gpkg/sf2\\.gpkg")

  expect_output(
    gpkg <- sf::st_read(file.path(path, "gpkg/sf2.gpkg")),
    "^Reading layer `sf2' from data source "
  )

  expect_s3_class(gpkg, "sf")

  expect_identical(colnames(gpkg), c("Activity", "geom"))
  sf <- convert_sfc_to_coords(gpkg, "geom")
  expect_identical(sf$Activity, "boating")
  expect_identical(sf$X, data$X[1])
  expect_identical(sf$Y, data$Y[1])

  files <- sbf_save_gpkgs(x_name = "^sf2$")
  expect_length(files, 1L)
  expect_match(files, "output/gpkg/sf2\\.gpkg")
})

test_that("save sf as gpkgs with linstring column and sf point and all_sfc = FALSE", {
  sbf_reset()
  path <- file.path(withr::local_tempdir(), "output")
  sbf_set_main(path)
  withr::defer(sbf_reset())

  data <- data.frame(
    Places = c("Yakoun Lake", "Meyer Lake"),
    Activity = c("boating", "fishing"),
    Y = c(53.350808, 53.640981),
    X = c(-132.280579, -132.055175),
    Y2 = c(53.350808, 53.640981),
    X2 = c(-132.280579, -132.055175)
  )

  sf <- convert_coords_to_sfc(data)
  sf <- convert_coords_to_sfc(
    sf,
    coords = c("X2", "Y2"),
    sfc_name = "geometry2"
  )

  sf$geometry <- sf::st_cast(sf$geometry, "LINESTRING")

  expect_warning(
    expect_warning(
      files <- sbf_save_gpkgs(),
      "Dropping column\\(s\\) geometry of class\\(es\\) sfc_LINESTRING"
    ),
    "Dropping column\\(s\\) geometry2 of class\\(es\\) sfc_POINT"
  )
  expect_length(files, 2L)
  expect_match(files[1], "output/gpkg/sf_geometry.gpkg")
  expect_match(files[2], "output/gpkg/sf.gpkg")
  expect_output(
    gpkg <- sf::st_read(file.path(path, "gpkg/sf.gpkg")),
    "^Reading layer `sf' from data source "
  )

  expect_s3_class(gpkg, "sf")

  expect_identical(
    colnames(gpkg),
    c(
      "Places",
      "Activity",
      "geom"
    )
  )
  expect_s3_class(gpkg$geom, "sfc_POINT")
  expect_identical(gpkg$Places, data$Places)
  expect_identical(gpkg$Activity, data$Activity)
  gpkg <- convert_sfc_to_coords(gpkg, "geom")
  expect_identical(gpkg$X, gpkg$X)
  expect_identical(gpkg$Y, gpkg$Y)

  # sbf_set_sub(rm = TRUE) should also remove the gpkg subfolder
  rm_pt <- sf::st_as_sf(
    data.frame(x = 1, y = 1),
    coords = c("x", "y"),
    crs = 4326
  )
  sbf_set_sub("sub")
  sbf_save_gpkg(rm_pt)
  gpkg_sub_file <- file.path(path, "gpkg/sub/rm_pt.gpkg")
  expect_true(file.exists(gpkg_sub_file))

  sbf_set_sub("sub", rm = TRUE, ask = FALSE)
  expect_error(sf::st_read(gpkg_sub_file))
})

test_that("sbf_set_sub(rm = TRUE) removes excel and spatial sub folders", {
  sbf_reset()
  path <- withr::local_tempdir()
  sbf_set_main(path)
  withr::defer(sbf_reset())

  pt <- sf::st_as_sf(
    data.frame(id = 1L, x = 1, y = 1),
    coords = c("x", "y"),
    crs = 4326
  )
  sbf_set_sub("sub")
  sbf_save_excel(data.frame(x = 1), "df")
  sbf_save_spatial(pt)
  expect_true(dir.exists(file.path(path, "excel/sub")))
  expect_true(dir.exists(file.path(path, "spatial/sub")))

  sbf_set_sub("sub", rm = TRUE, ask = FALSE)
  expect_false(dir.exists(file.path(path, "excel/sub")))
  expect_false(dir.exists(file.path(path, "spatial/sub")))
})

test_that("`sbf_load_numbers_recursive()` drops based on file name.", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  sbf_save_number(1, "one")
  sbf_save_number(1, "two")

  numbers <- sbf_load_numbers_recursive(drop = "two")
  numbers$file <- NULL

  expect_snapshot(numbers)
})

test_that("`sbf_load_numbers_recursive()` drops based on nested file name.", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  sbf_save_number(1, "one")
  sbf_save_number(1, "two")
  sbf_set_sub("three")
  sbf_save_number(1, "one")
  sbf_save_number(1, "two")

  numbers <- sbf_load_numbers_recursive()
  numbers$file <- NULL

  expect_snapshot(numbers)
})


test_that("`sbf_load_numbers_recursive()` drops only exact matches.", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  sbf_save_number(1, "one")
  sbf_save_number(2, "ones")
  sbf_set_sub("one")
  sbf_save_number(3, "one")
  sbf_save_number(4, "tone")
  sbf_set_sub("bone")
  sbf_save_number(5, "one")
  sbf_save_number(6, "hone")
  sbf_set_sub("bone", "zone")
  sbf_save_number(7, "one")
  sbf_save_number(8, "cone")
  sbf_reset_sub()

  numbers <- sbf_load_numbers_recursive()
  numbers$file <- NULL

  expect_snapshot(numbers)

  numbers_one <- sbf_load_numbers_recursive(drop = "one")
  numbers_one$file <- NULL

  expect_snapshot(numbers_one)

  ## doesn't recognize regular expressions so keeps all
  expect_warning(
    {
      numbers_dotone <- sbf_load_numbers_recursive(drop = ".*one")
    },
    "No files or folders matched `drop`, so no files were dropped."
  )
  numbers_dotone$file <- NULL

  expect_snapshot(numbers_dotone)

  numbers_bone <- sbf_load_numbers_recursive(drop = "bone")
  numbers_bone$file <- NULL

  expect_snapshot(numbers_bone)

  numbers_onebone <- sbf_load_numbers_recursive(drop = c("one", "bone"))
  numbers_onebone$file <- NULL

  expect_snapshot(numbers_onebone)
})

test_that("metadata is saved as readable yaml", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- data.frame(z = 1L)
  sbf_save_table(x, x_name = "x", caption = "a caption", tag = "tag-1")

  yaml_file <- file.path(sbf_get_main(), "tables", "x.yaml")
  expect_true(file.exists(yaml_file))
  expect_false(file.exists(file.path(sbf_get_main(), "tables", "x.rda")))

  meta <- yaml::read_yaml(yaml_file)
  expect_identical(
    meta,
    list(caption = "a caption", report = TRUE, tag = "tag-1", notes = "")
  )
  # human readable
  expect_true(any(grepl("caption: a caption", readLines(yaml_file))))
})

test_that("multiline captions are handled correctly", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- data.frame(z = 1L)
  sbf_save_table(
    x,
    x_name = "x",
    caption = "a\nmultiline
  caption",
    tag = "tag-1"
  )

  yaml_file <- file.path(sbf_get_main(), "tables", "x.yaml")
  expect_true(file.exists(yaml_file))
  expect_false(file.exists(file.path(sbf_get_main(), "tables", "x.rda")))

  meta <- yaml::read_yaml(yaml_file)
  expect_identical(
    # with visible new line
    meta,
    list(
      caption = "a\nmultiline
  caption",
      report = TRUE,
      tag = "tag-1",
      notes = ""
    )
  )
  expect_identical(
    # with a newline character \n
    meta,
    list(
      caption = "a\nmultiline\n  caption",
      report = TRUE,
      tag = "tag-1",
      notes = ""
    )
  )

  expect_true(all(
    c("caption: |-", paste0("  ", c("a", "multiline", "  caption"))) %in%
      readLines(yaml_file)
  ))
})

test_that("legacy .rda metadata is still readable", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- data.frame(z = 1L)
  sbf_save_table(x, x_name = "x", caption = "legacy caption", tag = "old")

  # emulate a folder created before the switch to yaml
  yaml_file <- file.path(sbf_get_main(), "tables", "x.yaml")
  meta <- yaml::read_yaml(yaml_file)
  file.remove(yaml_file)
  saveRDS(meta, file.path(sbf_get_main(), "tables", "x.rda"))

  data <- sbf_load_tables_recursive(meta = TRUE)
  expect_identical(data$caption, "legacy caption")
  expect_identical(data$tag, "old")
})

test_that("sbf_convert_meta converts legacy .rda to .yaml and deletes .rda", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- data.frame(z = 1L)
  sbf_save_table(x, x_name = "x", caption = "cap", tag = "t")

  # emulate legacy .rda metadata
  yaml_file <- file.path(sbf_get_main(), "tables", "x.yaml")
  meta <- yaml::read_yaml(yaml_file)
  file.remove(yaml_file)
  saveRDS(meta, file.path(sbf_get_main(), "tables", "x.rda"))

  suppressMessages(converted <- sbf_convert_meta(ask = FALSE))
  expect_identical(converted, yaml_file)
  expect_true(file.exists(yaml_file))
  expect_false(file.exists(file.path(sbf_get_main(), "tables", "x.rda")))
  expect_identical(yaml::read_yaml(yaml_file), meta)

  # nothing left to convert
  suppressMessages(expect_identical(
    sbf_convert_meta(ask = FALSE),
    character(0)
  ))
})

test_that("notes argument is saved to metadata", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- data.frame(z = 1L)
  sbf_save_table(x, x_name = "x", caption = "cap", notes = "a note")

  meta <- yaml::read_yaml(file.path(sbf_get_main(), "tables", "x.yaml"))
  expect_identical(
    meta,
    list(caption = "cap", report = TRUE, tag = "", notes = "a note")
  )

  data <- sbf_load_tables_recursive(meta = TRUE)
  expect_identical(data$notes, "a note")

  expect_error(
    sbf_save_table(x, x_name = "y", notes = 1),
    "`notes` must be a string \\(non-missing character scalar\\)."
  )
})

test_that("notes column tolerates legacy metadata without notes", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  x <- data.frame(z = 1L)
  # new-style save with notes
  sbf_save_table(x, x_name = "new", caption = "c1", notes = "n1")
  # legacy-style save without notes (emulate pre-notes metadata)
  sbf_save_table(x, x_name = "old", caption = "c2")
  old_yaml_filename <- file.path(sbf_get_main(), "tables", "old.yaml")
  meta <- yaml::read_yaml(old_yaml_filename)
  meta$notes <- NULL
  yaml::write_yaml(meta, old_yaml_filename)
  expect_identical(yaml::read_yaml(old_yaml_filename), meta)

  data <- sbf_load_tables_recursive(meta = TRUE)
  expect_identical(data$notes, c("n1", NA_character_))
})

test_that("notes argument is saved for numbers and strings", {
  withr::with_tempdir({
    sbf_save_number(1, x_name = "n", notes = "num note")
    sbf_save_string("s", x_name = "s", notes = "str note")

    num_meta <- yaml::read_yaml(file.path(sbf_get_main(), "numbers", "n.yaml"))
    expect_identical(
      num_meta,
      list(report = TRUE, tag = "", notes = "num note")
    )

    str_meta <- yaml::read_yaml(file.path(sbf_get_main(), "strings", "s.yaml"))
    expect_identical(
      str_meta,
      list(report = TRUE, tag = "", notes = "str note")
    )

    expect_identical(sbf_load_numbers_recursive(meta = TRUE)$notes, "num note")
    expect_identical(sbf_load_strings_recursive(meta = TRUE)$notes, "str note")

    expect_error(
      sbf_save_number(1, x_name = "n2", notes = 1),
      "`notes` must be a string \\(non-missing character scalar\\)"
    )
    expect_error(
      sbf_save_string("s", x_name = "s2", notes = 1),
      "`notes` must be a string \\(non-missing character scalar\\)"
    )
  })
})

test_that("drop_uninformative_cols is being soft-deprecated with a warning.", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  withr::defer(sbf_reset())

  gp <- ggplot2::ggplot() +
    ggplot2::geom_point(ggplot2::aes(3, 3))

  lifecycle::expect_deprecated(
    sbf_save_plot(x = gp, x_name = "plot-1", drop_uninformative_cols = TRUE),
    p0(
      "The `drop_uninformative_cols` argument of `sbf_save_plot",
      "\\(\\)` is deprecated as of subfoldr2"
    )
  )
})

test_that("plot with uninformative data saves empty csv and xlsx over stale files", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  sbf_close_windows()

  y <- ggplot2::ggplot(
    data = data.frame(x = 1:3, y = 2:4),
    ggplot2::aes(x = x, y = y)
  ) +
    ggplot2::geom_point()
  sbf_save_plot(y)

  csv_file <- file.path(sbf_get_main(), "plots/y.csv")
  xlsx_file <- file.path(sbf_get_main(), "plots/y.xlsx")
  expect_gt(length(readLines(csv_file)), 1L)
  expect_true(file.exists(xlsx_file))
  xlsx_size <- file.size(xlsx_file)

  y <- ggplot2::ggplot(
    data = data.frame(x = 1, y = 2),
    ggplot2::aes(x = x, y = y)
  )
  sbf_save_plot(y)

  expect_true(file.exists(csv_file))
  expect_identical(readLines(csv_file), character(0)) # all columns were uninformative
  expect_true(file.exists(xlsx_file))
  expect_lt(file.size(xlsx_file), xlsx_size)
})

test_that("plot data exceeding csv limit saves empty csv over stale file", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  sbf_close_windows()

  data <- data.frame(x = 1:3, y = 2:4)
  y <- ggplot2::ggplot(data = data, ggplot2::aes(x = x, y = y))
  sbf_save_plot(y)

  csv_file <- file.path(sbf_get_main(), "plots/y.csv")
  expect_identical(nrow(read.csv(csv_file)), 3L)

  sbf_save_plot(y, csv = 2L)
  expect_true(file.exists(csv_file))
  expect_identical(nrow(read.csv(csv_file)), 0L)
})

test_that("plot with no data and no layers saves no csv or xlsx", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  sbf_close_windows()

  x <- ggplot2::ggplot()
  sbf_save_plot(x)
  expect_identical(
    list.files(file.path(sbf_get_main(), "plots")),
    c("x.png", "x.rds", "x.yaml")
  )
})

test_that("plot with geometry layers is saved properly.", {
  sbf_reset()
  sbf_set_main(file.path(withr::local_tempdir(), "output"))
  sbf_close_windows()

  csv_file <- file.path(sbf_get_main(), "plots/plot.csv")
  xlsx_file <- file.path(sbf_get_main(), "plots/plot.xlsx")

  # no data worth keeping
  shp <- sf::st_as_sf(
    data.frame(x = c(1, 2), y = c(10, 15)),
    coords = c("x", "y")
  )

  p <- ggplot2::ggplot(shp) + ggplot2::geom_sf()

  expect_no_error(sbf_save_plot(x_name = "plot", caption = "Caption."))
  expect_true(file.exists(csv_file))
  expect_equal(ncol(readr::read_csv(csv_file, show_col_types = FALSE)), 0)

  expect_equal(readxl::excel_sheets(xlsx_file), c("1_0_data", "1_1_sf"))
  expect_equal(ncol(readxl::read_xlsx(xlsx_file, sheet = "1_0_data")), 0)
  expect_equal(nrow(readxl::read_xlsx(xlsx_file, sheet = "1_0_data")), 0)
  expect_equal(readxl::read_xlsx(xlsx_file, sheet = "1_1_sf"), tibble())

  # one informative column in the data but not the layers
  shp <- sf::st_as_sf(
    data.frame(x = c(1, 2), y = c(10, 15), let = c("a", "b")),
    coords = c("x", "y")
  )

  p <- ggplot2::ggplot(shp) + ggplot2::geom_sf()

  expect_no_error(sbf_save_plot(x_name = "plot", caption = "Caption."))
  expect_equal(
    readr::read_csv(csv_file, show_col_types = FALSE),
    tibble(let = c("a", "b"))
  )

  expect_equal(readxl::excel_sheets(xlsx_file), c("1_0_data", "1_1_sf"))
  expect_equal(
    readxl::read_xlsx(xlsx_file, sheet = "1_0_data"),
    tibble::tibble(let = c("a", "b"))
  )
  expect_equal(readxl::read_xlsx(xlsx_file, sheet = "1_1_sf"), tibble())

  # one informative column in the data and the layers
  p <- ggplot2::ggplot(shp) + ggplot2::geom_sf(ggplot2::aes(color = let))

  expect_no_error(sbf_save_plot(x_name = "plot", caption = "Caption."))
  expect_equal(
    readr::read_csv(csv_file, show_col_types = FALSE),
    tibble(let = c("a", "b"))
  )

  expect_equal(readxl::excel_sheets(xlsx_file), c("1_0_data", "1_1_sf"))
  expect_equal(
    readxl::read_xlsx(xlsx_file, sheet = "1_0_data"),
    tibble::tibble(let = c("a", "b"))
  )
  expect_equal(
    readxl::read_xlsx(xlsx_file, sheet = "1_1_sf"),
    tibble(colour = c("#F8766D", "#00BFC4"), group = 1:2)
  )
})
