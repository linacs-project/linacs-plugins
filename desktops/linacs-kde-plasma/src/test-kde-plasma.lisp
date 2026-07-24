;;;; test-kde-plasma.lisp
;;;;
;;;; Tests for the linacs-kde-plasma plugin.

(defpackage #:linacs-kde-plasma-tests
  (:use :cl :fiveam)
  (:import-from :linacs-kde-plasma
    #:execute-kde-config
    #:execute-kde-apply
    #:kde-config-target-string
    #:kde-config-groups)
  (:import-from :linacs.core
    #:execute-action))

(in-package #:linacs-kde-plasma-tests)

;;; Suites --------------------------------------------------------------------

(defsuite kde-plasma-suite "linacs-kde-plasma plugin tests")

(def-suite kde-config-tests
  :in kde-plasma-suite
  :description ":kde-config executor tests")

(def-suite kde-apply-tests
  :in kde-plasma-suite
  :description ":kde-apply executor tests")

;;; Pure-function tests -------------------------------------------------------

(deftest kde-config-target-string-flat-group (kde-config-tests)
  (is (string= "kdeglobals [KDE] SingleClick"
               (kde-config-target-string "kdeglobals" "KDE" "SingleClick"))
      "flat group should produce \"file [group] key\""))

(deftest kde-config-target-string-nested-group (kde-config-tests)
  (is (string= "kglobalshortcutsrc [services][Alacritty.desktop] New"
               (kde-config-target-string "kglobalshortcutsrc"
                                          '("services" "Alacritty.desktop") "New"))
      "nested groups should produce \"file [g1][g2] key\""))

(deftest kde-config-groups-list-preserved (kde-config-tests)
  (is (equal '("a" "b") (kde-config-groups '("a" "b")))
      "list should be returned as-is"))

(deftest kde-config-groups-string-wrapped (kde-config-tests)
  (is (equal '("single") (kde-config-groups "single"))
      "string should be wrapped in a list"))

;;; Executor :check-mode tests ------------------------------------------------

(deftest kde-config-handler-check-returns-plist (kde-config-tests)
  (let* ((action (list :action :kde-config :target "kdeglobals [KDE] SingleClick"
                       :file "kdeglobals" :group "KDE" :key "SingleClick" :value "true"))
         (result (execute-kde-config action :mode :check)))
    (is (listp result)
        "handler should return a plist, got ~s" result)
    (is (member (getf result :status) '(:unchanged :would-change))
        "status should be :unchanged or :would-change, got ~s"
        (getf result :status))
    (is (stringp (getf result :target))
        "plist :target should be a string, got ~s"
        (getf result :target))))

(deftest kde-config-dispatch-check-returns-plist (kde-config-tests)
  (let* ((action (list :action :kde-config :target "kdeglobals [KDE] SingleClick"
                       :file "kdeglobals" :group "KDE" :key "SingleClick" :value "true"))
         (result (execute-action action :mode :check)))
    (is (listp result)
        "execute-action dispatch should return a plist, got ~s" result)
    (is (member (getf result :status) '(:unchanged :would-change))
        "dispatch status should be :unchanged or :would-change, got ~s"
        (getf result :status))))

;;; :kde-apply tests ----------------------------------------------------------

(deftest kde-apply-handler-check-returns-plist (kde-apply-tests)
  (let* ((action (list :action :kde-apply :target :desktop-theme :value "breeze-dark"))
         (result (execute-kde-apply action :mode :check)))
    (is (listp result)
        "handler should return a plist, got ~s" result)
    (is (member (getf result :status) '(:unchanged :would-change))
        "status should be :unchanged or :would-change, got ~s"
        (getf result :status))))

(deftest kde-apply-dispatch-check-returns-plist (kde-apply-tests)
  (let* ((action (list :action :kde-apply :target :desktop-theme :value "breeze-dark"))
         (result (execute-action action :mode :check)))
    (is (listp result)
        "execute-action dispatch should return a plist, got ~s" result)
    (is (member (getf result :status) '(:unchanged :would-change))
        "dispatch status should be :unchanged or :would-change, got ~s"
        (getf result :status))))

;;; Entry point ---------------------------------------------------------------

(defun run-all-tests ()
  (let ((*package* (find-package :linacs-kde-plasma-tests)))
    (fiveam:run 'kde-plasma-suite)))
