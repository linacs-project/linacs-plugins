;;; src/providers-kernel.lisp
;;;
;;; Kernel hardening provider for the :security-kernel feature.
;;;
;;; Single provider :linacs-hardened that returns :sysctl actions in two
;;; tiers:
;;;
;;;   Tier 1 (unconditional) — 23 sysctls safe for any environment
;;;   Tier 2 (fact-adaptive) — 5 sysctls gated on facts like :has-docker,
;;;          :has-flatpak, :container-p, :is-router
;;;
;;; The provider intentionally does NOT set :priority :user on its actions,
;;; staying at provider-level so that any user-level (sysctl ...) form in
;;; home.lisp wins during deduplication — no special override ceremony
;;; needed.
;;;
;;; Usage:
;;;   (use-feature :security-kernel)
;;;
;;; Custom overrides (in home.lisp, after use-feature):
;;;   (sysctl "kernel.perf_event_paranoid" :value 2)
;;;
;;; IMPORTANT: Place (use-feature :security-kernel) at the end of your
;;; home.lisp.  Kernel sysctls take effect immediately via sysctl -w, and
;;; some (like ptrace_scope or bpf_jit_harden) could interfere with
;;; features resolved later in declaration order.

(in-package :linacs-security-gpg)

(defun sysctl-action (key value)
  (list :action :sysctl :target key :value value))

;;; ---------------------------------------------------------------------------
;;; Tier 1  —  Unconditional sysctls (safe everywhere)
;;; ---------------------------------------------------------------------------

(defun tier-1-sysctls ()
  "Return the unconditional sysctl actions.  These are safe on bare metal,
in containers, on routers, and alongside Docker/Flatpak/Chrome."
  (list
   ;; ASLR — full randomization
   (sysctl-action "kernel.randomize_va_space" 2)

   ;; Restrict kernel log: non-root cannot read dmesg
   (sysctl-action "kernel.dmesg_restrict" 1)

   ;; Restrict kernel pointers in /proc etc. — non-root sees 0
   (sysctl-action "kernel.kptr_restrict" 1)

   ;; Core dumps include PID in filename (easier to track)
   (sysctl-action "kernel.core_uses_pid" 1)

   ;; Prevent hardlink/symlink TOCTOU races in world-writable dirs
   (sysctl-action "fs.protected_hardlinks" 1)
   (sysctl-action "fs.protected_symlinks" 1)

   ;; Never dump core for setuid programs
   (sysctl-action "fs.suid_dumpable" 0)

   ;; Reverse-path filtering — strict mode prevents IP spoofing
   (sysctl-action "net.ipv4.conf.all.rp_filter" 1)
   (sysctl-action "net.ipv4.conf.default.rp_filter" 1)

   ;; SYN flood protection
   (sysctl-action "net.ipv4.tcp_syncookies" 1)

   ;; Disable source-route packets (obsolete, security risk)
   (sysctl-action "net.ipv4.conf.all.accept_source_route" 0)
   (sysctl-action "net.ipv4.conf.default.accept_source_route" 0)

   ;; Disable ICMP redirect acceptance (IPv4)
   (sysctl-action "net.ipv4.conf.all.accept_redirects" 0)
   (sysctl-action "net.ipv4.conf.default.accept_redirects" 0)
   (sysctl-action "net.ipv4.conf.all.secure_redirects" 0)
   (sysctl-action "net.ipv4.conf.default.secure_redirects" 0)

   ;; Disable ICMP redirect acceptance (IPv6)
   (sysctl-action "net.ipv6.conf.all.accept_redirects" 0)
   (sysctl-action "net.ipv6.conf.default.accept_redirects" 0)

   ;; Log martian packets (impossible/bogus source addresses)
   (sysctl-action "net.ipv4.conf.all.log_martians" 1)
   (sysctl-action "net.ipv4.conf.default.log_martians" 1)

   ;; Ignore ICMP echo broadcasts (smurf DoS protection)
   (sysctl-action "net.ipv4.icmp_echo_ignore_broadcasts" 1)

   ;; Ignore bogus ICMP error responses
   (sysctl-action "net.ipv4.icmp_ignore_bogus_error_responses" 1)

   ;; TCP RFC 1337 — protect against time-wait assassination
   (sysctl-action "net.ipv4.tcp_rfc1337" 1)))

;;; ---------------------------------------------------------------------------
;;; Tier 2  —  Conditional sysctls (adapted to environment facts)
;;; ---------------------------------------------------------------------------

(defun tier-2-sysctls (facts)
  "Return conditional sysctl actions based on environment FACTS.
Each sysctl is included only when its preconditions are not met."
  (let ((result nil))
    ;; send_redirects: ICMP redirects for outgoing interfaces.
    ;; Routers and container hosts need to send redirects.
    (unless (or (getf facts :is-router)
                (getf facts :has-docker)
                (getf facts :has-podman))
      (push (sysctl-action "net.ipv4.conf.all.send_redirects" 0) result)
      (push (sysctl-action "net.ipv4.conf.default.send_redirects" 0) result))

    ;; ptrace_scope: restrict ptrace to CAP_SYS_PTRACE.
    ;; Containers inherit this from the host — we cannot change it
    ;; from inside, and the host already controls it.
    (unless (getf facts :container-p)
      (push (sysctl-action "kernel.yama.ptrace_scope" 2) result))

    ;; perf_event_paranoid: disallow unprivileged perf.
    ;; Same container argument as ptrace_scope.
    (unless (getf facts :container-p)
      (push (sysctl-action "kernel.perf_event_paranoid" 3) result))

    ;; unprivileged_bpf_disabled: block unprivileged BPF.
    ;; Same container argument as above.
    (unless (getf facts :container-p)
      (push (sysctl-action "kernel.unprivileged_bpf_disabled" 1) result))

    ;; unprivileged_userns_clone: disable unprivileged user namespaces.
    ;; Skip when any sandbox/container runtime is installed that
    ;; depends on them.
    (unless (or (getf facts :has-flatpak)
                (getf facts :has-docker)
                (getf facts :has-podman)
                (getf facts :has-chrome)
                (getf facts :has-chromium))
      (push (sysctl-action "kernel.unprivileged_userns_clone" 0) result))

    (nreverse result)))

;;; ---------------------------------------------------------------------------
;;; Provider
;;; ---------------------------------------------------------------------------

(define-provider :linacs-hardened :for :security-kernel
  :default t
  :description "Fact-adaptive kernel hardening: 23 unconditional sysctls
(ASLR, dmesg/kptr, hardlink/symlink, core dumps, network IPv4+6) plus 5
conditional sysctls gated on :container-p, :is-router, :has-docker,
:has-flatpak, :has-chrome, :has-chromium"

  (lambda (facts)
    (append (tier-1-sysctls)
            (tier-2-sysctls facts))))
