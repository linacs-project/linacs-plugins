;;;; src/package.lisp
;;;;
;;;; Package definition for the linacs-security plugin.  Defines its own
;;;; package (not :linacs.core) and gets its entire surface from
;;;; :linacs.api -- the stable, documented public API package -- rather
;;;; than hand-importing from :linacs.core. (:use :cl :linacs.api) never
;;;; conflicts with CL because :linacs.api deliberately does NOT export
;;;; the two DSL macros that shadow CL names (PACKAGE, DIRECTORY).

(defpackage :linacs-security-gpg
  (:use :cl :linacs.api)
  (:export
    ;; GPG
    #:gpg-files-dir-p
    #:gpg-common-actions
    #:gpg-stow-actions
    #:gpg-default-config-lines
    #:gpg-hardened-config-lines
    #:gpg-yubikey-config-lines
    #:gpg-custom
    #:probe-yubikey-p
    #:probe-smartcard-p
    ;; Firewall
    #:firewall-files-dir-p
    #:firewall-common-actions
    #:firewall-stow-actions
    #:firewall-zone-actions
    #:firewall-home-actions
    #:firewall-public-actions
    #:firewall-server-actions
    #:firewall-custom
    #:execute-firewall-zone
    ;; Kernel
    #:probe-is-router
    #:probe-has-flatpak
    #:probe-has-docker
    #:probe-has-podman
    #:probe-has-chrome
    #:probe-has-chromium))
