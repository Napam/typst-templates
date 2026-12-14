// ── Shared constants ────────────────────────────────────
// Colors
#let meta-color = luma(110)
#let foreground-color = luma(50)
#let link-color = rgb("#2563eb")

// Typography
#let body-font = "Atkinson Hyperlegible Next"
#let body-size = 11pt
#let par-leading = 0.7em
#let par-spacing = 1.2em

// Heading sizes (absolute, so they do not multiply Typst's built-in scale)
#let title-size = body-size * 2.2
#let h1-size = body-size * 1.8
#let h2-size = body-size * 1.45
#let h3-size = body-size * 1.1

// Heading spacing, in heading em (above ≈ 2× below). Block spacing
// collapses at page tops, so these are the gaps you actually see.
#let h1-above = 2em
#let h1-below = 0.9em
#let h2-above = 1.75em
#let h2-below = 0.9em
#let h3-above = 1.8em
#let h3-below = 0.9em

// Layout
#let page-margin = 2.5cm

// Lists
#let list-above = 1.0em
#let list-below = 1.0em

// Figures
#let figure-above = 0.4em
#let figure-below = 0.6em
#let figure-caption-gap = 0.8em
#let caption-size = 0.9em

// ── Header (internal) ───────────────────────────────────
// Renders a visual title block with optional byline.
// Called automatically by template-base when show-header is true.
#let _doc-header(title, author, date) = {
  // Strings and content render as-is; datetimes are formatted.
  let formatted-date = if date == none { none } else if type(date) == datetime {
    date.display("[month repr:long] [day], [year]")
  } else {
    date
  }

  // Title — semantic H1 with outlined:false so the template's body
  // heading show rules (which add vertical spacing) don't apply. The size
  // sits inside the heading so it overrides Typst's built-in 1.4em heading
  // scale rather than multiplying it.
  heading(level: 1, outlined: false, bookmarked: false,
    text(size: title-size, title))

  // Byline: author · date. `author` may be a string, content, an array
  // of either, or none.
  {
    let parts = ()
    if type(author) == array {
      parts += author
    } else if author != none and author != "" {
      parts.push(author)
    }
    if formatted-date != none { parts.push(formatted-date) }

    if parts.len() > 0 {
      v(0.2em)
      text(size: 0.85em, fill: meta-color, parts.join([ #sym.dot.c ]))
    }
  }
}

// ── Document template ───────────────────────────────────
#let template-base(
  title: "",
  author: "",
  date: none,
  keywords: (),
  lang: "en",
  show-header: false,
  doc,
) = {
  // Document metadata takes strings only; content authors still reach the
  // byline.
  let meta-author = if type(author) == str {
    author
  } else if type(author) == array {
    author.filter(a => type(a) == str)
  } else {
    ()
  }

  set document(
    title: title,
    author: meta-author,
    keywords: keywords,
    date: if type(date) == datetime { date } else { auto },
  )

  set page(
    margin: page-margin,
    footer: context {
      let current = counter(page).get().first()
      let total = counter(page).final().first()
      set text(size: 0.85em, fill: meta-color)
      align(center, [#current / #total])
    },
  )
  // Bundled font: Atkinson Hyperlegible Next (via TYPST_FONT_PATHS)
  set text(
    size: body-size,
    font: body-font,
    lang: lang,
    fill: foreground-color,
  )
  set par(justify: true, leading: par-leading, spacing: par-spacing)

  // Headings (outlined: true excludes the doc-header title)
  show heading.where(level: 1, outlined: true): set text(size: h1-size)
  show heading.where(level: 1, outlined: true): set block(above: h1-above, below: h1-below)
  show heading.where(level: 2): set text(size: h2-size)
  show heading.where(level: 2): set block(above: h2-above, below: h2-below)
  show heading.where(level: 3): set text(size: h3-size)
  show heading.where(level: 3): set block(above: h3-above, below: h3-below)

  // Links
  show link: set text(fill: link-color)

  // Figures
  set figure(gap: figure-caption-gap)
  show figure.caption: set text(size: caption-size)
  show figure: fig => {
    v(figure-above)
    fig
    v(figure-below)
  }

  // Lists
  show list: it => block(above: list-above, below: list-below, it)
  show enum: it => block(above: list-above, below: list-below, it)

  if show-header {
    _doc-header(title, author, date)
  }

  doc
}
