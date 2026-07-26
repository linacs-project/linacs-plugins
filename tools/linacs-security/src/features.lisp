;;;; src/features.lisp
;;;;
;;;; Feature definitions for the :security family.
;;;;
;;;; :security is the umbrella. It requires :security-gpg and
;;;; :security-firewall, which are the concrete sub-features with selectable
;;;; providers.  This pattern lets future sub-features (:security-ssh,
;;;; :security-audit, etc.) be added independently under the same umbrella.

(in-package :linacs-security-gpg)

(define-feature :security
  :description "Security posture management"
  :tags (:security)
  :provides (:security)
  :requires (:security-gpg :security-firewall))

(define-feature :security-gpg
  :description "GnuPG configuration and agent management"
  :tags (:security :crypto)
  :provides (:security-gpg)
  :requires nil)

(define-feature :security-firewall
  :description "Firewall policy management via firewalld (nftables backend)"
  :tags (:security :network)
  :provides (:security-firewall)
  :requires nil)

(define-feature :security-kernel
  :description "Kernel hardening via sysctl parameters: ASLR, dmesg/kptr restriction,
network hardening, ptrace/perf/bpf/userns control"
  :tags (:security :kernel)
  :provides (:security-kernel)
  :requires nil)
