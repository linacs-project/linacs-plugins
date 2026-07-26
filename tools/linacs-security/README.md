# LINACS Security Plugin

Declarative GPG and firewall configuration for your LINACS home environment.

## Features

- **`:security`** — umbrella (requires `:security-gpg` and `:security-firewall`)
- **`:security-gpg`** — GnuPG configuration and agent management
- **`:security-firewall`** — Firewall policy via firewalld (nftables backend)

## GPG

### GPG Providers

| Provider | Description |
|----------|-------------|
| `:gpg-default` | Sensible defaults: standard ciphers, 10m cache, OpenPGP keyserver |
| `:gpg-hardened` | Strong s2k parameters, short 1m cache, no version/comments |
| `:gpg-yubikey` | YubiKey/smartcard: reader-port, disable-ccid, hardened settings |

### GPG Usage

```lisp
;; Explicit provider
(use-feature :security-gpg :via :gpg-hardened)

;; Conditional on facts
(use-feature :security-gpg
  :via (if (fact :yubikey-p) :gpg-yubikey :gpg-hardened))
```

### GPG Stow mode

If `files/gpg/` exists in your project root, the provider stows it onto
`~/.gnupg/` instead of managing config lines.

### GPG Custom Options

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

---

## Firewall

### Firewall Providers

| Provider | Zone | Services | Description |
|----------|------|----------|-------------|
| `:firewall-home` | `home` | ssh, dhcpv6-client, mdns, samba-client | Workstation on trusted LAN |
| `:firewall-public` | `public` | ssh | Restrictive, public/untrusted network |
| `:firewall-server` | `public` | ssh, http, https | Minimal server profile |

### Firewall Usage

```lisp
;; Umbrella enables both GPG + firewall
(use-feature :security)

;; Or just firewall with explicit provider
(use-feature :security-firewall :via :firewall-home)

;; Conditional on environment
(use-feature :security-firewall
  :via (if (fact :laptop-p) :firewall-public :firewall-home))
```

### Firewall Stow mode

If `files/firewalld/` exists in your project root, the provider stows it
onto `/etc/firewalld/` instead of managing policy programmatically. This
lets you version-control complete zone XMLs.

### Firewall Custom Options

```lisp
(use-feature :security-firewall
  :via :firewall-home
  :custom (:zone           "FedoraWorkstation"
           :extra-services  (:https)
           :remove-services (:samba-client)
           :package-via    :toolbox))
```

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `:package-via` | keyword | `:system` | Package install method (`:system`, `:toolbox`) |
| `:zone` | string | *per-provider* | Override the target firewalld zone name |
| `:extra-services` | list of keywords | `nil` | Additional services to allow in the zone |
| `:remove-services` | list of keywords | `nil` | Default services to exclude from the zone |

### Port Rules (Separate from Policy)

For individual port-level rules beyond the provider's service policy,
use the built-in `:firewall` action type directly in your home definition:

```lisp
(define-home my-home
  ;; Provider sets zone and services
  (use-feature :security-firewall :via :firewall-home)

  ;; Additional port rules compose freely
  (:action :firewall :target "8080" :protocol "tcp" :allow t)
  (:action :firewall :target "9090" :protocol "tcp" :allow nil))
```

---

## Facts

This plugin registers the following facts (auto-probed at LINACS startup):

| Fact | Type | Description |
|------|------|-------------|
| `:yubikey-p` | boolean | T when a Yubico USB device (vendor ID 0x1050) detected via sysfs |
| `:smartcard-p` | boolean | T when `gpg --card-status` reports an OpenPGP smartcard |
