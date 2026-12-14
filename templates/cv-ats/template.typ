// ── ATS-friendly CV layout ─────────────────────────────────────────────
// Single-column, no images, no icons, no decorative elements, plain text
// flow. Optimized for machine parsing.
//
// Font: PT Sans (bundled in ./fonts via TYPST_FONT_PATHS)

// ── Constants ────────────────────────────────────────────────────────

#let body-font = "PT Sans"
#let page-margin = 2.75cm
#let body-size = 10pt
#let label-size = 11pt
// ATS runs one step smaller than the designed CV (name 18 vs 20,
// section 13 vs 14): dense plain text parses and scans better at 10pt.
#let name-size = 18pt
#let section-size = 13pt
#let section-tracking = 0.5pt
#let meta-color = luma(100)
#let entry-spacing = 1.85em
#let header-gap = 0.8em
#let header-below = 1.6em

// ── Skills ───────────────────────────────────────────────────────────

// Bold label on its own line, followed by a plain comma-separated skill list.
#let skill-category(
  name: "",
  skills: (),
) = {
  block(below: entry-spacing, {
    text(size: label-size, weight: "bold", name)
    linebreak()
    text(size: body-size, skills.join(", "))
  })
}

// ── Entries (work experience / education) ────────────────────────────

// Shared base for education and work experience entries.
// Single-column stacked layout — critical for ATS parsing.
// Title and subtitle (company/institution) on the same line, separated by a
// comma — the most universally recognized pattern for ATS parsers.  Avoids
// em-dashes/en-dashes which some older systems mis-parse.
// Entries stay on one page: a split entry strands the title or the date line.
#let _entry(
  title: "",
  subtitle: "",
  dates: "",
  location: "",
  description: [],
) = {
  block(below: entry-spacing, breakable: false, {
    // Title line (e.g. "Fullstack Developer & Technical Lead, IslandGarden")
    {
      text(size: label-size, weight: "bold", title)
      if subtitle != "" {
        text(size: label-size, ", ")
        text(size: label-size, emph(subtitle))
      }
    }
    // Metadata line: "August 2023 - May 2026 | Bergen".  Built from the
    // non-empty parts so a missing date never leaves a leading " | ".
    let meta = (dates, location).filter(part => part != "").join(" | ")
    if meta != "" {
      v(-0.5em)
      // Uses ASCII hyphen-minus and single-space pipes for maximum ATS compat.
      text(size: body-size, fill: meta-color, meta)
      parbreak()
    } else {
      parbreak()
    }
    text(size: body-size, description)
  })
}

#let education-entry(
  degree: "",
  institution: "",
  dates: "",
  location: "",
  description: [],
) = _entry(
  title: degree,
  subtitle: institution,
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
  subtitle: company,
  dates: dates,
  location: location,
  description: description,
)

#let selected-project-entry(
  name: "",
  place: "",
  dates: "",
  description: [],
  skills: (),
  skills-label: "Technologies",
) = {
  _entry(
    title: name,
    subtitle: place,
    dates: dates,
    description: {
      description
      if skills.len() > 0 {
        set text(fill: meta-color)
        parbreak()
        text(size: label-size, weight: "bold", skills-label + ": ")
        text(size: body-size, skills.join(", "))
      }
    },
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
  block(below: entry-spacing, breakable: false, {
    text(size: label-size, weight: "bold", name)
    v(-0.25em)
    text(size: body-size, fill: meta-color, {
      if phone != "" {
        text(weight: "bold", phone-label + ": ")
        phone
      }
      if email != "" {
        if phone != "" { " | " }
        text(weight: "bold", email-label + ": ")
        email
      }
    })
    v(-0.25em)
    text(size: body-size, description)
  })
}

// ── Header ───────────────────────────────────────────────────────────

// Full-width single-column header.  No profile image, no icons.
// Contacts are pipe-separated on one line — most ATS parsers handle this well,
// and it saves vertical space.  Each contact type (email, phone, location, URL)
// is a plain text field or clickable link.
#let header(
  name: "",
  subtitle: [],
  contacts: (),
) = {
  block(below: header-gap, {
    text(size: name-size, weight: "bold", name)
  })

  block(below: header-gap, {
    text(size: label-size, subtitle)
  })

  block(below: header-below, {
    text(
      size: body-size,
      fill: meta-color,
      contacts
        .map(c => {
          if "url" in c {
            link(c.url, c.display)
          } else {
            c.display
          }
        })
        .join(" | "),
    )
  })
}

// ── Show-rule wrapper ────────────────────────────────────────────────

// Document metadata, page settings, font, heading styles.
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
  set text(size: body-size, font: body-font, lang: lang, hyphenate: false)
  // No hyphenation, so justification has nowhere to borrow width and produces
  // loose word gaps.  Ragged right reads better and parses the same.
  set par(justify: false)

  // Normalize en-dashes and em-dashes to ASCII hyphen-minus.  ATS regex
  // patterns for date ranges (e.g. "2023 - 2026") reliably match hyphens but
  // sometimes miss Unicode dashes.
  show sym.dash.en: "-"
  show sym.dash.em: "-"

  // Section headings: generous space above for clear section breaks.
  // We style via `set` rules and wrap `it` rather than replacing it with raw
  // `text()`, so that the heading element itself is emitted to the PDF.  Typst
  // maps heading elements to /H1 structure tags — these help ATS parsers
  // segment the CV into sections.
  show heading.where(level: 1): set text(size: section-size, weight: "bold", tracking: section-tracking)
  show heading.where(level: 1): it => {
    v(1.0em)
    upper(it)
    v(0.75em)
  }

  body
}
