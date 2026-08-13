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
    #:execute-rpm-ostree-package
    #:dnf-copr-present-p
    #:dnf-copr-ensure
    #:dnf-copr-remove
    #:*copr-repos-dir*)
  (:import-from :linacs.core
    #:execute-action
    #:find-repository-method)
  (:import-from :linacs.api
    #:catalog-lookup
    #:action-target)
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

(def-suite repository-executor-suite
  :in fedora-plugin-suite
  :description ":dnf-copr repository method tests (unit + dispatch)")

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

;;; :dnf-copr repository method tests ( :check mode + filesystem fixtures )
;;; ----------------------------------------------------------------------

(in-suite repository-executor-suite)

(defun make-copr-fixture-dir ()
  "Create and return a fresh scratch directory under the system temp dir."
  (let ((dir (merge-pathnames
              (format nil "linacs-fedora-test-~a/"
                      (string-trim '(#\Space #\Tab #\Newline)
                                   (princ-to-string (gensym))))
              (uiop:temporary-directory))))
    (ensure-directories-exist dir)
    dir))

(defmacro with-copr-fixture (files &body body)
  "Create a scratch directory full of the given (filename content) pairs as
COPR .repo files, bind *COPR-REPOS-DIR* to it for the duration of BODY, then
delete it."
  (let ((dir (gensym "COPR-DIR-")))
    `(let ((,dir (make-copr-fixture-dir)))
       (unwind-protect
            (let ((linacs-fedora:*copr-repos-dir* ,dir))
              ,@(loop for (name content) in files
                      collect `(with-open-file (out (merge-pathnames ,name ,dir)
                                                    :direction :output
                                                    :if-exists :supersede)
                                 (write-string ,content out)))
              ,@body)
         (uiop:delete-directory-tree ,dir :validate t :if-does-not-exist :ignore)))))

(defun copr-action ()
  "A :repository action for the wezterm COPR."
  (list :action :repository :target "@wez/wezterm" :method :dnf-copr))

(def-test dnf-copr-method-registered ()
  "The plugin registers the :dnf-copr method for the core executor."
  (is (find-repository-method :dnf-copr)
      ":dnf-copr should be registered as a repository method"))

(def-test dnf-copr-present-p-detects-enabled-repo ()
  "present-p is T when a repo file mentions the copr id."
  (with-copr-fixture (("_copr_wez.repo"
                       "[copr:copr.fedorainfracloud.org:wez:wezterm]"))
    (is-true (dnf-copr-present-p (copr-action)))))

(def-test dnf-copr-present-p-absent-when-no-file ()
  "present-p is NIL when no _copr_*.repo file exists."
  (with-copr-fixture ()
    (is-false (dnf-copr-present-p (copr-action)))))

(def-test dnf-copr-check-dispatch-reports-would-change ()
  "execute-action in :check mode reports :would-change for an absent repo."
  (with-copr-fixture ()
    (let ((result (execute-action (copr-action) :mode :check)))
      (is (listp result) "check should return a plist, got ~s" result)
      (is (eq (getf result :status) :would-change)
          "absent repo should report :would-change, got ~s" result))
    (with-copr-fixture (("_copr_wez.repo"
                         "[copr:copr.fedorainfracloud.org:wez:wezterm]"))
      (is (eq (getf (execute-action (copr-action) :mode :check) :status)
              :unchanged)
          "present repo should report :unchanged"))))

(def-test dnf-copr-identity ()
  "The :repository action identity includes method and copr id."
  (is (equal (list* :repository :dnf-copr "@wez/wezterm")
             (linacs.core:action-identity (copr-action)))
      "identity should be (:repository :dnf-copr . \"@wez/wezterm\")"))

(def-test repositories-catalog-maps-wezterm-for-fedora ()
  "The :repositories catalog maps :wezterm to the :dnf-copr spec on :fedora."
  (let ((spec (first (catalog-lookup :repositories :wezterm :fedora))))
    (is (eq :dnf-copr (getf spec :method))
        "expected :dnf-copr method, got ~s" spec)
    (is (equal "@wez/wezterm" (getf spec :id))
        "expected copr id @wez/wezterm, got ~s" spec)))

;;; Entry point ---------------------------------------------------------------

(defun run-fedora-tests ()
  (let ((*package* (find-package :linacs-fedora-tests)))
    (fiveam:run 'fedora-plugin-suite)))
