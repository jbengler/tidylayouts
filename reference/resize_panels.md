# Change the panel size of an object in a layout

[`auto_width()`](https://jbengler.github.io/tidylayouts/reference/auto_width.md),
[`auto_height()`](https://jbengler.github.io/tidylayouts/reference/auto_width.md)
and
[`set_size()`](https://jbengler.github.io/tidylayouts/reference/auto_width.md)
resize ggplots themselves. Other objects in a layout (see
[`as_layout_gtable()`](https://jbengler.github.io/tidylayouts/reference/as_layout_gtable.md))
are resized through this generic, so their package decides what resizing
means, e.g. stretching a panel, or scaling an image while keeping its
aspect ratio. Objects without a method keep the size they render at.

## Usage

``` r
resize_panels(x, width = NULL, height = NULL, ...)
```

## Arguments

- x:

  An object with an
  [`as_layout_gtable()`](https://jbengler.github.io/tidylayouts/reference/as_layout_gtable.md)
  method.

- width, height:

  Panel size in mm, per panel (also for facets). `NA` makes the panel
  free, so the layout decides its size (`"null"` units in the panel
  tracks of the gtable). `NULL` leaves a dimension unchanged.

- ...:

  Passed on to methods.

## Value

An object of the same class, which renders with the new panel size.

## Details

Register the method when your package is loaded, as for
[`as_layout_gtable()`](https://jbengler.github.io/tidylayouts/reference/as_layout_gtable.md):

    s3_register("tidylayouts::resize_panels", "myclass")

## Examples

``` r
# an object that renders as a panel of the size it stores
as_layout_gtable.sized_box <- function(x, ...) {
  size <- function(v) if (is.na(v)) grid::unit(1, "null") else grid::unit(v, "mm")
  gt <- gtable::gtable(widths = size(x$width), heights = size(x$height))
  gtable::gtable_add_grob(gt, grid::rectGrob(gp = grid::gpar(fill = "grey80")),
                          t = 1, l = 1, name = "panel")
}
resize_panels.sized_box <- function(x, width = NULL, height = NULL, ...) {
  if (!is.null(width)) x$width <- width
  if (!is.null(height)) x$height <- height
  x
}
registerS3method("as_layout_gtable", "sized_box", as_layout_gtable.sized_box)
registerS3method("resize_panels", "sized_box", resize_panels.sized_box)

box <- structure(list(width = 20, height = 20), class = "sized_box")
new_row(dummy(), dummy()) |>
  new_row(auto_width(box))
```
