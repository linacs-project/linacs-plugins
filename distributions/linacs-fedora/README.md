# LINACS Fedora Distribution Plugin

This is a LINACS distribution plugin that provides a Fedora-specific `:via`
handler for the standard `:package` action:

- **`:rpm-ostree`** — Layer packages on immutable Fedora Atomic Desktops
  (requires a reboot)

## How it works

The plugin ships as an ASDF system (`linacs-fedora`).  LINACS discovers it
automatically at startup (the system's name matches the `linacs-*` convention
in `discover-plugins`).  Once loaded it registers one fact and one `:via`
handler:

| Fact | Meaning |
|------|---------|
| `:rpm-ostree-p` | `rpm-ostree` is installed on Fedora (atomic or standard) |

| `:via` option | handler | Purpose |
|---------------|---------|---------|
| `:rpm-ostree` | `execute-rpm-ostree-package` | Layer a package via `rpm-ostree` (Atomic only) |

### Facts moved to core (available without this plugin)

The following facts were historically probed by this plugin but are now
built into the LINACS core:

| Fact | Meaning |
|------|---------|
| `:toolbox-p` | `toolbox` or `podman` is on `PATH` |
| `:flatpak-p` | `flatpak` is on `PATH` |
| `:podman-p` | `podman` is on `PATH` |
| `:appimage-p` | `fusermount` is on `PATH` (FUSE available) |
| `:in-toolbox-p` | `$TOOLBOX_PATH` is set (running inside a toolbox container) |

The corresponding `:via` handlers (`:toolbox`, `:podman`, `:appimage`,
`:flatpak`) are also built into core — you do not need this plugin to
use any of them.

## Usage

### RPM-OSTree (immutable filesystem layering)

```lisp
(package :docker :via :rpm-ostree)
(package :podman :via :rpm-ostree)
```

**Important:**

- Packages layered via `rpm-ostree` **require a reboot** before they become
  available.  LINACS prints a clear warning but does not enforce the reboot.
- Prefer `toolbox` or `flatpak` (both available from core without any
  plugin) for most software — `rpm-ostree` is intended for system-level
  packages (drivers, `libvirt`, containers) that need to be on the host.

**Removal:**

```lisp
(package :docker :via :rpm-ostree :disabled t)
```

---

### Detecting availability in your home definition

```lisp
(define-home my-home
  ;; CLI tools: use toolbox when available (core fact, no plugin needed)
  (when (fact :toolbox-p)
    (package :rg :via :toolbox)
    (package :jq :via :toolbox))
  ;; System packages: use rpm-ostree only on Atomic  (requires this plugin)
  (when (fact :rpm-ostree-p)
    (package :docker :via :rpm-ostree))
  ;; GUI apps: flatpak is primary (core via, no plugin needed)
  (package "org.videolan.VLC" :via :flatpak))
```

---

### Comparison with other methods

| Method | Use case | Reboot? | Where it lives |
|--------|----------|---------|----------------|
| **`:via :toolbox`** | CLI tools, development | No | Core — no plugin needed |
| **`:via :rpm-ostree`** | System-level packages | Yes | This plugin |
| **`:via :flatpak`** | GUI applications | No | Core — no plugin needed |
| **`:via :system` (dnf)** | Standard Fedora | No | Core — no plugin needed |

---

### Best practices

1. **Prefer `:toolbox` for CLI tools** (core) — it is simple, needs no reboot,
   and keeps the host clean.
2. **Use `:flatpak` for GUI apps** (core) — this is the primary application
   story on Fedora Atomic.
3. **Reserve `:rpm-ostree` for things that genuinely need to live on the
   host** — drivers, container engines, `libvirtd`.
4. **Reboot after `rpm-ostree` changes** — LINACS warns you, but only you
   can actually reboot.

---

## Requirements

- Fedora Linux >= 36 (Atomic edition for `rpm-ostree`)
- `rpm-ostree` (pre-installed on Fedora Atomic Desktops)

## What is NOT in this plugin

- **Toolbox/Podman/Flatpak/AppImage support** — all built into LINACS core.
  You don't need this plugin for any of them.
- **Container cleanup** — containers are created once and reused; no
  automatic removal.

## Troubleshooting

**rpm-ostree operation fails:**
```
Error: command exited with status ...
```
Ensure `rpm-ostree` is installed.  On Fedora Atomic you may need to be in
the `wheel` group to layer packages:
```sh
sudo rpm-ostree status
```

<!-- Note: toolbox-related troubleshooting moved to
     linacs/docs/user-manual.md §5.7 (the toolbox/podman via handler section). -->

---

## See also

- [LINACS core](../../linacs/README.md)
- [Fedora Atomic Desktops](https://docs.fedoraproject.org/en-US/atomic-desktops/)
- [RPM-OSTree](https://coreos.github.io/rpm-ostree/)
