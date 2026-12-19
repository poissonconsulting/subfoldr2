# Changelog

## subfoldr2 1.0.1.9034

### Bug fixes

- Rm = TRUE also removes excel and spatial output (#241, \#242).

### Features

- Add protect argument and sbf.protect option to error instead of
  replacing or removing existing output (#235).

## subfoldr2 1.0.1.9033

### Features

- Leave thousands separators out of year columns by default (#239,
  \#240).

## subfoldr2 1.0.1.9032

- Same as previous version.

## subfoldr2 1.0.1.9031

### Bug fixes

- Return empty comparison when there are no archived folders (#233,
  \#234).

## subfoldr2 1.0.1.9030

- Same as previous version.

## subfoldr2 1.0.1.9029

### Bug fixes

- Limit sd to sd(c(0, 1)) when proportion = TRUE (#222).

## subfoldr2 1.0.1.9028

### Bug fixes

- Delete existing `.md` file when
  [`sbf_save_table()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_table.md)
  or
  [`sbf_save_plot()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_plot.md)
  does not write one (#225, \#226).

### Features

- Add `drop_sd` argument to
  [`sbf_save_table()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_table.md)
  and
  [`sbf_save_plot()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_plot.md)
  (#224, \#227).

- Breaking change: Use thousands separators for numbers of 1000 or more
  except in `no_big_mark` columns (#228, \#229).

### Breaking changes

- Breaking change: Use thousands separators for numbers of 1000 or more
  except in `no_big_mark` columns (#228, \#229).

## subfoldr2 1.0.1.9027

- Same as previous version.

## subfoldr2 1.0.1.9026

### Features

- Add
  [`sbf_round_data()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_round_data.md)
  and
  [`sbf_as_md()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_as_md.md)
  to round a data frame and convert it to an aligned markdown table
  (#220, \#221).

- Save rounded `.md` file of the ggplot data in
  [`sbf_save_plot()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_plot.md)
  (#217, \#218).

## subfoldr2 1.0.1.9025

### Features

- Rename estimate_column to round_as_estimate in sbf_save_table()
  (#216).

## subfoldr2 1.0.1.9024

- Feat: Add estimate_column to sbf_save_table() to round columns like
  the estimate (#214) (#215).

## subfoldr2 1.0.1.9023

- Fix: Drop the extra decimal place when rounding up to a power of ten
  in .md tables (#211) (#213).

## subfoldr2 1.0.1.9022

- Use thousands separators consistently within a column in .md tables
  (#210) (#212).

## subfoldr2 1.0.1.9021

- Save plot layer data on the untransformed scale (#204) (#205).

- Keep single-row layer sheets in sbf_save_plot() xlsx (#202) (#203).

## subfoldr2 1.0.1.9020

- Save/load multiple objects with regular expression (#197).

## subfoldr2 1.0.1.9019

- Same as previous version.

## subfoldr2 1.0.1.9018

- Allow `sub` argument to accept a character vector fixes \#60 (#195).

- `sub` arguments now accept a character vector ,
  e.g. `c("clean", "fwa")` is combined into `"clean/fwa"` (#60).

## subfoldr2 1.0.1.9017

- Fix `sbf_save_datas_to_xlsx` so `exists = TRUE/FALSE` no longer errors
  (#194).

## subfoldr2 1.0.1.9016

- Allow
  [`sbf_save_plot()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_plot.md)
  to save boxplots w outliers \#187 (#188) (#187).

## subfoldr2 1.0.1.9015

- Sbf_set_sub(rm = TRUE) to remove gpkgs fixes \#81 (#192) (#81).

- Replacing `build.R` script with newer usepois version and rerun build
  (#190).

- Add URL to description to remove warning (#191).

## subfoldr2 1.0.1.9014

- Save spatial plots after dropping spatial cols and attributes (#186).

- List dropped folders (#143, \#174).

## subfoldr2 1.0.1.9013

- Same as previous version.

## subfoldr2 1.0.1.9012

- Same as previous version.

## subfoldr2 1.0.1.9011

- Same as previous version.

## subfoldr2 1.0.1.9010

- removed `drop-uninformative-cols` argument (#169)

## subfoldr2 1.0.1.9009

- Add fledge-bump workflow
- Add fledge-tag-on-merge workflow
- Save datasets for all layers of a
  [ggplot2](https://ggplot2.tidyverse.org) plot and
  [patchwork](https://patchwork.data-imaginist.com) multi-panel plots
  (#157)

## subfoldr2 1.0.1.9008

- Add `drop_uninformative_cols` argument to control whether columns are
  dropped in the saved csv (#156).

- Update to `{roxygen}` v. 8.0.0.9000 (#155).

- Update Evan Amies-Galonski email and remove Duncan Kennedy email
  (#154).

- Add/correct author ORCID(s) in DESCRIPTION (#153).

## subfoldr2 1.0.1.9007

- Add CODEOWNERS assigning @joethorley (#152).

## subfoldr2 1.0.1.9006

- Create an empty tibble without `subfolder_columns()` (#144).

## subfoldr2 1.0.1.9005

- Drop should list exact matches of subfolders or files to drop (#147).

## subfoldr2 1.0.1.9004

- Allow
  [`load_rdss_recursive()`](https://poissonconsulting.github.io/subfoldr2/reference/load_rdss_recursive.md)
  to exclude files (#136).

## subfoldr2 1.0.1.9003

- Adding fledge action (#142).

- [`sbf_archive_main()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_archive_main.md)
  now executes without an error if main doesn’t exist (#139, \#140).

## subfoldr2 1.0.1.9002

- Add `signif = getOption("sbf.signif", 22L)` argument to
  `sbr_save_numbers()` (#134, \#135).

## subfoldr2 1.0.1.9001

- Add signif = options(sbr.signif, 3L) argument to sbf_save_number()
  (#132, \#133).

## subfoldr2 1.0.1.9000

- Added report and tag to number (#130, \#131).
- Dropped requirement that rename has only 1 formal argument.
- Added abiliy to set number of attempts for plot as option.

## subfoldr2 1.0.1

- Changing
  [`sbf_compare_data()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_compare_data.md)
  default argument `ignore_attr` from `FALSE` to `TRUE` (#114).
- Added
  [`sbf_save_spatial()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_spatial.md)
  (#111).

## subfoldr2 1.0.0

- Moved functions requiring `psql` and `readwriteaws` (and associated
  tests) to `subfoldr2ext` and removed these dependencies.
- General package upkeep.

## subfoldr2 0.2.0

- Add plot argument to
  [`sbf_print()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_print.md)
  to skip the printing of plots.

## subfoldr2 0.1.0

- Added echo response messages for both
  [`sbf_archive_main()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_archive_main.md)
  and
  [`sbf_rm_main()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_rm_main.md)
  (computer tells user what option they chose).

## subfoldr2 0.0.0.9047

- Added ask argument to
  [`sbf_save_aws_files()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_aws_files.md).

## subfoldr2 0.0.0.9046

- Added
  [`sbf_save_gpkgs()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_gpkgs.md).
- Added
  [`sbf_save_gpkg()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_gpkg.md).
- Allow time in tables.
- Added `sbf_add_column_to_db()`.
- Added dbflobr_sub arguments for saving and uploading flobs.

## subfoldr2 0.0.0.9045

- Added sbf_rm_flobs() and removed rm argument from
  sbf_save_flobs_from_db().
- Added sbf_save_flobs_from_db() and sbf_upload_flobs_to_db().
- Added sbf_get_db_name() to sbf_path_db().
- Added sbf_save_db_metatable_descriptions()
- Added sbf_query_db().
- Added sbf_write_datas_to_xlsx().
- Added `sbf_diff_datas()`.

## subfoldr2 0.0.0.9044

- Added `sbf_compare_datas()`.
- Added
  [`sbf_compare_data()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_compare_data.md).
- Allow `archive = 1L` argument to take path.

## subfoldr2 0.0.0.9043

- Test and fix `sbf_all_equal_datas()`.
- Added `sbf_all_equal_datas()` but not tested!
- Added `full_path = TRUE` argument to `sbf_list_xx()` functions.
- Added
  [`sbf_is_equal_data()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_is_equal_data.md).
- Add
  [`sbf_get_archive()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_get_archive.md)
- Added
  [`sbf_unarchive_main()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_unarchive_main.md)
  and added `main` argument to
  [`sbf_rm_main()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_rm_main.md).
- Added
  [`sbf_rm_main()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_rm_main.md).

## subfoldr2 0.0.0.9042

- Added
  [`sbf_archive_main()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_archive_main.md).

## subfoldr2 0.0.0.9041

- [`sbf_print()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_print.md)
  now provides informative error messages!
- Added sbf_create_db().
- Rename sbf_db_execute() to sbf_execute_db().
- Added sbf_db_execute().

## subfoldr2 0.0.0.9040

- Hard deprecate database metadata.
- Resetting main no longer resets the sub - use
  [`sbf_reset()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_reset.md)
  instead.
- Add sbf_reset().
- Add sbf_get_db_name(), sbf_set_db_name() and sbf_reset_db_name().
- Added exists = NA to sbf_diff_xx() functions and removed
  sbf_diff_plot_data().

## subfoldr2 0.0.0.9039

- Added sbf_diff_data(), sbf_diff_table() and sbf_diff_plot_data().
- Add argument silent to sbf_print() to silence non-grid error messages.
- sbf_print only retries if grid errors
- sbf_print() no longer silent by default.
- Added sbf_print() to try printing multiple times.
- Added exists = TRUE to sbf_load_xx().

## subfoldr2 0.0.0.9038

- Added exists = TRUE to sbf_load_xx().
