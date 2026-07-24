;;;; src/package.lisp
;;;;
;;;; Package definition for the linacs-fedora distribution plugin.  This
;;;; defines its own package (not :linacs.core) and imports only the
;;;; symbols it needs from the LINACS core -- see src/kde-plasma.lisp in
;;;; the linacs-kde-plasma plugin for why (:use :linacs.core) would fail.

(defpackage :linacs-fedora
  (:use :cl)
  (:import-from :linacs.core
    #:register-fact-prober
    #:register-package-via-handler
    #:catalog-lookup
    #:action-target
    #:fact
    #:execution-failure
    #:read-sudo-password
    #:shell-ok-p
    #:run-privileged
    #:which
    #:report)
  (:import-from :linacs.log
    #:info
    #:warn*
    #:debug*
    #:error*)
  (:export
    #:probe-rpm-ostree-p
    #:probe-toolbox-p
    #:probe-flatpak-p
    #:execute-toolbox-package
    #:execute-rpm-ostree-package))
