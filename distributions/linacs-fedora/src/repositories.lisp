;;;; src/repositories.lisp
;;;;
;;;; Fedora-specific support for the core :repository action type.
;;;;
;;;; Registers the :dnf-copr repository method -- how to recognize, enable
;;;; and remove a Fedora COPR -- and a :repositories catalog entry for
;;;; canonical packages that only ship in a COPR.  Together with the core
;;;; resolve-time injector (RESOLVE-REPOSITORY-PREREQUISITES) this turns
;;;;
;;;;   (package :wezterm)
;;;;
;;;; into a repository + package pair, with the repository configured
;;;; before the package install:
;;;;
;;;;   (:action :repository :target "@wez/wezterm" :method :dnf-copr ...)
;;;;   (:action :package     :target  :wezterm     :via :system ...)
;;;;
;;;; All distro knowledge lives here, never in LINACS core: core only
;;;; dispatches :method through *REPOSITORY-METHODS*.

(in-package :linacs-fedora)

;;; ---------------------------------------------------------------------------
;;; :dnf-copr  --  Enable/remove a Fedora COPR via `dnf copr`
;;; ---------------------------------------------------------------------------

(defvar *copr-repos-dir* #P"/etc/yum.repos.d/"
  "Directory in which `dnf copr enable` places the _copr_*.repo file.  A
dynamic variable so tests can point it at a fixture directory.")

(defun file-contents-downcased (path)
  "Whole-file contents of PATH as a downcased string, or NIL on any error."
  (handler-case
      (with-open-file (in path :direction :input)
        (let ((s (make-string (file-length in))))
          (read-sequence s in)
          (string-downcase s)))
    (error () nil)))

(defun copr-id-token (id)
  "Normalize a COPR id like \"@wez/wezterm\" to the token that appears in
the repo file (\"wez:wezterm\"): strip leading @ and turn / into :."
  (let ((s (string-trim '(#\Space #\Tab #\Newline) id)))
    (when (and (plusp (length s)) (char= (char s 0) #\@))
      (setf s (subseq s 1)))
    (with-output-to-string (out)
      (loop for ch across s
            do (write-char (if (char= ch #\/) #\: ch) out)))))

(defun dnf-copr-present-p (action)
  "T when the COPR referenced by ACTION is already enabled: some
_copr_*.repo file in *COPR-REPOS-DIR* mentions the normalised copr id."
  (let ((token (copr-id-token (action-target action))))
    (dolist (repo (directory (merge-pathnames "_copr_*.repo" *copr-repos-dir*)) nil)
      (let ((contents (file-contents-downcased repo)))
        (when (and contents (search token contents))
          (return t))))))

(defun dnf-copr-ensure (action)
  "Enable the COPR referenced by ACTION.  Idempotent: the :repository
executor only calls this when PRESENT-P reported the repo absent."
  (let ((id (action-target action)))
    (prog1 (run-privileged (list "dnf" "copr" "enable" "-y" id))
      (info "Enabled COPR repository ~a" id))))

(defun dnf-copr-remove (action)
  "Remove the COPR referenced by ACTION."
  (let ((id (action-target action)))
    (prog1 (run-privileged (list "dnf" "copr" "remove" "-y" id))
      (info "Removed COPR repository ~a" id))))

(register-repository-method :dnf-copr
  :present-p #'dnf-copr-present-p
  :ensure    #'dnf-copr-ensure
  :remove    #'dnf-copr-remove)

;;; ---------------------------------------------------------------------------
;;; :repositories catalog  --  canonical packages that live in a COPR
;;; ---------------------------------------------------------------------------
;;; Entry format: (:canonical (:distro (:method <kw> :id <str>)) ...).  The
;;; core injector consults this catalog (keyed on (fact :os)) and inserts a
;;; :repository action ordered ahead of the :system package that needs it.

(define-catalog :repositories
  (:wezterm (:fedora (:method :dnf-copr :id "@wez/wezterm"))))