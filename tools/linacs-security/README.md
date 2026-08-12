# LINACS Security Plugin

Declarative GPG and firewall configuration for your LINACS home environment.

## Features

- **`:security`** — umbrella (requires `:security-gpg` and `:security-firewall`)
- **`:security-gpg`** — GnuPG configuration and agent management
- **`:security-firewall`** — Firewall policy via firewalld (nftables backend)
- **`:security-kernel`** — Kernel hardening via sysctl (ASLR, network, ptrace, etc.)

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

If `gpg/` exists under the asset root (the project root by default), the
provider stows it onto `~/.gnupg/` instead of managing config lines.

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

If `firewalld/` exists under the asset root (the project root by default),
the provider stows it onto `/etc/firewalld/` instead of managing policy
programmatically. This lets you version-control complete zone XMLs.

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

## Kernel

### Kernel Provider

| Provider | Description |
|----------|-------------|
| `:linacs-hardened` | Fact-adaptive kernel hardening: 23 unconditional sysctls + 5 conditional sysctls gated on environment facts |

### Kernel Usage

```lisp
;; Place at the END of home.lisp, after all other features.
;; Kernel sysctls take effect immediately, so running them early
;; could interfere with subsequent feature setup.

(define-home my-home
  (use-feature :development)
  (use-feature :browser)
  ;; ... other features ...

  ;; Kernel hardening last:
  (use-feature :security-kernel))
```

### Custom Override

Because the provider returns actions at provider priority, any
`(sysctl ...)` form in home.lisp wins automatically during
deduplication — no extra ceremony:

```lisp
(use-feature :security-kernel)

;; Override one value the user disagrees with:
(sysctl "kernel.perf_event_paranoid" :value 2)
```

### Kernel Parameters

#### Tier 1 — Unconditional (always applied)

| Sysctl | Default | Hardened | What it protects |
|--------|---------|----------|------------------|
| `kernel.randomize_va_space` | 2 | 2 | Full ASLR — randomizes mmap base, stack, VDSO. Already 2 on most modern distros; preserved here for explicit coverage. |
| `kernel.dmesg_restrict` | 0 | 1 | Non-root users cannot read kernel ring buffer — prevents information leaks via dmesg. |
| `kernel.kptr_restrict` | 0 | 1 | Kernel pointers in `/proc` etc. are zeroed for non-root — defeats ASLR bypass via pointer leaks. |
| `kernel.core_uses_pid` | 1 | 1 | Core dump filenames include PID — debugging convenience, no security impact. Preserved for explicit coverage. |
| `fs.protected_hardlinks` | 0 | 1 | Only allow hardlinking to files the user owns — prevents TOCTOU / sticky-bit attacks. |
| `fs.protected_symlinks` | 0 | 1 | Only follow symlinks owned by the follower — prevents TOCTOU attacks in world-writable directories like `/tmp`. |
| `fs.suid_dumpable` | 0 | 0 | Setuid programs never produce core dumps — prevents sensitive memory leaks. Already 0 on most distros. |
| `net.ipv4.conf.all.rp_filter` | 1 | 1 | Strict reverse-path filtering — drops packets with source addresses that wouldn't route back through the arrival interface. |
| `net.ipv4.conf.default.rp_filter` | 1 | 1 | Same as above, but for new interfaces created later. |
| `net.ipv4.tcp_syncookies` | 1 | 1 | SYN cookie protection against SYN flood DoS attacks. Already 1 on modern kernels. |
| `net.ipv4.conf.all.accept_source_route` | 0 | 0 | Obsolete IP option — packets cannot specify reverse path. |
| `net.ipv4.conf.default.accept_source_route` | 0 | 0 | Same, for new interfaces. |
| `net.ipv4.conf.all.accept_redirects` | 1 | 0 | Ignore ICMP redirects — prevents MITM via malicious redirect. |
| `net.ipv4.conf.default.accept_redirects` | 1 | 0 | Same, for new interfaces. |
| `net.ipv4.conf.all.secure_redirects` | 1 | 0 | "Secure" ICMP redirects come only from gateways listed in the default route — still disabled here because the gateway could be compromised. |
| `net.ipv4.conf.default.secure_redirects` | 1 | 0 | Same, for new interfaces. |
| `net.ipv4.conf.all.log_martians` | 0 | 1 | Log packets with impossible source addresses — aids intrusion detection. |
| `net.ipv4.conf.default.log_martians` | 0 | 1 | Same, for new interfaces. |
| `net.ipv4.icmp_echo_ignore_broadcasts` | 1 | 1 | Ignore ICMP echo requests to broadcast/multicast addresses — prevents Smurf DoS. Already 1 on modern distros. |
| `net.ipv4.icmp_ignore_bogus_error_responses` | 1 | 1 | Ignore ICMP errors with invalid timestamps or references. |
| `net.ipv6.conf.all.accept_redirects` | 1 | 0 | Same MITM protection as IPv4 redirects, for IPv6. |
| `net.ipv6.conf.default.accept_redirects` | 1 | 0 | Same, for new interfaces. |
| `net.ipv4.tcp_rfc1337` | 0 | 1 | Prevent TCP time-wait assassination — protects long-lived connections from a class of Reset attacks. |

#### Tier 2 — Conditional (fact-adaptive)

| Sysctl | Default | Hardened | Gates | What it protects | Trade-off |
|--------|---------|----------|-------|------------------|-----------|
| `net.ipv4.conf.all.send_redirects` | 1 | 0 | `:is-router`, `:has-docker`, `:has-podman` | Stop sending ICMP redirects — prevents network recon / MITM via redirected routes. | Routers, Docker, and Podman need to send redirects for their forwarding to work correctly. |
| `net.ipv4.conf.default.send_redirects` | 1 | 0 | Same | Same, for new interfaces. | |
| `kernel.yama.ptrace_scope` | 1 | 2 | `:container-p` | Only processes with `CAP_SYS_PTRACE` may ptrace non-child processes — prevents credential/secret theft from background processes (e.g. SSH agent). | Level 2 breaks `strace -p` and `gdb --pid` for non-root. Use `sudo strace -p` instead. Cannot be changed from inside a container. |
| `kernel.perf_event_paranoid` | 2 | 3 | `:container-p` | Block unprivileged access to performance counters — prevents side-channel attacks (like Spectre-variant leaks via perf). | Level 3 disables `perf` for unprivileged users. Use `sudo perf` instead. Cannot be changed from inside a container. |
| `kernel.unprivileged_bpf_disabled` | 0 | 1 | `:container-p` | Block unprivileged BPF program loading — prevents kernel exploits via unprivileged eBPF (e.g. `BPF_PROG_TYPE_TRACING` based attacks). | Breaks `bpftrace` as non-root and some eBPF-based diagnostic tools. Docker does not need unprivileged BPF. Cannot be changed from inside a container. |
| `kernel.unprivileged_userns_clone` | 0 | 0 | `:has-flatpak`, `:has-docker`, `:has-podman`, `:has-chrome`, `:has-chromium` | Disable unprivileged user namespace creation — prevents a large class of privilege-escalation exploits that use nested namespaces (most kernel privilege-escalation bugs in recent years require user namespaces). | Flatpak, Docker (rootless), Podman (rootless), and Chrome/Chromium sandboxing all require unprivileged user namespaces to function. Set to 0 only on machines with no such tools. |

---

## Facts

This plugin registers the following facts (auto-probed at LINACS startup):

| Fact | Type | Description |
|------|------|-------------|
| `:yubikey-p` | boolean | T when a Yubico USB device (vendor ID 0x1050) detected via sysfs |
| `:smartcard-p` | boolean | T when `gpg --card-status` reports an OpenPGP smartcard |
| `:is-router` | boolean | T when `net.ipv4.ip_forward` is 1 (the machine forwards packets) |
| `:has-flatpak` | boolean | T when the `flatpak` binary is in PATH |
| `:has-docker` | boolean | T when the `docker` binary is in PATH |
| `:has-podman` | boolean | T when the `podman` binary is in PATH |
| `:has-chrome` | boolean | T when `google-chrome` or `google-chrome-stable` binary is in PATH |
| `:has-chromium` | boolean | T when `chromium` or `chromium-browser` binary is in PATH |
