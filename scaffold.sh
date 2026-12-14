#!/usr/bin/env bash
set -euo pipefail

# ── Config ───────────────────────────────────────────────────
REPO="Napam/typst-templates"
BRANCH="main"

# ── Detect local vs remote mode ─────────────────────────────
# When run from a git clone, templates/ exists nearby. When piped via curl | bash, we download from GitHub.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd 2> /dev/null || echo "")"
if [[ -n "$SCRIPT_DIR" && -d "$SCRIPT_DIR/templates" && -f "$SCRIPT_DIR/scaffold.sh" ]]; then
    MODE="local"
else
    MODE="remote"
fi

# ── Usage ────────────────────────────────────────────────────
usage() {
    cat << 'USAGE'
Usage: scaffold.sh <target-dir> [template]

Scaffold a new Typst project from a template.

Arguments:
  target-dir   Directory to create, or "." to use the current directory
  template     Template name (default: document)

What gets created:
  <target-dir>/
  ├── fonts/          Bundled fonts (self-contained, no repo dependency)
  ├── template.typ    The template file
  ├── main.typ        Your document (ready to edit)
  ├── justfile        Build runner (pre-configured for local fonts)
  └── typst.toml      Project root marker (for editor integration)

Run locally (from a clone):
  ./scaffold.sh my-project
  ./scaffold.sh my-project document

Run via curl (no clone needed):
  curl -fsSL https://raw.githubusercontent.com/Napam/typst-templates/main/scaffold.sh | bash -s my-project
USAGE
    exit "${1:-1}"
}

# ── Shared helpers ───────────────────────────────────────────
list_templates() {
    local templates_dir="$1"
    find "$templates_dir" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; | sort | paste -sd, -
}

copy_justfile() {
    local src_justfile="$1"
    local dest_justfile="$2"
    sed \
        -e 's|^src := "example.typ"|src := "main.typ"|' \
        -e 's|^notes-pdf := "example-with-notes.pdf"|notes-pdf := "presenter.pdf"|' \
        "$src_justfile" > "$dest_justfile"
    if ! grep -q 'src := "main.typ"' "$dest_justfile"; then
        echo "Error: failed to rewrite src in justfile" >&2
        exit 1
    fi
    # Only the presentation template has a notes build.
    if grep -q '^notes-pdf := ' "$src_justfile" &&
        ! grep -q 'notes-pdf := "presenter.pdf"' "$dest_justfile"; then
        echo "Error: failed to rewrite notes-pdf in justfile" >&2
        exit 1
    fi
}

create_typst_toml() {
    local dest="$1"
    cat > "$dest" << 'TOML'
# Project root marker.
# Editors (e.g. tinymist) use this file to detect the project root,
# which ensures relative font paths in ./fonts/ resolve correctly.
TOML
}

copy_entry() {
    local src="$1"
    local dest="$2"
    # Scaffolding into the template dir itself must not delete the source.
    if [[ "$src" -ef "$dest" ]]; then
        return 0
    fi
    # Replace the destination. Copying a directory into an existing directory
    # nests it (fonts/fonts) and leaves stale files behind.
    rm -rf "$dest"
    cp -RL "$src" "$dest"
}

do_scaffold() {
    local source_dir="$1"
    local repo_root="${2:-}"

    # Fail before touching TARGET if the template is incomplete.
    for required in template.typ example.typ justfile; do
        if [[ ! -f "$source_dir/$required" ]]; then
            echo "Error: template at '$source_dir' is missing '$required'." >&2
            exit 1
        fi
    done
    if [[ ! -d "$source_dir/fonts" ]]; then
        echo "Error: template at '$source_dir' is missing 'fonts/'." >&2
        exit 1
    fi
    if [[ -n "$repo_root" ]]; then
        for link in "$source_dir/fonts/"*; do
            if [[ ! -d "$repo_root/fonts/$(basename "$link")" ]]; then
                echo "Error: font '$(basename "$link")' not found in repository fonts/." >&2
                exit 1
            fi
        done
    fi

    mkdir -p "$TARGET"

    if [[ -n "$repo_root" ]]; then
        # Remote mode: symlinks in the template point outside the tarball and
        # are broken. Instead, copy the actual font directories from the repo's
        # top-level fonts/ dir, using the symlink names to know which ones.
        rm -rf "$TARGET/fonts"
        mkdir -p "$TARGET/fonts"
        for link in "$source_dir/fonts/"*; do
            local name
            name="$(basename "$link")"
            cp -R "$repo_root/fonts/$name" "$TARGET/fonts/$name"
        done
    else
        # Local mode: dereference symlinks (-RL) so the scaffolded project
        # gets real font files and is fully self-contained.
        copy_entry "$source_dir/fonts" "$TARGET/fonts"
    fi

    cp "$source_dir/template.typ" "$TARGET/template.typ"
    cp "$source_dir/example.typ" "$TARGET/main.typ"
    copy_justfile "$source_dir/justfile" "$TARGET/justfile"
    create_typst_toml "$TARGET/typst.toml"

    # Copy any extra entries (e.g. icons/, profile.png) that aren't already handled above.
    for entry in "$source_dir"/*; do
        local base
        base="$(basename "$entry")"
        case "$base" in
            fonts | template.typ | example.typ | *.pdf | justfile) continue ;;
        esac
        copy_entry "$entry" "$TARGET/$base"
    done
}

# ── Args ─────────────────────────────────────────────────────
[[ $# -lt 1 ]] && usage

case "$1" in
    -h|--help) usage 0 ;;
    -*) echo "Error: unknown option '$1'" >&2; usage 1 ;;
esac

TARGET="$1"
TEMPLATE="${2:-document}"

# ── Validate ─────────────────────────────────────────────────
if [[ -e "$TARGET" ]]; then
    if [[ ! -d "$TARGET" ]]; then
        echo "Error: '$TARGET' exists and is not a directory." >&2
        exit 1
    fi
    # Warn if the directory is not empty
    if [[ -n "$(ls -A "$TARGET" 2>/dev/null)" ]]; then
        echo "Warning: '$TARGET' is not empty. Existing files may be overwritten." >&2
        if [[ -t 0 ]]; then
            printf "Continue? [y/N] " >&2
            read -r reply
            [[ "$reply" =~ ^[Yy]$ ]] || exit 1
        else
            echo "Error: refusing to overwrite in non-interactive mode." >&2
            exit 1
        fi
    fi
fi

# ── Scaffold (local mode) ───────────────────────────────────
scaffold_local() {
    local templates_dir="$SCRIPT_DIR/templates"
    local template_dir="$templates_dir/$TEMPLATE"

    if [[ ! -d "$template_dir" ]]; then
        echo "Error: template '$TEMPLATE' not found." >&2
        echo "Available: $(list_templates "$templates_dir")" >&2
        exit 1
    fi

    do_scaffold "$template_dir"
}

# ── Scaffold (remote mode) ──────────────────────────────────
scaffold_remote() {
    # Check for required tools
    if ! command -v curl &> /dev/null; then
        echo "Error: curl is required for remote mode." >&2
        exit 1
    fi
    if ! command -v tar &> /dev/null; then
        echo "Error: tar is required for remote mode." >&2
        exit 1
    fi

    local tarball_url="https://github.com/$REPO/archive/refs/heads/$BRANCH.tar.gz"
    local repo_prefix
    repo_prefix="$(basename "$REPO")-$BRANCH"

    # Download repo tarball to a temp directory
    _tmpdir="$(mktemp -d)"
    trap 'rm -rf "$_tmpdir"' EXIT

    echo "Downloading from github.com/$REPO..."
    if ! curl -fsSL "$tarball_url" | tar xz -C "$_tmpdir"; then
        echo "Error: failed to download from $tarball_url" >&2
        exit 1
    fi

    local extracted="$_tmpdir/$repo_prefix"

    if [[ ! -d "$extracted/templates/$TEMPLATE" ]]; then
        echo "Error: template '$TEMPLATE' not found in repository." >&2
        if [[ -d "$extracted/templates" ]]; then
            echo "Available: $(list_templates "$extracted/templates")" >&2
        fi
        exit 1
    fi

    do_scaffold "$extracted/templates/$TEMPLATE" "$extracted"
}

# ── Run ──────────────────────────────────────────────────────
echo "Scaffolding '$TEMPLATE' template → $TARGET  (${MODE} mode)"

if [[ "$MODE" == "local" ]]; then
    scaffold_local
else
    scaffold_remote
fi

echo ""
echo "Done! Created:"
(cd "$TARGET" && find . -mindepth 1 -maxdepth 2 -not -path './.git/*' | sort | sed 's|^./||' | while read -r f; do
    if [[ -d "$f" ]]; then
        echo "  $f/"
    else
        echo "  $f"
    fi
done)
echo ""
echo "Next steps:"
echo "  cd \"$TARGET\""
echo "  just build          # or: just watch"
