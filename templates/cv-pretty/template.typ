// ── Designed (human-friendly) CV layout ──────────────────────────────
// Multi-column grids, profile image, inline SVG icons, styled skill tag
// boxes. Optimized for visual appeal.
//
// Font: PT Sans (bundled in ./fonts via TYPST_FONT_PATHS)
// Icons: ./icons/*.svg (phone, email, location, github, linkedin, website, calendar)

// ── Constants ────────────────────────────────────────────────────────

#let body-font = "PT Sans"
#let page-margin = 2cm  // tighter than the document: the entry grid needs the width
#let body-size = 10pt
#let label-size = 11pt
// The designed CV runs one step larger than the ATS one (name 20 vs 18,
// section 14 vs 13): the extra rank is part of the visual layout.
#let name-size = 20pt
#let section-size = 14pt
#let tag-size = 9pt
#let text-color = luma(40)
#let meta-color = luma(100)
#let tag-fill = luma(240)
// The left column must hold the longest contact value next to its icon:
// "mitsuha@musubi-analytics.com" measures 4.84 cm at 10 pt, plus a 9 pt icon.
#let entry-columns = (4.5fr, 9fr)
#let entry-gutter = 1.5em
#let entry-spacing = 1.85em
#let icon-height = 12pt
#let meta-icon-height = 9pt

#let tag(name) = box(
  fill: tag-fill,
  inset: (x: 4pt, y: 3pt),
  outset: (y: 1.5pt),
  radius: 2pt,
  text(size: tag-size, name),
)

#let skill-tags(items) = {
  set par(leading: 0.55em)
  items.map(item => tag(item)).join(h(3pt))
}

#let skill-category(
  name: "",
  skills: (),
) = {
  block(below: 1.5em, breakable: false, grid(
    columns: entry-columns,
    column-gutter: entry-gutter,
    {
      set par(justify: false)
      text(size: label-size, weight: "semibold", name)
    },
    skill-tags(skills),
  ))
}

// ── Icons ────────────────────────────────────────────────────────────

#let icon(name, height: icon-height, shift: none, fill: none) = {
  let s = if shift != none { shift } else { (height - 0.7em) / 2 }
  // Hack to change the fill color of an SVG icon: read the file as text, replace the currentColor
  let img = if fill != none {
    let svg = read("icons/" + name + ".svg")
    let svg = svg.replace("currentColor", fill.to-hex())
    image(bytes(svg), format: "svg")
  } else {
    image("icons/" + name + ".svg")
  }
  box(
    baseline: s,
    height: height,
    img,
  )
  h(3pt)
}

// Shared base for education, work experience and selected-project entries.
// 2-column grid: metadata left, bold title + description right.
#let _entry(
  title: "",
  organization: "",
  dates: "",
  location: "",
  description: [],
) = {
  block(below: entry-spacing, breakable: true, grid(
    columns: entry-columns,
    gutter: entry-gutter,
    {
      set par(justify: false)
      // Dates wrap only at spaces; an e-mail is never hyphenated.
      set text(hyphenate: false)
      stack(
        spacing: 6.0pt,
        // One step under the role: the role is the rank that should read
        // first in this row.
        text(size: body-size, weight: "semibold", organization),
        v(0.75em),
        text(size: body-size, fill: meta-color, dates),
        if location != "" {
          text(size: body-size, fill: meta-color,
            box[#icon("location", height: meta-icon-height, fill: meta-color)#location])
        },
      )
    },
    {
      text(size: label-size, weight: "bold", title)
      v(0pt)
      text(size: body-size, description)
    },
  ))
}

#let education-entry(
  degree: "",
  institution: "",
  dates: "",
  location: "",
  description: [],
) = _entry(
  title: degree,
  organization: institution,
  dates: dates,
  location: location,
  description: description,
)

#let work-experience-entry(
  title: "",
  company: "",
  dates: "",
  location: "",
  description: [],
) = _entry(
  title: title,
  organization: company,
  dates: dates,
  location: location,
  description: description,
)

// Selected-project entries reuse _entry, appending skill tags to the description.
#let selected-project-entry(
  name: "",
  place: "",
  dates: "",
  description: [],
  skills: (),
  skills-label: "Technologies",
) = {
  let desc = {
    description
    if skills.len() > 0 {
      // Keep the label with its tags when the entry is split across pages.
      block(breakable: false)[
        #v(4pt)
        #text(weight: "semibold", fill: meta-color, skills-label + ": ")
        #skill-tags(skills)
      ]
    }
  }
  _entry(
    title: name,
    organization: place,
    dates: dates,
    location: "",
    description: desc,
  )
}

#let reference-entry(
  name: "",
  phone: "",
  email: "",
  description: [],
  phone-label: "Phone",
  email-label: "Email",
) = {
  block(below: entry-spacing, breakable: false, grid(
    columns: entry-columns,
    gutter: entry-gutter,
    {
      set par(justify: false)
      set text(hyphenate: false)
      stack(
        spacing: 6.0pt,
        text(size: label-size, weight: "semibold", name),
        if phone != "" {
          text(size: body-size, fill: meta-color,
            box[#icon("phone", height: meta-icon-height, fill: meta-color)#phone])
        },
        if email != "" {
          text(size: body-size, fill: meta-color,
            box[#icon("email", height: meta-icon-height, fill: meta-color)#email])
        },
      )
    },
    text(size: body-size, description),
  ))
}

// 2-column grid (7fr, 4fr): name heading, subtitle, contacts with icons,
// summary heading + intro on left; profile image on right.
#let header(
  name: "",
  subtitle: [],
  contacts: (),
  introduction: [],
  summary-heading: "",
  profile-image: none,
) = {
  let left-content = [
    #heading(depth: 1, text(size: name-size, name))
    #v(-0.75em)
    #text(weight: "medium", size: 12pt, subtitle)

    #(
      contacts
        .map(c => box[
          #icon(c.icon-name)#if "url" in c {
            link(c.url, c.display)
          } else {
            c.display
          }
        ])
        .join(h(12pt))
    )

    #if summary-heading != "" [= #summary-heading]

    #introduction
  ]

  if profile-image != none {
    grid(
      left-content,
      layout(size => box(
        width: 100%,
        height: size.width * (5 / 4),
        clip: true,
        image(profile-image, width: 100%, height: 100%, fit: "cover"),
      )),
      columns: (7fr, 4fr),
      column-gutter: 2em,
    )
  } else {
    left-content
  }
}

#let cv(
  name: "",
  lang: "en",
  keywords: (),
) = body => {
  set document(
    title: "CV - " + name,
    author: name,
    keywords: keywords,
    date: none,
  )
  set page(
    margin: page-margin,
    footer: context {
      let current = counter(page).get().first()
      let total = counter(page).final().first()
      set text(size: body-size, fill: meta-color)
      align(center, [#current / #total])
    },
  )
  // Bundled font: PT Sans (via TYPST_FONT_PATHS)
  set text(size: body-size, font: body-font, lang: lang, fill: text-color)
  set par(justify: true)

  // Add breathing room before each section heading (level 1). The size is
  // absolute, so it overrides Typst's built-in 1.4em heading scale.
  show heading.where(level: 1): set text(size: section-size)
  show heading.where(level: 1): it => {
    v(0.3em)
    it
    v(0.6em)
  }

  body
}
