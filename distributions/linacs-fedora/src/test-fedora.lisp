;;;; test-fedora.lisp
;;;;
;;;; Tests for the linacs-fedora plugin.
;;;;
;;;; Note: :toolbox is a core :package :via handler since v1.1.0, so this
;;;; plugin (and its tests) cover only :rpm-ostree.

(defpackage #:linacs-fedora-tests
  (:use :cl :fiveam)
  (:import-from :linacs-fedora
    #:probe-rpm-ostree-p
    #:execute-rpm-ostree-package)
  (:import-from :linacs.core
    #:execute-action)
  (:export #:run-fedora-tests))

(in-package #:linacs-fedora-tests)

(def-suite fedora-plugin-suite
  :description "linacs-fedora plugin tests")

(def-suite probe-facts-suite
  :in fedora-plugin-suite
  :description "Fact-prober tests")

(def-suite rpm-ostree-executor-suite
  :in fedora-plugin-suite
  :description ":rpm-ostree executor tests (unit + dispatch)")

;;; Probe-fact tests ---------------------------------------------------------

(in-suite probe-facts-suite)

(def-test probe-rpm-ostree-p-returns-t-or-nil ()
  "probe-rpm-ostree-p returns T or NIL"
  (multiple-value-bind (result err)
      (ignore-errors (probe-rpm-ostree-p))
    (is (or (eq result t) (null result))
        "probe-rpm-ostree-p should return T or NIL, got ~s" err)))

;;; rpm-ostree executor tests ( :check mode only ) ---------------------------

(in-suite rpm-ostree-executor-suite)

(def-test rpm-ostree-handler-check-returns-plist ()
  "handler returns a plist with :status and :target"
  (let* ((action (list :action :package :target :docker :via :rpm-ostree))
         (result (execute-rpm-ostree-package action "docker" :mode :check)))
    (is (listp result)
        "handler should return a plist, got ~s" result)
    (is (member (getf result :status) '(:unchanged :would-change))
        "status should be :unchanged or :would-change, got ~s"
        (getf result :status))
    (is (stringp (getf result :target))
        "plist :target should be a string, got ~s"
        (getf result :target))))

(def-test rpm-ostree-dispatch-check-returns-plist ()
  "execute-action dispatch to :rpm-ostree returns a plist"
  (let* ((action (list :action :package :target :docker :via :rpm-ostree))
         (result (execute-action action :mode :check)))
    (is (listp result)
        "execute-action dispatch should return a plist, got ~s" result)
    (is (member (getf result :status) '(:unchanged :would-change))
        "dispatch status should be :unchanged or :would-change, got ~s"
        (getf result :status))))

;;; Entry point ---------------------------------------------------------------

(defun run-fedora-tests ()
  (let ((*package* (find-package :linacs-fedora-tests)))
    (fiveam:run 'fedora-plugin-suite)))
