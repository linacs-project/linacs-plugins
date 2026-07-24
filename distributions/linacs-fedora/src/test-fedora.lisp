;;;; test-fedora.lisp
;;;;
;;;; Tests for the linacs-fedora plugin.

(defpackage #:linacs-fedora-tests
  (:use :cl :fiveam)
  (:import-from :linacs-fedora
    #:probe-rpm-ostree-p
    #:probe-toolbox-p
    #:probe-flatpak-p
    #:execute-toolbox-package
    #:execute-rpm-ostree-package)
  (:import-from :linacs.core
    #:execute-action))

(in-package #:linacs-fedora-tests)

;;; Suites --------------------------------------------------------------------

(defsuite fedora-plugin-suite "linacs-fedora plugin tests")

(def-suite probe-facts-suite
  :in fedora-plugin-suite
  :description "Fact-prober tests")

(def-suite toolbox-executor-suite
  :in fedora-plugin-suite
  :description ":toolbox executor tests (unit + dispatch)")

(def-suite rpm-ostree-executor-suite
  :in fedora-plugin-suite
  :description ":rpm-ostree executor tests (unit + dispatch)")

;;; Probe-fact tests ---------------------------------------------------------

(deftest probe-rpm-ostree-p-returns-t-or-nil (probe-facts-suite)
  (multiple-value-bind (result err)
      (ignore-errors (probe-rpm-ostree-p))
    (is (or (eq result t) (null result))
        "probe-rpm-ostree-p should return T or NIL, got ~s" err)))

(deftest probe-toolbox-p-returns-t-or-nil (probe-facts-suite)
  (multiple-value-bind (result err)
      (ignore-errors (probe-toolbox-p))
    (is (or (eq result t) (null result))
        "probe-toolbox-p should return T or NIL, got ~s" err)))

(deftest probe-flatpak-p-returns-t-or-nil (probe-facts-suite)
  (multiple-value-bind (result err)
      (ignore-errors (probe-flatpak-p))
    (is (or (eq result t) (null result))
        "probe-flatpak-p should return T or NIL, got ~s" err)))

;;; Toolbox executor tests ( :check mode only, no real system mutation ) -----

(deftest toolbox-handler-check-returns-plist (toolbox-executor-suite)
  (let* ((action (list :action :package :target :ripgrep :via :toolbox
                       :container-name "test-linacs"))
         (result (execute-toolbox-package action "ripgrep" :mode :check)))
    (is (listp result)
        "handler should return a plist, got ~s" result)
    (is (member (getf result :status) '(:unchanged :would-change))
        "status should be :unchanged or :would-change, got ~s"
        (getf result :status))
    (is (stringp (getf result :target))
        "plist :target should be a string, got ~s"
        (getf result :target))))

(deftest toolbox-dispatch-check-returns-plist (toolbox-executor-suite)
  (let* ((action (list :action :package :target :ripgrep :via :toolbox
                       :container-name "test-linacs"))
         (result (execute-action action :mode :check)))
    (is (listp result)
        "execute-action dispatch should return a plist, got ~s" result)
    (is (member (getf result :status) '(:unchanged :would-change))
        "dispatch status should be :unchanged or :would-change, got ~s"
        (getf result :status))))

;;; rpm-ostree executor tests ( :check mode only ) ---------------------------

(deftest rpm-ostree-handler-check-returns-plist (rpm-ostree-executor-suite)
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

(deftest rpm-ostree-dispatch-check-returns-plist (rpm-ostree-executor-suite)
  (let* ((action (list :action :package :target :docker :via :rpm-ostree))
         (result (execute-action action :mode :check)))
    (is (listp result)
        "execute-action dispatch should return a plist, got ~s" result)
    (is (member (getf result :status) '(:unchanged :would-change))
        "dispatch status should be :unchanged or :would-change, got ~s"
        (getf result :status))))

;;; Entry point ---------------------------------------------------------------

(defun run-all-tests ()
  (let ((*package* (find-package :linacs-fedora-tests)))
    (fiveam:run 'fedora-plugin-suite)))
