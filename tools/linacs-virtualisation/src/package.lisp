;;;; src/package.lisp
;;;;
;;;; Package definition for the linacs-virtualisation plugin.  Defines its
;;;; own package (not :linacs.core) and gets its entire surface from
;;;; :linacs.api -- the stable, documented public API package -- rather
;;;; than hand-importing from :linacs.core. (:use :cl :linacs.api) never
;;;; conflicts with CL because :linacs.api deliberately does NOT export
;;;; the two DSL macros that shadow CL names (PACKAGE, DIRECTORY).

(defpackage :linacs-virtualisation
  (:use :cl :linacs.api)
  (:export
    #:probe-desktop-environment
    #:probe-current-user
    #:membership-groups
    #:execute-membership
    #:kvm-qemu-actions))
