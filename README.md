# linacs-plugins

Official plugin collection for LINACS — the Lisp
Declarative Linux home environment.

Each plugin lives in a `linacs-*` ASDF system that LINACS discovers and loads
automatically, adding new action types, fact probers, providers, catalogs,
and pipeline hooks to the core system.

## What's here

```
linacs-plugins/
├── desktops/
│   └── linacs-kde-plasma/    KDE Plasma configuration (:kde-config, :kde-apply actions)
├── distributions/
│   └── linacs-fedora/        Fedora-specific :via handlers (:toolbox, :rpm-ostree)
└── tools/
    └── linacs-security/      Security posture: GPG, firewall, kernel hardening
```

| Plugin | Category | What it adds |
|--------|----------|-------------|
| `linacs-kde-plasma` | Desktop | `:kde-config` and `:kde-apply` action types for KDE Plasma INI keys, themes, and wallpapers |
| `linacs-fedora` | Distribution | `:via :toolbox` (containerised CLI tools) and `:via :rpm-ostree` (Atomic layering) handlers for `:package` |
| `linacs-security` | Security | `:security` feature umbrella with GPG, firewall (firewalld), and kernel hardening (sysctl) sub-features |

## Using a plugin

No explicit loading required. Install one of:

```sh
# As a git submodule under your home project:
git submodule add https://github.com/linacs-project/linacs-plugins.git
ln -s linacs-plugins/tools/linacs-security ~/linacs-home/plugins/

# Or symlink a single plugin:
ln -s /path/to/linacs-kde-plasma ~/linacs-home/plugins/linacs-kde-plasma

# Or via Quicklisp (future):
ql:quickload "linacs-kde-plasma"
```

LINACS discovers plugins in two ways at startup:

1. **Project-local** — scans `plugins/*/*.asd` under your home project root
   for systems matching `linacs-*`.
2. **ASDF system** — queries ASDF's source registry for all registered
   systems matching `linacs-*`.

Once loaded, every registration the plugin performs — new fact probers,
providers, action types, DSL macros — is available in your `home.lisp`
immediately, no prefix, no `use-package`. The security plugin's
`(use-feature :security-kernel)`, the Fedora plugin's
`(package :rg :via :toolbox)`, the KDE plugin's `(kde-config ...)` — all
just work.

## Writing a plugin

A plugin is an ordinary ASDF system whose name starts with `linacs-`.
At load time, it registers components with LINACS's global registries:

```lisp
;; Register a new action type
(register-action-type :my-action #'my-action-executor
  :description "Does a custom thing")

;; Register a new fact prober
(register-fact-prober :my-fact #'probe-my-fact "my-plugin"
  :type 'boolean
  :doc "T when something is detected")

;; Register a provider for an existing or new feature
(define-provider :my-provider :for :some-feature
  (lambda (facts) (list '(:action :package :target :something))))

;; Register a pipeline hook
(register-pipeline-hook :after-resolve #'my-hook)

;; Declare that your new action type's executor needs sudo
(register-sudo-requiring-action-type :my-privileged-action)

;; Declare a :via that never needs sudo
(register-non-privileged-package-via '(:via :pip))
```

Key conventions (see the KDE Plasma plugin's README for a detailed treatment):

- **Depend only on LINACS's exported surface.** Import only the symbols you
  need from `:linacs.api`. The public API is stable across LINACS versions.
- **Give every action a real identity.** LINACS deduplicates by identity.
  The default is `(type . target)` — one field.  If your action type's
  uniqueness spans multiple fields, supply an `:identity` function to
  `register-action-type` (or, if you prefer a human-readable identity,
  fold them into the `:target` as a composite string).
- **Register home-level DSL macros with `define-dsl-form`.**
  Project files (`home.lisp`, `features/`, `providers/`, ...) are read in the
  `:linacs.api` package. Define a macro a user should write as `(kde-config ...)`
  (not `(kde:kde-config ...)`) with `define-dsl-form` — it DEFMACROs the form
  in your plugin package and registers it into `:linacs.api` in one step,
  conflict-checking the name first:

  ```lisp
  (define-dsl-form kde-config (file group key value &rest opts)
    ...)
  ```

  If the name is already registered (a core form like `file`, or another
  plugin's macro), `define-dsl-form` signals `dsl-form-conflict` (abort-only,
  no silent winner) before anything is redefined — the same no-clobber rule
  as fact probers. For the common `(target &rest opts)` action-macro shape,
  `define-action-macro` registers the same way. The old hand-rolled
  `(import '(...) :linacs.api)` pattern is no longer needed; the KDE plugin
  migrated to `define-dsl-form`. See also `linacs list` — registered DSL
  forms are listed there alongside features, providers, catalogs, and action
  types.

## Design principles

- **Plugins are peers, not second-class citizens.** A plugin's action types,
  fact probers, and providers obey the same conflict rules as core — two
  plugins cannot silently clobber each other's `:my-fact` prober.
- **No plugin modifies core.** New capabilities are registered, not patched.
  There is no advice, no `defmethod` on core generics, no monkey-patching.
- **Auto-discovery means zero config.** Drop a `.lisp` file or an ASDF system
  in the right place; LINACS picks it up on the next invocation. No hand-
  written `load` lists, no index files.
- **Every plugin ships an example `home.lisp` snippet** so users can see
  the intended usage at a glance — check each plugin's `examples/` directory.

## License

MIT — see `LICENSE` in the repository root.
