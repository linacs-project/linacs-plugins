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
    #:feature-custom
    #:fact
    #:report)
  (:import-from :linacs.log
    #:info
    #:warn*
    #:debug*
    #:error*)
  (:export
    #:gpg-files-dir-p
    #:gpg-common-actions
    #:gpg-stow-actions
    #:gpg-default-config-lines
    #:gpg-hardened-config-lines
    #:gpg-yubikey-config-lines
    #:gpg-custom
    #:probe-yubikey-p
    #:probe-smartcard-p))
