;;;; src/features.lisp
;;;;
;;;; Feature definitions for the :security family.
;;;;
;;;; :security is the umbrella. It requires :security-gpg, which is the
;;;; concrete sub-feature with selectable providers.  This pattern lets
;;;; future sub-features (:security-ssh, :security-firewall, etc.) be added
;;;; independently under the same umbrella.

(in-package :linacs-security-gpg)

(define-feature :security
  :description "Security posture management"
  :tags (:security)
  :provides (:security)
  :requires (:security-gpg))

(define-feature :security-gpg
  :description "GnuPG configuration and agent management"
  :tags (:security :crypto)
  :provides (:security-gpg)
  :requires nil)
