// ── Shared constants ────────────────────────────────────
// Colors
#let meta-color = luma(110)
#let foreground-color = luma(50)
#let link-color = rgb("#2563eb")
#let page-fill = rgb(255, 255, 255)
#let notes-fill = luma(245)

// Typography
#let body-font = "PT Sans"
#let body-size = 14pt
// Notes are read at a glance mid-talk, so they are sized for scanning
// rather than derived from the slide body.
#let notes-size = 14pt
#let notes-title-size = notes-size * 1.2
#let par-leading = 0.7em
#let par-spacing = 1.2em

// Heading sizes (absolute, so they do not multiply Typst's built-in scale)
#let title-size = body-size * 2.8
#let h1-size = body-size * 1.8
#let h2-size = body-size * 1.45
#let h3-size = body-size * 1.1

// Heading spacing, in heading em (above ≈ 2× below). Block spacing
// collapses at page and cell tops, so these are the gaps you actually see.
#let h1-above = 2em
#let h1-below = 0.9em
#let h2-above = 1.75em
#let h2-below = 0.9em
#let h3-above = 1.8em
#let h3-below = 0.9em

// Layout. The narrow margin buys back the room the 14pt body needs; at
// 16:9 a 2.5cm margin pushes the densest slide onto a fourth page.
#let slide-width = 25.4cm
#let slide-height = slide-width * 9 / 16
#let page-margin = 1.8cm

// Lists
#let list-above = 1.0em
#let list-below = 1.0em

// Grids
#let grid-above = 2em
#let grid-below = 1.0em

// Figures
#let figure-above = 0.4em
#let figure-below = 0.6em
#let figure-caption-gap = 0.8em
#let caption-size = 0.9em

// ── Speaker notes ───────────────────────────────────────
// Records a note against the current page. Emits nothing on the slide.
// Notes render only in presenter mode: compile with `--input notes=true`
// (see `just notes`) to get a doubled-width PDF, slide on the left and
// notes on the right, for a presenter tool.
// Notes are clipped to the panel: keep each page's notes short enough
// to fit one slide height.
#let _speaker-notes = state("speaker-notes", (:))

#let speaker-note(body) = context {
  // Key by physical page, not the page counter, so resetting the
  // counter (common after a title slide) cannot merge two pages' notes.
  let page-no = here().page()
  _speaker-notes.update(notes => {
    let existing = notes.at(str(page-no), default: ())
    notes.insert(str(page-no), existing + (body,))
    notes
  })
}

// ── Header (internal) ───────────────────────────────────
// Renders a visual title block with optional byline.
// Called automatically by template-base when show-title-page is true.
#let _doc-header(title, author, date) = {
  set align(center + horizon)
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
      v(1em)
      text(size: 1em, fill: meta-color, parts.join([ #sym.dot.c ]))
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
  show-title-page: false,
  doc,
) = {
  // Presenter mode doubles the page width: slide left, notes right.
  let presenter-mode = sys.inputs.at("notes", default: "false") in ("true", "1")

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
    fill: page-fill,
    width: slide-width * if presenter-mode { 2 } else { 1 },
    height: slide-height,
    // In presenter mode the extra right margin holds the slide content
    // to its own half; the page header draws the notes panel beside it.
    margin: (
      left: page-margin,
      right: page-margin + if presenter-mode { slide-width } else { 0pt },
      top: page-margin,
      bottom: page-margin,
    ),
    numbering: "1",
    footer: context {
      set text(size: 0.85em, fill: meta-color)
      align(center, counter(page).display("1"))
    },
    header: if presenter-mode {
      context {
        let page-no = here().page()
        let notes = _speaker-notes.final().at(str(page-no), default: ())
        // Float placement originates at the content-area corner (inside
        // the margins), so offsets compensate by page-margin. The rect
        // is oversized by one margin; the page edge clips the overflow.
        place(left + top, float: true,
          dx: slide-width - page-margin, dy: -page-margin,
          rect(width: slide-width, height: slide-height + page-margin, fill: notes-fill))
        if notes.len() > 0 {
          place(left + top, float: true,
            dx: slide-width, dy: 0pt,
            // The page header is only one margin tall, so the block needs
            // its own height. Without it a note taller than the header
            // fragments and the lines draw on top of each other.
            block(
              width: slide-width - 2 * page-margin,
              height: slide-height - 2 * page-margin,
              clip: true,
              {
                set text(size: notes-size, fill: foreground-color)
                set par(justify: false)
                text(size: notes-title-size, weight: "bold", fill: meta-color, [Notes])
                parbreak()
                for note in notes {
                  note
                  parbreak()
                }
              },
            ))
        }
      }
    } else { none },
  )
  // Bundled font: PT Sans (via TYPST_FONT_PATHS)
  set text(
    size: body-size,
    font: body-font,
    lang: lang,
    fill: foreground-color,
  )
  // Slides are short, ragged-right lines; justification hyphenates narrow
  // grid columns and stretches word gaps.
  set par(justify: false, leading: par-leading, spacing: par-spacing)

  // Headings (outlined: true excludes the doc-header title)
  show heading.where(level: 1, outlined: true): set text(size: h1-size)
  show heading.where(level: 1, outlined: true): set block(above: h1-above, below: h1-below)
  show heading.where(level: 2): set text(size: h2-size)
  show heading.where(level: 2): set block(above: h2-above, below: h2-below)
  show heading.where(level: 3): set text(size: h3-size)
  show heading.where(level: 3): set block(above: h3-above, below: h3-below)

  // Wrap `it` in a `block(above:, below:)` rather than using
  // `set block(above:, below:)` inside the show body. The `set` form
  // does not reliably attach to the already-constructed list/enum
  // (notably `above:` is ignored for lists/enum placed inside grid
  // cells, where the element's own default spacing leaks through).
  // Wrapping the element makes both spacings honored everywhere.
  show list: it => block(above: list-above, below: list-below, it)
  show enum: it => block(above: list-above, below: list-below, it)

  // Grids are content blocks: keep them clear of adjacent text. Wrapping
  // (rather than `set block`) also works when the grid starts a cell.
  show grid: it => block(above: grid-above, below: grid-below, it)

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

  if show-title-page {
    _doc-header(title, author, date)
  }

  doc
}
