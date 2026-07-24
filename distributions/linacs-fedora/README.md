# LINACS Fedora Distribution Plugin

This is a LINACS distribution plugin that provides Fedora-specific package
installation methods as `:via` handlers for the standard `:package` action:

- **`:toolbox`** — Install packages in a containerised environment
  (toolbox / podman) with wrapper scripts in `~/.local/bin/`
- **`:rpm-ostree`** — Layer packages on immutable Fedora Atomic Desktops
  (requires a reboot)

## How it works

The plugin ships as an ASDF system (`linacs-fedora`).  LINACS discovers it
automatically at startup (the system's name matches the `linacs-*` convention
in `discover-plugins`).  Once loaded it registers three facts and two `:via`
handlers:

| Fact | Meaning |
|------|---------|
| `:rpm-ostree-p` | `rpm-ostree` is installed on Fedora (atomic or standard) |
| `:toolbox-p` | `toolbox` or `podman` is on `PATH` |
| `:flatpak-p` | `flatpak` is on `PATH` |

| `:via` option | handler | Purpose |
|---------------|---------|---------|
| `:toolbox` | `execute-toolbox-package` | Install a package inside a toolbox container |
| `:rpm-ostree` | `execute-rpm-ostree-package` | Layer a package via `rpm-ostree` (Atomic only) |

## Usage

### Toolbox (containerised packages)

The `:toolbox` handler installs packages inside a dedicated toolbox container
and creates a small shell wrapper in `~/.local/bin/` so the tool is directly
accessible from your host.

```lisp
;; Use the default 'linacs' container
(package :rg :via :toolbox)
(package :fd-find :via :toolbox)

;; Custom container name
(package :terraform :via :toolbox :container-name "dev")
(package :kubectl  :via :toolbox :container-name "dev")

;; Custom wrapper name (overrides the default, which is the target keyword)
(package :ripgrep :via :toolbox :as "rg")
```

The container is created automatically on first use.  If it already exists
it is reused.

**Wrapper scripts** live in `~/.local/bin/` and look like this:

```sh
#!/bin/sh
exec toolbox run --container linacs rg "$@"
```

If you prefer to run commands inside the container manually:

```sh
toolbox run --container linacs <command> [args ...]
```

**Removal:**

```lisp
(package :ripgrep :via :toolbox :disabled t)
```

This removes the package from the container and deletes the wrapper script.

---

### RPM-OSTree (immutable filesystem layering)

```lisp
(package :docker :via :rpm-ostree)
(package :podman :via :rpm-ostree)
```

**Important:**

- Packages layered via `rpm-ostree` **require a reboot** before they become
  available.  LINACS prints a clear warning but does not enforce the reboot.
- Prefer `toolbox` or `flatpak` for most software -- `rpm-ostree` is intended
  for system-level packages (drivers, `libvirt`, containers) that need to be
  on the host.

**Removal:**

```lisp
(package :docker :via :rpm-ostree :disabled t)
```

---

### Detecting availability in your home definition

```lisp
(define-home my-home
  ;; CLI tools: use toolbox when available
  (when (fact :toolbox-p)
    (package :rg :via :toolbox)
    (package :jq :via :toolbox))
  ;; System packages: use rpm-ostree only on Atomic
  (when (fact :rpm-ostree-p)
    (package :docker :via :rpm-ostree))
  ;; GUI apps: flatpak is primary
  (package "org.videolan.VLC" :via :flatpak))
```

---

### Comparison with other methods

| Method | Use case | Reboot? | Notes |
|--------|----------|---------|-------|
| **`:via :toolbox`** | CLI tools, development | No | Creates container, wrapper scripts in `~/.local/bin/`; package name resolved through the `:packages` catalog |
| **`:via :rpm-ostree`** | System-level packages | Yes | Fedora Atomic only, uses immutable filesystem; catalog-resolved |
| **`:via :flatpak`** | GUI applications | No | Best for GUI apps -- configured in `files/etc/` |
| **`:via :system` (dnf)** | Standard Fedora | No | For standard (non-Atomic) Fedora systems |

---

### Best practices

1. **Prefer `:toolbox` for CLI tools** -- it is simple, needs no reboot, and
   keeps the host clean.
2. **Use `:flatpak` for GUI apps** -- this is the primary application story
   on Fedora Atomic.
3. **Reserve `:rpm-ostree` for things that genuinely need to live on the
   host** -- drivers, container engines, `libvirtd`.
4. **Reboot after `rpm-ostree` changes** -- LINACS warns you, but only you
   can actually reboot.
5. **Custom container names with `:container-name`** -- use a separate
   container per toolchain (e.g. `"dev"`, `"ops"`, `"data"`).

---

### Tips

- **Wrapper script name**: if the binary inside the package has a different
  name than the package itself (e.g. `ripgrep` -> `rg`, `fd-find` -> `fd`),
  pass `:as "actual-binary-name"`.
- **Host `PATH`**: make sure `~/.local/bin/` is on your `PATH`.  Most modern
  shells add it automatically; if not, add `export PATH="$HOME/.local/bin:$PATH"`
  to your shell config.
- **Multiple containers**: each named container is independent -- packages
  installed in one are not visible from another.

---

## Requirements

- Fedora Linux >= 36
- `toolbox` or `podman` (pre-installed on Fedora Atomic Desktops)
- `rpm-ostree` (pre-installed on Fedora Atomic Desktops)

## What is NOT in this plugin

- **Flatpak support** is already part of LINACS core (`:via :flatpak`).
- **Automatic toolbox / podman fallback** -- the user must explicitly choose
  the method by using `:via :toolbox` or `:via :rpm-ostree` in their home
  definition.
- **Container cleanup** -- containers are created once and reused; no
  automatic removal.

## Troubleshooting

**Container creation fails:**
```
Error: toolbox create failed
```
Check that `toolbox` is installed and that you have permission to run
containers:
```sh
toolbox --version
podman --version
```

**Package not found inside container:**
```
Error: dnf install inside the toolbox container failed
```
The package may not be available in the default Fedora repos.  Verify:
```sh
toolbox run --container linacs dnf search <name>
```

**rpm-ostree operation fails:**
```
Error: command exited with status ...
```
Ensure `rpm-ostree` is installed.  On Fedora Atomic you may need to be in
the `wheel` group to layer packages:
```sh
sudo rpm-ostree status
```

**Wrapper script not created:**
Create `~/.local/bin/` manually if it does not exist, or check the directory
permissions.

---

## See also

- [LINACS core](../../linacs/README.md)
- [Fedora Atomic Desktops](https://docs.fedoraproject.org/en-US/atomic-desktops/)
- [Toolbox](https://docs.fedoraproject.org/en-US/atomic-desktops/toolbox/)
- [RPM-OSTree](https://coreos.github.io/rpm-ostree/)
