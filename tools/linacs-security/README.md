# LINACS Security Plugin

Declarative GPG configuration for your LINACS home environment.

## Features

- **`:security`** — umbrella feature (requires `:security-gpg`)
- **`:security-gpg`** — GnuPG configuration and agent management

## Providers

| Provider | Description |
|----------|-------------|
| `:gpg-default` | Sensible defaults: standard ciphers, 10m cache, OpenPGP keyserver |
| `:gpg-hardened` | Strong s2k parameters, short 1m cache, no version/comments |
| `:gpg-yubikey` | YubiKey/smartcard: reader-port, disable-ccid, hardened settings |

## Usage

```lisp
;; Auto-select (or prompt if multiple providers exist)
(use-feature :security)

;; Explicit provider
(use-feature :security-gpg :via :gpg-hardened)

;; Conditional on facts
(use-feature :security-gpg
  :via (if (fact :yubikey-p) :gpg-yubikey :gpg-hardened))
```

## Facts

This plugin registers the following facts (auto-probed at LINACS startup):

| Fact | Type | Description |
|------|------|-------------|
| `:yubikey-p` | boolean | T when a Yubico USB device (vendor ID 0x1050) detected via sysfs |
| `:smartcard-p` | boolean | T when `gpg --card-status` reports an OpenPGP smartcard |

```lisp
;; Fact-driven provider selection
(use-feature :security-gpg
  :via (cond
         ((fact :yubikey-p)   :gpg-yubikey)
         ((fact :smartcard-p) :gpg-yubikey)
         (t                   :gpg-hardened)))
```

### Stow mode

If `files/gpg/` exists in your project root, the provider stows it onto
`~/.gnupg/` instead of managing config lines.  This lets you hand-craft
your GPG config and have it applied declaratively.

```lisp
;; Stow mode activates automatically when files/gpg/ is present
(use-feature :security-gpg)
```

## Custom Options

All config values have per-provider defaults and may be overridden via
`:custom`.  Stow mode ignores all custom options (the files are the config).

```lisp
(use-feature :security-gpg
  :via :gpg-yubikey
  :custom (:keyserver   "hkps://keys.mailvelope.com"
           :cache-ttl   300
           :pinentry    :pinentry-tty
           :package-via :toolbox))
```

### Full option reference

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `:package-via` | keyword | `:system` | Package install method (`:system`, `:toolbox`, etc.) |
| `:keyserver` | string | `"hkps://keys.openpgp.org"` | OpenPGP keyserver URL |
| `:cache-ttl` | integer | `600` (default) / `60` (hardened) | `default-cache-ttl` in seconds |
| `:max-cache-ttl` | integer | `12 * cache-ttl` | `max-cache-ttl` in seconds |
| `:pinentry` | keyword | `:pinentry-curses` | Pinentry program (`:pinentry-curses`, `:pinentry-tty`, `:pinentry-gtk`) |
| `:cipher-preference` | string | `"AES256 AES192 AES"` | `personal-cipher-preferences` |
| `:digest-preference` | string | `"SHA512 SHA384 SHA256"` | `personal-digest-preferences` |
| `:cert-digest-algo` | string | `"SHA512"` | `cert-digest-algo` |
| `:keyid-format` | string | `"0xlong"` | `keyid-format` |
| `:with-fingerprint` | boolean | `t` | Whether to include `with-fingerprint` in gpg.conf |
| `:extra-gpg-conf` | list of strings | `nil` | Additional lines appended to gpg.conf |
| `:extra-gpg-agent-conf` | list of strings | `nil` | Additional lines appended to gpg-agent.conf |
