;;;; src/package.lisp
;;;;
;;;; Package definition for the linacs-fedora distribution plugin.
;;;;
;;;; This defines its own package (not :linacs.core) and gets its entire
;;;; surface from :linacs.api -- the stable, documented public API package
;;;; -- rather than hand-importing from :linacs.core. (:use :cl :linacs.api)
;;;; never conflicts with CL because :linacs.api deliberately does NOT
;;;; export the two DSL macros that shadow CL names (PACKAGE, DIRECTORY).

(defpackage :linacs-fedora
  (:use :cl :linacs.api)
  (:export
    #:probe-rpm-ostree-p
    #:execute-rpm-ostree-package
    #:dnf-copr-present-p
    #:dnf-copr-ensure
    #:dnf-copr-remove
    #:*copr-repos-dir*))
