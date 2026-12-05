#' Create a new R Markdown file from the template
#'
#' Creates and writes to file a new R Markdown (.Rmd) file from the
#' \code{resrepo} template. The YAML header contains the \code{knit_to_results}
#' function, and the template includes code chunks for setting input and output
#' directories using resrepo functions.
#'
#' @param filename file path to new Rmd file to be created, excluding file
#'   extension. Can be in a subfolder, e.g. \code{"code/s01_process_data"}. This
#'   will be passed through the \code{path_resrepo()} function so should be
#'   specified from the top level of the repository.
#'
#' @export
#'
create_rmd <- function(filename) {
  filename <- path_resrepo(filename) # sanitise the filepath input
  # ensure parent directories exist (rmarkdown::draft() fails if they do not)
  dir.create(dirname(filename), recursive = TRUE, showWarnings = FALSE)
  rmarkdown::draft(
    file = filename, template = "resrepo-rmd-template",
    package = "resrepo", create_dir = "default", edit = FALSE
  )
}
