;;;; src/package.lisp
;;;;
;;;; Package definition for the linacs-kde-plasma plugin.  This defines its
;;;; own package (not :linacs.core) and imports only the symbols it needs
;;;; from LINACS core -- see the comment in the Fedora plugin's package.lisp
;;;; for why (:use :linacs.core) would fail (hint: :linacs.core shadows
;;;; CL:PACKAGE and CL:DIRECTORY, causing a name-conflict).

(defpackage :linacs-kde-plasma
  (:use :cl)
  (:import-from :linacs.core
    #:register-action-type
    #:action-target
    #:execution-failure
    #:*current-home-actions*
    #:report)
  (:export
    #:kde-config
    #:kde-apply
    #:kde-config-target-string
    #:kde-config-groups
    #:kde-config-read
    #:execute-kde-config
    #:execute-kde-apply))
