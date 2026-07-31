;;;; src/package.lisp
;;;;
;;;; Package definition for the linacs-virtualisation plugin.

(defpackage :linacs-virtualisation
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
    #:report)
  (:import-from :linacs.log
    #:info
    #:warn*
    #:debug*)
  (:export
    #:probe-desktop-environment
    #:probe-current-user
    #:membership-groups
    #:execute-membership
    #:kvm-qemu-actions))
