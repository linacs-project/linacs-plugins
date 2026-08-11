# linacs-kde-plasma

A LINACS plugin adding two action types for KDE Plasma configuration that
don't exist in LINACS core: `:kde-config` (single INI keys, via
`kwriteconfig6`/`kreadconfig6`) and `:kde-apply` (theme/color-scheme/
cursor/wallpaper, via the `plasma-apply-*` tools).

## Why this is a plugin and not a provider file

KDE Plasma's configuration model is genuinely different from "map facts
to a list of built-in actions" — it needs its own action types, with
their own idempotency checks, because LINACS core has no concept of an
INI key or a `plasma-apply-*` tool.  That's more than *configuration*
(picking which built-ins to use and how); it's *capability* (teaching
LINACS a new kind of action entirely).  LINACS draws this line: common,
broadly-useful capability lives in core; specific, niche capability — a
single desktop environment's own tooling — belongs in a plugin, loaded
the same way as any other, with the same conflict rules (two plugins
registering the same action-type name, fact key, etc. are still caught
the same way core enforces it for its own registrations).

## Installation

Place (or symlink) this directory under your LINACS project's
`plugins/` directory.  LINACS discovers and loads it automatically at
startup via `discover-project-plugins`:

```sh
ln -s /path/to/linacs-kde-plasma ~/linacs-home/plugins/linacs-kde-plasma
```

Or install it somewhere in ASDF's source registry
(e.g. `~/quicklisp/local-projects/`) — LINACS's ASDF-based discovery
(`discover-plugins`) will find it by its `linacs-kde-plasma` name.

**You never call `(asdf:load-system "linacs-kde-plasma")` yourself.**
LINACS's startup discovers and loads the plugin automatically.

## Usage

```lisp
;; Tier 1 -- single INI keys
(kde-config "kdeglobals" "KDE"   "SingleClick" "true")
(kde-config "kdeglobals" "Icons" "Theme"       "Papirus")

;; ...or, for a NESTED group ([services][Alacritty.desktop], not a flat
;; [Group]) -- give the group as a literal list, outermost first:
(kde-config "kglobalshortcutsrc" ("services" "Alacritty.desktop") "New" "Meta+Return")

;; Tier 2 -- theme/color-scheme/cursor/wallpaper
(kde-apply :lookandfeel   "org.kde.breezedark.desktop")
(kde-apply :desktop-theme "breeze-dark")
(kde-apply :color-scheme  "BreezeDark")
(kde-apply :cursor        "Breeze")
(kde-apply :wallpaper     "/home/me/Pictures/wallpaper.jpg")
```

Both work exactly like any built-in DSL form (`command`, `clone`,
`stow`, ...) — no `linacs-kde-plasma:` prefix needed, no `use-package`
required in your project.

### `:kde-config` reference

| Key | Required | Notes |
|---|---|---|
| `:file` | yes | e.g. `"kdeglobals"`, `"kglobalshortcutsrc"` |
| `:group` | yes | a string, or a list of strings for a nested group |
| `:key` | yes | the INI key name |
| `:value` | yes | written as a bare positional argument to `kwriteconfig6` (see the code comment in `src/kde-plasma.lisp` for why this matters) |

**Idempotency**: reads the key back with `kreadconfig6` and only writes
if it actually differs.  **Removal**: `kwriteconfig6 ... --delete`, a
real deletion, tolerant of the key already being gone.

### `:kde-apply` reference

| `:aspect` | Tool | Checked against |
|---|---|---|
| `:lookandfeel` | `plasma-apply-lookandfeel` | `kdeglobals [KDE] LookAndFeelPackage` |
| `:desktop-theme` | `plasma-apply-desktoptheme` | `plasmarc [Theme] name` |
| `:color-scheme` | `plasma-apply-colorscheme` | `kdeglobals [KDE] ColorScheme` |
| `:cursor` | `plasma-apply-cursortheme` | `kcminputrc [Mouse] cursorTheme` |
| `:wallpaper` | `plasma-apply-wallpaperimage` | *(none — see below)* |

There is deliberately no `:icons` aspect: KDE has no
`plasma-apply-icontheme`.  Set the icon theme via `:kde-config` instead:
`(kde-config "kdeglobals" "Icons" "Theme" "Papirus")`.

`:wallpaper` has no queryable single value in Plasma 6 (it's stored
per-activity/per-screen, not as one global setting), so it honestly
reports "would change" on every run rather than fake a check — the same
principle `:command` uses when given none of `:creates`/`:unless`/
`:only-if`.

**Removal**: there's nothing sensible to "remove" for an active
theme/cursor/wallpaper (no prior value is tracked to restore), so
`:remove` is a deliberate no-op, matching the precedent LINACS's own
`src/action-types/hostname.lisp` sets for its own singleton value.

### Tier 3: panel layouts, global shortcuts as a whole file

Deliberately **not** an action type here.  KDE's own mechanism for
importing a whole panel layout (scripted layout import via `qdbus ...
evaluateScript`) has changed shape across KDE 4/Plasma 5/Plasma 6 more
than once — hardcoding it into a long-lived action type is exactly the
kind of thing that goes stale.  Compose it instead from two action types
LINACS core already has:

```lisp
(copy-file "my-panels.json" :to "~/.config/plasma-org.kde.plasma.desktop-appletsrc")
(command "kde: apply panel layout"
         :run "qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \"$(cat ~/.cache/linacs.layout.js)\""
         :depends-on ((:copy-file . "~/.config/plasma-org.kde.plasma.desktop-appletsrc")))
```

One gotcha: `evaluateScript` over D-Bus fails outright with
`"Widgets are locked"` if the panel is locked — unlock it first, or
document the precondition.

## No sudo, anywhere

Every tool this plugin wraps operates on the calling user's own
`~/.config` and their own session D-Bus bus — never system-wide state.
Nothing here ever needs, or asks for, root.

## Running tests

```sh
sbcl --eval '(asdf:test-system :linacs-kde-plasma/test)' --quit
```

Or from a REPL:

```lisp
(asdf:test-system :linacs-kde-plasma/test)
```

## Design notes for anyone writing their own plugin

- **Depend only on the exported surface.** This plugin's `defpackage` uses
  `(:use :cl :linacs.api)` — the stable, documented public API package — and
  never reaches into `:linacs.core` internals.  Depending only on the public
  API means it keeps working even if LINACS refactors its own internals.
- **Every action needs a real identity.** LINACS's action-identity
  fallback is `(type . target)` — one field.  `:kde-config`'s real
  uniqueness is three fields wide (file, group, key).  LINACS lets an
  action type supply its own identity via `register-action-type`'s
  `:identity` keyword, but this plugin instead folds all three fields
  into `:target` as one composite, readable string
  (`"kdeglobals [KDE] SingleClick"`) — the identity then reads the same
  in plans, conflict reports, and error messages.
- **Register home-level macros with `define-dsl-form`, not a manual `import`.**
  `home.lisp` is always read in `:linacs.api`'s package, so a plugin's home
  macros need to be reachable there. `define-dsl-form` does this in one
  step: it DEFMACROs `kde-config`/`kde-apply` in the plugin package,
  conflict-checks the name in `:linacs.api`, and imports it — so users
  write `(kde-config ...)` with no prefix and no `use-package`. If two
  plugins ever pick the same name, it signals `DSL-FORM-CONFLICT`
  (abort-only) rather than silently shadowing, exactly the protection the
  old hand-rolled `(import '(...) :linacs.api)` half-provided.
