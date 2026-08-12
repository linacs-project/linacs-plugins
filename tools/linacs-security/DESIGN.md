# `:security` Feature Design

## Understanding Summary

- **What**: A Linacs `:security` feature with one initial sub-feature `:security-gpg` — declarative GnuPG configuration.
- **Why**: GPG agent caching policy, cipher preferences, keyserver, and smartcard setup are repeatedly hand-configured. A declarative feature lets users express intent once.
- **Who**: Linacs users declaring their home environment.
- **Key constraints**: Must work on all Linux distributions; distro differences handled by catalogs only.
- **Non-goals**: Firewall, SSH hardening, kernel hardening, login security, auditd, umask — separate sub-features to be added later under `:security`.

## Assumptions

- GPG config files (`gpg.conf`, `gpg-agent.conf`) follow the same syntax on all distributions.
- `gpg-agent` is available on all target distributions (part of GnuPG).
- Pinentry binary paths differ by distribution but are always at a known path per distro.
- Stow mode (`gpg/` exists under the asset root) means the user fully owns the config — no extra packages or services are installed beyond the minimum.

## Decision Log

| # | Decision | Alternatives | Rationale |
|---|---|---|---|
| 1 | Sub-feature model (`:security` requires `:security-gpg`) | Flat feature, no umbrella | Establishes pattern for future sub-features (SSH, firewall, audit) |
| 2 | Plugin in `linacs-plugins/linacs-security/` | In `linacs-home/` | Reusable across any Linacs home; follows existing plugin convention |
| 3 | Stow mode when `gpg/` exists under the asset root | Always use config-lines | Users who hand-craft GPG config shouldn't fight the provider |
| 4 | Stow mode = fully hands-off | Still manage deps + services | Clean boundary: user owns files → user owns everything |
| 5 | Three separate providers (`:gpg-default`, `:gpg-hardened`, `:gpg-yubikey`) | Single parameterized provider | Clearer selection, easier testing, follows existing patterns |

## Design

### Plugin Structure

```
linacs-plugins/
  linacs-security/
    linacs-security.asd
    src/
      package.lisp
      features.lisp
      catalysts.lisp
      providers.lisp
```

### Feature Definitions

**`features.lisp`:**

```lisp
(define-feature :security
  :description "Security posture management"
  :tags (:security)
  :requires (:security-gpg))

(define-feature :security-gpg
  :description "GnuPG configuration and agent management"
  :tags (:security :crypto)
  :requires nil
  :provides (:security-gpg))
```

### Provider Behavior (common to all three)

At resolve time, every provider checks for `gpg/` under the asset root
(the project root by default; a home may lift it via `:asset-root`):

```
if gpg/ exists       →  Stow mode (package + ensure-dir + stow)
if gpg/ absent       →  Config-lines mode (package + ensure-dir + config-lines)
```

**Stow mode actions** (all three providers are identical):
- `(:action :package :target :gnupg :via :system)`
- `(:action :ensure-dir :target "~/.gnupg/" :mode #o700)`
- `(:action :stow :from "gpg" :to "~/.gnupg/")`

**Config-lines mode** — each provider defines its own set of lines:

#### `:gpg-default` — sensible baseline

`gpg.conf`:
```
keyserver hkps://keys.openpgp.org
personal-cipher-preferences AES256 AES192 AES
personal-digest-preferences SHA512 SHA384 SHA256
cert-digest-algo SHA512
keyid-format 0xlong
with-fingerprint
require-cross-certification
```

`gpg-agent.conf`:
```
default-cache-ttl 600
max-cache-ttl 7200
pinentry-program <catalog-lookup :pinentry-curses>
```

#### `:gpg-hardened` — strong algorithms, short cache

Everything `:gpg-default` has, plus overrides:
```
s2k-count 65011712
s2k-digest-algo SHA512
default-cache-ttl 60
max-cache-ttl 300
no-emit-version
no-comments
```

#### `:gpg-yubikey` — smartcard-optimized

Everything `:gpg-hardened` has, plus:
```
reader-port Yubico YubiKey
disable-ccid
```

### Catalogs

**Package names** (added to the `:packages` catalog):

```lisp
(:gnupg  (:fedora . "gnupg2")  (:ubuntu . "gnupg")
         (:arch . "gnupg")     (:debian . "gnupg"))
```

**Pinentry paths** (dedicated `:security-gpg-pinentry` catalog):

```lisp
(define-catalog :security-gpg-pinentry
  (:pinentry-curses
    (:fedora . "/usr/bin/pinentry-curses") (:ubuntu . "/usr/bin/pinentry-curses")
    (:arch . "/usr/bin/pinentry-curses")   (:debian . "/usr/bin/pinentry-curses"))
  (:pinentry-tty
    (:fedora . "/usr/bin/pinentry")        (:ubuntu . "/usr/bin/pinentry-tty")
    (:arch . "/usr/bin/pinentry-tty")      (:debian . "/usr/bin/pinentry-tty")))
```

### User-Facing Syntax

```lisp
;; Basic — auto-selects a provider
(use-feature :security)

;; Explicit provider
(use-feature :security-gpg :via :gpg-yubikey)

;; Conditional on facts
(use-feature :security-gpg
  :via (if (fact :yubikey-p) :gpg-yubikey :gpg-hardened))
```

### Error Handling

| Situation | Behavior |
|---|---|
| `gpg/` exists under the asset root but isn't valid | `probe-directory-p` check fails; falls through to config-lines |
| Package not in catalog | Falls back to keyword symbol name (standard LINACS) |
| `:gpg-yubikey` service fails | Condition with retry/skip/abort restarts |
| Multiple providers, no `:via` | Standard missing-provider condition |
| Config-lines conflict with user home-level | User-level priority wins (standard) |
