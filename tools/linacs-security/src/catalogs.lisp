;;;; src/catalogs.lisp
;;;;
;;;; Catalog entries for the :security-gpg feature.  Pinentry binary paths
;;;; differ by distribution and are encoded in a dedicated catalog so the
;;;; providers stay distro-agnostic.

(in-package :linacs-security-gpg)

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

;; Add GNUPG to the :packages catalog if not already there
(register-catalog :packages :gnupg
  '((:fedora . "gnupg2")
    (:ubuntu . "gnupg")
    (:arch . "gnupg")
    (:debian . "gnupg")))
