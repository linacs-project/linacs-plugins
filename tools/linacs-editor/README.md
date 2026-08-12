# linacs-editor

Declarative text editor configuration for your LINACS home environment.
Provides the `:editor` feature with two providers — `:emacs` and `:neovim` —
each supporting three configuration modes.

## Providers

| Provider | Description |
|----------|-------------|
| `:emacs` | GNU Emacs — clone git repo, stow `emacs/`, or generate starter init.el |
| `:neovim` | Neovim — clone git repo, stow `nvim/`, or generate starter init.lua |

## Configuration modes

Each provider selects one of three modes automatically, in this priority:

1. **Clone** — if `:custom (:url "...")` is set, the provider clones the git
   repository to `~/.emacs.d/` or `~/.config/nvim/` using the built-in
   `:clone` action type. The `:clone` executor checks the actual `origin`
   remote on repeat runs and refuses to overwrite a repo that points
   somewhere else.
2. **Stow** — if `emacs/` or `nvim/` exists under the asset root (the
   project root by default), the provider stows it to `~` using the built-in
   `:stow` action type. The directory should contain a full `.emacs.d/` or
   `.config/nvim/` tree.
3. **Generate** — otherwise, the provider generates a starter config:
   `~/.emacs.d/early-init.el` and `init.el` for Emacs (use-package
   bootstrap, UI defaults, MELPA), or `~/.config/nvim/init.lua` for Neovim
   (lazy.nvim bootstrap, sensible defaults).

## Usage

```lisp
(define-home my-home
  ;; Emacs with default provider (auto-selects mode)
  (use-feature :editor)

  ;; Emacs explicit — same as above (only one provider is default)
  (use-feature :editor :via :emacs)

  ;; Neovim
  (use-feature :editor :via :neovim)

  ;; Clone from git repo (always wins over stow/generate)
  (use-feature :editor
    :via :emacs
    :custom (:url "https://github.com/user/emacs.d.git"))

  ;; Neovim with custom repo
  (use-feature :editor
    :via :neovim
    :custom (:url "https://github.com/user/nvim-config.git"))

  ;; Conditional on facts
  (use-feature :editor
    :via (if (fact :laptop-p) :neovim :emacs)))
```

## Environment

Both providers set `EDITOR`, `VISUAL`, `PAGER`, and `SUDO_EDITOR` via
`~/.config/environment.d/20-editor.conf` (systemd user-environment drop-in):

| Provider | EDITOR | VISUAL | PAGER | SUDO_EDITOR |
|----------|--------|--------|-------|-------------|
| `:emacs` | `emacs -nw` | `emacs` / `emacs -nw` | `less -R` | `emacs -nw` |
| `:neovim` | `nvim` | `nvim` | `less -R` | `nvim` |

See `linacs-home/features/editor.lisp` header for caveats about
environment.d vs. interactive shell inheritance.

## Catalogs

This plugin registers the `:neovim` catalog entry. The existing
`:emacs`, `:emacs-gtk`, and `:emacs-pgtk` entries remain in the
home project's own `catalogs/packages.lisp`.

## Facts

This plugin does not register new facts. It uses existing core facts
(`:os`, `:display-server`) for package selection on Fedora.

## Files

```
linacs-editor/src/
├── package.lisp             # exports
├── features.lisp            # define-feature :editor
├── catalogs.lisp            # :neovim package entry
├── helpers.lisp             # config-action selection, env-var helper
├── templates-emacs.lisp     # render-early-init-el, render-init-el
├── templates-neovim.lisp    # render-neovim-init-lua
├── providers-emacs.lisp     # :emacs provider
├── providers-neovim.lisp    # :neovim provider
└── hooks.lisp               # after-resolve audit logging
```

## Design notes

- **No new action types.** All configuration modes (`:clone`, `:stow`,
  `:copy-file`, `:config-lines`) use built-in LINACS action types.
- **`:content` on `:copy-file`.** The generated config files use the
  `:content` key added in `linacs-core/src/action-types/copy-file.lisp`,
  which passes inline string content directly rather than reading from
  an asset-root path — see that file's header for details.
- **Provider priority.** `:emacs` is marked `:default t`. `:neovim` is
  explicitly selected with `:via :neovim`. To make neovim the default,
  remove the `:default t` from `:emacs` and add it to `:neovim` in your
  local copy of this plugin.
