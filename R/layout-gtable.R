#' Render an object to a gtable for a layout
#'
#' Layouts accept any object with an `as_layout_gtable()` method, not only
#' ggplots. The method renders the object to a [gtable][gtable::gtable()]
#' whose grobs named `"panel"` (or starting with `"panel"`) mark the tracks
#' to align on; all other tracks are treated as decoration (axes, titles,
#' legends, headers). Use it to make objects from other packages work with
#' [new_row()] and friends, without either package depending on the other.
#'
#' Track sizes are measured when the layout is drawn. Absolute units (e.g.
#' mm) give a fixed size; `"null"` units in the panel tracks let the layout
#' decide the panel size, like a ggplot without a fixed panel size.
#'
#' The method for ggplots calls [ggplot2::ggplotGrob()].
#'
#' @section Adding a method from another package:
#' Register the method when your package is loaded, so tidylayouts stays
#' optional (in `Suggests`). With a small helper such as `s3_register()`
#' from vctrs, in `.onLoad()`:
#'
#' ```r
#' s3_register("tidylayouts::as_layout_gtable", "myclass")
#' ```
#'
#' @param x An object to place in a layout.
#' @param ... Passed on to methods.
#'
#' @returns A gtable with at least one grob whose name starts with
#'   `"panel"`.
#'
#' @examples
#' # an object that renders as a 40 x 30 mm panel with a 10 mm label on the left
#' as_layout_gtable.labelled_box <- function(x, ...) {
#'   gt <- gtable::gtable(
#'     widths = grid::unit(c(10, 40), "mm"),
#'     heights = grid::unit(30, "mm")
#'   )
#'   gt <- gtable::gtable_add_grob(gt, grid::textGrob(x$label, rot = 90), t = 1, l = 1,
#'                                 name = "label")
#'   gtable::gtable_add_grob(gt, grid::rectGrob(gp = grid::gpar(fill = "grey80")),
#'                           t = 1, l = 2, name = "panel")
#' }
#' registerS3method("as_layout_gtable", "labelled_box", as_layout_gtable.labelled_box)
#'
#' box <- structure(list(label = "box"), class = "labelled_box")
#' new_row(dummy(), box)
#' @export
as_layout_gtable <- function(x, ...) {
  UseMethod("as_layout_gtable")
}

#' @export
as_layout_gtable.ggplot <- function(x, ...) {
  ggplot2::ggplotGrob(x)
}

#' @export
as_layout_gtable.default <- function(x, ...) {
  stop(
    "Can't render an object of class <", class(x)[1], "> to a gtable.",
    call. = FALSE
  )
}

#' Change the panel size of an object in a layout
#'
#' [auto_width()], [auto_height()] and [set_size()] resize ggplots
#' themselves. Other objects in a layout (see [as_layout_gtable()]) are
#' resized through this generic, so their package decides what resizing
#' means, e.g. stretching a panel, or scaling an image while keeping its
#' aspect ratio. Objects without a method keep the size they render at.
#'
#' Register the method when your package is loaded, as for
#' [as_layout_gtable()]:
#'
#' ```r
#' s3_register("tidylayouts::resize_panels", "myclass")
#' ```
#'
#' @param x An object with an [as_layout_gtable()] method.
#' @param width,height Panel size in mm, per panel (also for facets). `NA`
#'   makes the panel free, so the layout decides its size (`"null"` units in
#'   the panel tracks of the gtable). `NULL` leaves a dimension unchanged.
#' @param ... Passed on to methods.
#'
#' @returns An object of the same class, which renders with the new panel
#'   size.
#'
#' @examples
#' # an object that renders as a panel of the size it stores
#' as_layout_gtable.sized_box <- function(x, ...) {
#'   size <- function(v) if (is.na(v)) grid::unit(1, "null") else grid::unit(v, "mm")
#'   gt <- gtable::gtable(widths = size(x$width), heights = size(x$height))
#'   gtable::gtable_add_grob(gt, grid::rectGrob(gp = grid::gpar(fill = "grey80")),
#'                           t = 1, l = 1, name = "panel")
#' }
#' resize_panels.sized_box <- function(x, width = NULL, height = NULL, ...) {
#'   if (!is.null(width)) x$width <- width
#'   if (!is.null(height)) x$height <- height
#'   x
#' }
#' registerS3method("as_layout_gtable", "sized_box", as_layout_gtable.sized_box)
#' registerS3method("resize_panels", "sized_box", resize_panels.sized_box)
#'
#' box <- structure(list(width = 20, height = 20), class = "sized_box")
#' new_row(dummy(), dummy()) |>
#'   new_row(auto_width(box))
#' @export
resize_panels <- function(x, width = NULL, height = NULL, ...) {
  UseMethod("resize_panels")
}

#' @export
resize_panels.default <- function(x, width = NULL, height = NULL, ...) {
  stop(
    "Can't change the panel size of an object of class <", class(x)[1], ">.",
    call. = FALSE
  )
}

# Whether `x` has its own method for a generic of tidylayouts (not just the
# default).
has_method <- function(x, generic) {
  for (cl in class(x)) {
    if (!is.null(utils::getS3method(generic, cl, optional = TRUE,
                                    envir = asNamespace("tidylayouts")))) {
      return(TRUE)
    }
  }
  FALSE
}

has_layout_gtable <- function(x) has_method(x, "as_layout_gtable")
has_resize_panels <- function(x) has_method(x, "resize_panels")

# Render a plot leaf: its ggplot, or another object with a method.
leaf_gtable <- function(leaf) {
  x <- leaf$plot %||% leaf$object
  gt <- as_layout_gtable(x)
  if (!inherits(gt, "gtable")) {
    stop(
      "`as_layout_gtable()` must return a gtable, not an object of class <",
      class(gt)[1], ">.",
      call. = FALSE
    )
  }
  if (!any(grepl("^panel", gt$layout$name))) {
    stop(
      "The gtable of an object of class <", class(x)[1], "> has no grob named ",
      "\"panel\" to align on.",
      call. = FALSE
    )
  }
  gt
}
