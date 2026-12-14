#import "template.typ": (template-base, speaker-note)

#show: template-base.with(
  title: "Template Style Guide",
  author: "Natsuki Subaru",
  date: datetime(year: 2026, month: 1, day: 1),
  keywords: ("typst", "template", "example"),
  show-title-page: true,
)

// Speaker notes only appear in the presenter PDF (`just notes`),
// never on the slide itself.
#speaker-note[Introduce yourself and the topic. Housekeeping: questions at the end.]

#pagebreak()

= Text and Inline Styles

Slides use *PT Sans* at 14pt with ragged-right paragraphs. Justified text hyphenates inside narrow
grid columns and leaves uneven word gaps, so this template turns justification off.

- *Bold* for emphasis, _italic_ for titles and asides
- `Inline code` for names like `template-base()`
- Combined *_bold italic_* works too
- Links such as https://typst.app pick up the accent color

#speaker-note[Point at the link color: it is the only accent in the deck.]

#pagebreak()

= Lists and Grid

- Lists and enumerations get the same above and below spacing
- Grids add a wider gap so columns do not crowd the text above
- Both are tunable at the top of `template.typ`

#grid(
  columns: (1fr, 1fr, 2fr),
  gutter: 2em
)[
  == Grid column 1
  Here is some column content!
  1. Enumerated point 1
  2. Enumerated point 2
  3. Enumerated point 3
][
  == Grid column 2
  Here is some more column content!
  - Point 1
  - Point 2
  - Point 3
][
  == Grid column 3
  Here is some more column content! This column is really long!
  - Point 1
  - Point 2
  - Point 3
]

#speaker-note[
  - Recap: columns are plain grids, sized with `1fr` units.
  - Ask the audience where a three-column layout would help.
]

#pagebreak()

= Tables and Figures

#grid(columns: (1fr, 1fr), gutter: 2em)[
  #figure(
    table(
      columns: (1fr, 1fr),
      align: (left, center),
      table.header[*Setting*][*Default*],
      [Slide size], [25.4 × 14.3 cm],
      [Body size], [14 pt],
      [Page margin], [1.8 cm],
      [Notes panel], [50% width],
    ),
    caption: [Slide defaults for a 16:9 deck.],
  )
][
  #figure(
    rect(width: 100%, height: 3.6cm, stroke: 0.5pt + luma(180))[
      #align(center + horizon, text(fill: luma(150))[_Image placeholder_])
    ],
    caption: [A figure slot for diagrams or images.],
  )
]

#speaker-note[Tables keep Typst's defaults; figures carry a small gap above and below.]

#pagebreak()

= Code and Quotes

```typst
#show: template-base.with(
  title: "My Talk",
  author: "Your Name",
  show-title-page: true,
)
```

#quote(block: true, attribution: [Alan Perlis])[
  A language that doesn't affect the way you think about programming is not worth knowing.
]

#speaker-note[Code blocks keep Typst's defaults; nothing here is restyled.]

#pagebreak()

= Speaker Notes

- `#speaker-note[...]` attaches a note to the current page
- Notes never render on the slide, only in the presenter PDF
- `just notes` builds a presenter copy with the slide and its notes side by side
- Page numbering stays on the slide, so the presenter view matches the audience view

#speaker-note[
  Notes are clipped to the panel. Keep each page's notes short enough to fit one slide height.
]
