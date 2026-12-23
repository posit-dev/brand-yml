describe("brand_color_pluck()", {
  it("detects cyclic references in brand.color.palette", {
    brand <- list(
      color = list(
        palette = list(red = "blue", blue = "red")
      )
    )

    expect_error(
      brand_color_pluck(brand, "red"),
      "palette.red -> palette.blue -> palette.red"
    )

    expect_error(
      brand_color_pluck(brand, "blue"),
      "palette.blue -> palette.red -> palette.blue"
    )
  })

  it("detects cyclic references in brand.color", {
    brand <- list(
      color = list(
        primary = "secondary",
        secondary = "primary"
      )
    )

    expect_error(
      brand_color_pluck(brand, "primary"),
      "primary -> secondary -> primary"
    )

    expect_error(
      brand_color_pluck(brand, "secondary"),
      "secondary -> primary -> secondary"
    )
  })

  it("detects cyclic references in brand.color and brand.color.palette", {
    brand1 <- list(
      color = list(
        palette = list(
          primary = "secondary",
          secondary = "resolved" # cycles before reaches here
        ),
        primary = "primary",
        secondary = "primary" # bad
      )
    )

    expect_error(
      brand_color_pluck(brand1, "primary"),
      "primary -> palette.primary -> secondary -> palette.primary"
    )

    brand2 <- list(
      color = list(
        palette = list(red = "primary"),
        primary = "red"
      )
    )

    expect_error(
      brand_color_pluck(brand2, "red"),
      "palette.red -> primary -> palette.red"
    )

    expect_error(
      brand_color_pluck(brand2, "primary"),
      "primary -> palette.red -> primary"
    )
  })

  it("avoids high levels of recursion", {
    max_recursion <- 101
    seq_max <- 1:max_recursion
    color_ref <- function(i) sprintf("color%s", i)

    brand <- list(
      color = list(
        palette = lapply(
          rlang::set_names(seq_max, color_ref(seq_max - 1)),
          color_ref
        )
      )
    )

    expect_error(
      brand_color_pluck(brand, color_ref(0)),
      "recursion limit"
    )
  })

  it("returns `key` if `brand.color` isn't present", {
    brand <- list(meta = list(name = "no color"))
    expect_equal(brand_color_pluck(brand, "red"), "red")
  })

  it("returns `NULL` if the color is preset but `NULL`", {
    brand <- list(color = list(secondary = NULL, palette = list(black = NULL)))
    expect_null(brand_color_pluck(brand, "secondary"))
    expect_null(brand_color_pluck(brand, "black"))
  })

  it("errors if the color value is not a string", {
    brand <- list(
      color = list(
        secondary = 123456,
        palette = list(black = 123456)
      )
    )

    expect_error(brand_color_pluck(brand, "secondary"), "brand.color.secondary")
    expect_error(brand_color_pluck(brand, "black"), "brand.color.palette.black")
  })

  it("resolves color references across kebab-case and snake_case names", {
    brand <- as_brand_yml(list(
      color = list(
        primary = "blue",
        secondary = "info",
        info = "light-blue",
        palette = list(
          blue = "#004488",
          light_blue = "#c3ddff"
        )
      )
    ))

    expect_equal(brand_color_pluck(brand, "primary"), "#004488")
    expect_equal(brand_color_pluck(brand, "info"), "#c3ddff")
    expect_equal(brand_color_pluck(brand, "secondary"), "#c3ddff")
    expect_equal(brand_color_pluck(brand, "light-blue"), "#c3ddff")
    expect_equal(brand_color_pluck(brand, "light_blue"), "#c3ddff")
    expect_equal(brand_color_pluck(brand, "green"), "green")

    raw_brand <- list(
      color = list(
        info = "light_blue",
        palette = list("light-blue" = "#c3ddff")
      )
    )
    expect_equal(brand_color_pluck(raw_brand, "info"), "#c3ddff")

    both_brand <- list(
      color = list(
        palette = list("light-blue" = "#111111", "light_blue" = "#222222")
      )
    )
    expect_equal(brand_color_pluck(both_brand, "light-blue"), "#111111")
    expect_equal(brand_color_pluck(both_brand, "light_blue"), "#222222")
  })

  it("detects cyclic references across kebab-case and snake_case names", {
    brand <- list(
      color = list(
        palette = list(
          light_blue = "sky-blue",
          sky_blue = "light-blue"
        )
      )
    )

    expect_error(
      brand_color_pluck(brand, "light-blue"),
      "palette.light_blue -> palette.sky_blue -> palette.light_blue"
    )
  })
})

test_that("brand.color is validated for unexpected fields and basic field structure", {
  expect_error(
    as_brand_yml(list(color = list(palette = "one"))),
    "color[.]palette"
  )

  expect_error(
    as_brand_yml(list(color = list(palette = list("one")))),
    "color[.]palette"
  )

  expect_error(
    as_brand_yml(list(color = list(palette = list("one" = 12)))),
    "color[.]palette[.]one"
  )

  expect_error(
    as_brand_yml(list(color = list(bad = "foo"))),
    "Unexpected"
  )

  for (key in brand_color_fields_theme()) {
    b <- list(color = list())
    b$color[[key]] <- 123

    expect_error(
      as_brand_yml(!!b),
      sprintf("color[.]%s", key)
    )
  }
})
