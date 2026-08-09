;;;; src/package.lisp
;;;;
;;;; Package definition for the linacs-kde-plasma plugin.  This defines its
;;;; own package (not :linacs.core) and gets its entire surface from
;;;; :linacs.api -- the stable, documented public API package -- rather
;;;; than hand-importing from :linacs.core.

(defpackage :linacs-kde-plasma
  (:use :cl :linacs.api)
  (:export
    #:kde-config
    #:kde-apply
    #:kde-config-target-string
    #:kde-config-groups
    #:kde-config-read
    #:execute-kde-config
    #:execute-kde-apply))
