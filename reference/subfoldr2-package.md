# subfoldr2: Save and Load R Objects

Facilitates saving and loading R objects, data frames, tables, plots,
text blocks and numbers to subfolders.

## Options

The following global options can be set with
[`options()`](https://rdrr.io/r/base/options.html).

- `sbf.main`: A string of the path to the main folder (by default
  `"output"`). Set with
  [`sbf_set_main()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_set_main.md).

- `sbf.sub`: A string of the path to the sub folder. Set with
  [`sbf_set_sub()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_set_sub.md).

- `sbf.db_name`: A string of the database name (by default
  `"database"`). Set with
  [`sbf_set_db_name()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_set_db_name.md).

- `sbf.ask`: A flag (by default `TRUE`) specifying whether to ask before
  deleting existing folders and files.

- `sbf.quiet`: A flag specifying whether to silence messages.

- `sbf.save_md`: A flag (by default `TRUE`) specifying whether
  [`sbf_save_table()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_table.md)
  and
  [`sbf_save_plot()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_plot.md)
  save a `.md` file.

- `sbf.signif`: A positive whole number (by default `22`) of the
  significant digits
  [`sbf_save_number()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_save_number.md)
  rounds to.

- `sbf.protect`: A string (by default `"none"`) of the default for the
  `protect` argument, which specifies which existing output is
  protected. If `"files"` the save functions and
  [`sbf_open_pdf()`](https://poissonconsulting.github.io/subfoldr2/reference/sbf_open_pdf.md)
  throw an error if a file they would write already exists. If `"all"`
  setting the main or sub folder with `rm = TRUE` and `ask = FALSE` also
  throws an error if the folder contains files.

## See also

Useful links:

- <https://poissonconsulting.github.io/subfoldr2>

## Author

**Maintainer**: Joe Thorley <joe@poissonconsulting.ca>
([ORCID](https://orcid.org/0000-0002-7683-4592))

Authors:

- Joe Thorley <joe@poissonconsulting.ca>
  ([ORCID](https://orcid.org/0000-0002-7683-4592))

Other contributors:

- Ayla Pearson <ayla@poissonconsulting.ca>
  ([ORCID](https://orcid.org/0000-0001-7388-1222)) \[contributor\]

- Evan Amies-Galonski <evanamiesgalonski@gmail.com>
  ([ORCID](https://orcid.org/0000-0003-1096-2089)) \[contributor\]

- Nadine Hussein <nadine@poissonconsulting.ca>
  ([ORCID](https://orcid.org/0000-0003-4470-8361)) \[contributor\]

- Duncan Kennedy ([ORCID](https://orcid.org/0009-0001-4880-5751))
  \[contributor\]

- Alan Constant ([ORCID](https://orcid.org/0000-0002-1652-4031))
  \[contributor\]

- Stefano Mezzini <stefano@poissonconsulting.ca>
  ([ORCID](https://orcid.org/0000-0001-8551-7436)) \[contributor\]

- Poisson Consulting \[copyright holder, funder\]
