# typst-templates

Template scaffolding system for typst documents, think shadcn, but for typst templates.

## Quick start

Scaffold a new project with one command (no clone needed):

```bash
# Create my-project using "document" template (default)
curl -fsSL https://raw.githubusercontent.com/Napam/typst-templates/main/scaffold.sh | bash -s my-project
```

```bash
# or specify template directly
curl -fsSL https://raw.githubusercontent.com/Napam/typst-templates/main/scaffold.sh | bash -s my-project document
```

Requires: [just](https://github.com/casey/just) (`brew install just` / `cargo install just`)

This creates a self-contained project with bundled fonts:

```
my-project/
├── fonts/          Bundled fonts (per template)
├── template.typ    The template (yours to tweak)
├── main.typ        Your document (start writing here)
├── justfile        just build / just watch
├── typst.toml      Project root marker (for editor integration)
└── ...             Extra template files (e.g. icons/, profile.png), if any
```

Then:

```bash
cd my-project
just build          # or: just watch
```

The available templates are:

| Name         | Description                                                                         |
| ------------ | ----------------------------------------------------------------------------------- |
| document     | The default template. This template is for general documents                        |
| presentation | Template to make presentations (like Beamer in LaTeX), with speaker notes support   |
| cv-ats       | ATS optimized CV template                                                           |
| cv-pretty    | Template for pretty looking CV intended for people to read, but not as ATS friendly |

### Presentation speaker notes

The `presentation` template has `#speaker-note[...]` for notes that never appear on the slide:

```typst
#import "template.typ": (template-base, speaker-note)

= My slide
Visible content.
#speaker-note[Remind the audience of the deadline. Time check: 10 minutes left.]
```

`just notes` compiles a presenter copy: a doubled-width PDF with the slide on the left half and its notes on the right. Notes are clipped to the panel, so keep each slide's notes short enough to fit. In this repo that file is `example-with-notes.pdf`, committed next to `example.pdf`; scaffolded projects name it `presenter.pdf`. Open it in a presenter tool that shows the slide half full-screen on the audience display and the full page on yours: the audience sees only the slide, while you see the notes. The justfile stops at building the PDF, so use whichever tool you have.

### From a local clone

```bash
git clone git@github.com:Napam/typst-templates.git
cd typst-templates
./scaffold.sh ~/Documents/my-report
./scaffold.sh ~/Documents/my-report document    # explicit template name
```

You can also scaffold into an existing directory (including `.`):

```bash
mkdir my-project && cd my-project
../scaffold.sh . document
```

If the directory is not empty, the script warns and asks for confirmation before
proceeding. In non-interactive mode (e.g. piped via `curl | bash`), it refuses
to scaffold into a non-empty directory.

## Why would this be better than global templates?

I could put typst template files at `{data-dir}/typst/packages/local`, then I
could import "globally". To me this brings some issues:

1. If I update the template, existing documents can change appearance on
   recompilation.

2. It requires me to have the templates "installed" in my environment

3. Available fonts vary across environments, so templates may break.

This solution "bundles" everything I need for a typst project into a single directory,
making it way more reproducible.

1. Scaffolds a template file, font, and a justfile for convenience.
2. I get to have this repo as a central place to store and version control my typst templates.
3. Existing scaffolded projects won't change, since they are entirely self contained.

<br>
<br>

## Developer Guide

### Repo layout

```
typst-templates/
├── fonts/                          Shared font library (all available fonts)
│   ├── atkinson-hyperlegible-next/
│   │   ├── *.ttf
│   │   └── OFL.txt
│   └── ptsans/
│       ├── *.ttf
│       └── OFL.txt
├── templates/
│   └── document/                   One directory per template
│       ├── fonts/                  Symlinks → ../../fonts/<font-dir>
│       ├── template.typ            Template source
│       ├── example.typ             Example document that uses the template
│       ├── example.pdf             Built example, committed with the source
│       └── justfile                Build runner (works in-repo and scaffolded)
├── .hooks/
│   └── pre-commit                  Rebuilds examples and stages the PDFs
├── justfile                        Root runner: build, clean, setup-githook
├── scaffold.sh                     Project scaffolder (local + remote modes)
└── README.md
```

The presentation template also commits `example-with-notes.pdf`, the same
example built with the speaker notes panel, so you can preview the presenter
layout on GitHub. Scaffolded projects name that generated file `presenter.pdf`
instead.

After cloning, run `just setup-githook` once. It symlinks `.hooks/pre-commit`
into `.git/hooks/`, so every commit rebuilds the template examples and stages
the regenerated `example*.pdf` files. The hook refuses to run when `templates/`,
`fonts/` or the root `justfile` have unstaged changes, because it builds the
working tree and the commit only contains the index, so those PDFs would not
match the committed source. `just clean` removes every PDF, including the
committed examples; `just build` regenerates them.

Each template's `fonts/` directory contains **symlinks** to the shared `fonts/`
at the repo root. This means the in-repo template directory mirrors the
structure of a scaffolded project, and both use
`export TYPST_FONT_PATHS := "fonts"` in the justfile.

### Adding a new template

1. Create `templates/<name>/` with these files:
   - **`template.typ`** - The template.
   - **`example.typ`** - A working example that imports and uses the template.
   - **`justfile`** - Copy from an existing template; adjust if needed.

2. Add any new fonts to `fonts/<font-dir>/` (include the `OFL.txt` license file).

3. Symlink the fonts your template needs:

   ```bash
   mkdir -p templates/<name>/fonts
   ln -s ../../../fonts/<font-dir> templates/<name>/fonts/<font-dir>
   ```

4. Add the new template to the root `justfile`'s `templates` list so that
   `just build` and `just clean` include it.

5. Test: `./scaffold.sh /tmp/test-project <name>` and run `just build` in the output.

### How fonts work

Fonts live in `fonts/` at the repo root. Each template symlinks only the fonts it
needs into its own `fonts/` directory. When scaffolding, the symlinks are
dereferenced so the output project gets real copies.

The symlink path is always `../../../fonts/<font-dir>` (three levels up from
`templates/<name>/fonts/`).

If a symlink is broken (target font directory doesn't exist), `typst` still
exits 0. It prints `warning: unknown font family: ...` and renders with a
fallback font, so `just build` produces a PDF with the wrong typeface instead
of failing. Check the build output for that warning after touching fonts or
symlinks.

### How `scaffold.sh` works

The scaffolder creates a self-contained project from a template. It runs in two
modes:

| Mode       | Trigger                                           | Font/template source               |
| ---------- | ------------------------------------------------- | ---------------------------------- |
| **Local**  | Run from a clone (`./scaffold.sh my-project`)     | Local `templates/` dir             |
| **Remote** | Piped via curl (`curl ... \| bash -s my-project`) | Downloads repo tarball from GitHub |

**What it does:**

1. Validates the target (may be an existing directory, including `.`; warns and
   prompts if non-empty) and the template name.
2. Copies the fonts the template needs (symlinks are dereferenced into real
   files).
3. Copies `template.typ` as-is and `example.typ` as `main.typ`.
4. Rewrites the justfile: `src` → `"main.typ"`.
5. Creates `typst.toml`, a project root marker for editor integration.
6. Copies any extra files from the template directory (e.g. `icons/`,
   `profile.png`). Build output (`*.pdf`) is not copied.

### Justfile conventions

Each template's justfile uses two settings:

```just
export TYPST_FONT_PATHS := "fonts"   # Bundled fonts dir (env var read by typst CLI)
src := "example.typ"                 # Default source file (scaffold changes to "main.typ")
```

The `TYPST_FONT_PATHS` environment variable is Typst's official mechanism for
additional font directories. The justfile exports it so that `typst compile` and
`typst watch` find the bundled fonts without system installation.

The presentation justfile adds `notes-pdf`, the output of `just notes`: in this
repo it is `example-with-notes.pdf`, and scaffolded projects rewrite it to
`presenter.pdf`.

#### Editor integration (optional)

The env var covers `just build` and `just watch`, but your editor's language
server and preview tools run outside of `just`, so they won't see
`TYPST_FONT_PATHS` unless you configure them separately.

<details>
<summary><strong>Neovim (tinymist + typst-preview.nvim)</strong></summary>

Scaffolded projects include a `typst.toml` at the project root. Tinymist uses
this file to detect the project root, so relative `fontPaths` resolve correctly
assuming tinymist is configured to recognize `typst.toml` as a root marker:

```lua
-- In your LSP config (e.g. lspconfig or vim.lsp.config):
vim.lsp.config("tinymist", {
    root_markers = { 'typst.toml', '.git' },
    settings = {
        fontPaths = { "fonts" },
    },
})
```

For typst-preview.nvim, which spawns a separate `tinymist preview` process, add
`--font-path` via `extra_args`. It walks upward to find `typst.toml` and uses
that directory as the root:

```lua
require('typst-preview').setup {
    extra_args = function(path_of_main_file)
        local main_dir = vim.fs.dirname(vim.fn.fnamemodify(path_of_main_file, ':p'))
        local found = vim.fs.find('typst.toml', { path = main_dir, upward = true })
        local root = #found > 0 and vim.fs.dirname(found[1]) or main_dir
        local font_dir = root .. '/fonts'
        if vim.uv.fs_stat(font_dir) then
            return { '--font-path', font_dir }
        end
        return {}
    end,
}
```

</details>

<details>
<summary><strong>VS Code (tinymist extension)</strong></summary>

Add to your workspace or user `settings.json`:

```json
{
  "tinymist.fontPaths": ["${workspaceFolder}/fonts"]
}
```

The VS Code extension handles both LSP and preview, so this single setting
covers both.

</details>

<details>
<summary><strong>Other editors / universal (direnv)</strong></summary>

If you use [direnv](https://direnv.net/), add a `.envrc` to each project:

```bash
export TYPST_FONT_PATHS="fonts"
```

Then `direnv allow`. This sets the env var for your entire shell session in that
directory, so every tool (CLI, LSP, preview) inherits it. The scaffolder does not
create this file by default, add it manually if you use direnv.

</details>
