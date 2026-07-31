;;;; src/package.lisp
;;;;
;;;; Package definition for the linacs-security plugin.  Defines its own
;;;; package (not :linacs.core) and imports only the symbols it needs --
;;;; see the Fedora plugin's package.lisp for why (:use :linacs.core)
;;;; would fail (hint: :linacs.core shadows CL:PACKAGE and CL:DIRECTORY).

(defpackage :linacs-security-gpg
  (:use :cl)
  (:import-from :linacs.core
    #:define-feature
    #:define-provider
    #:define-catalog
    #:register-catalog
    #:catalog-lookup
    #:register-fact-prober
    #:register-action-type
    #:register-sudo-requiring-action-type
    #:action-target
    #:run-privileged
    #:feature-custom
    #:fact
    #:report)
  (:import-from :linacs.log
    #:info
    #:warn*
    #:debug*
    #:error*)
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
