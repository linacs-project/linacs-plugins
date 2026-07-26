;;;; src/catalogs.lisp
;;;;
;;;; Catalog entries for the :security-family features.  Package names and
;;;; binary paths differ by distribution and are encoded in dedicated
;;;; catalogs so the providers stay distro-agnostic.

(in-package :linacs-security-gpg)

;; ---------------------------------------------------------------------------
;; GPG catalogs
;; ---------------------------------------------------------------------------

(define-catalog :gpg-pinentry
  (:pinentry-curses
    (:fedora . "/usr/bin/pinentry-curses")
    (:ubuntu . "/usr/bin/pinentry-curses")
    (:arch . "/usr/bin/pinentry-curses")
    (:debian . "/usr/bin/pinentry-curses"))
  (:pinentry-tty
    (:fedora . "/usr/bin/pinentry")
    (:ubuntu . "/usr/bin/pinentry-tty")
    (:arch . "/usr/bin/pinentry-tty")
    (:debian . "/usr/bin/pinentry-tty")))

(register-catalog :packages :gnupg
  '((:fedora . "gnupg2")
    (:ubuntu . "gnupg")
    (:arch . "gnupg")
    (:debian . "gnupg")))

;; ---------------------------------------------------------------------------
;; Firewall catalogs
;; ---------------------------------------------------------------------------

(register-catalog :packages :firewalld
  '((:fedora . "firewalld")
    (:ubuntu . "firewalld")
    (:arch . "firewalld")
    (:debian . "firewalld")))
