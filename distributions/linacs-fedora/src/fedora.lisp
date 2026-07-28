;;;; src/fedora.lisp
;;;;
;;;; Fedora-specific :package :via handler for :rpm-ostree (Fedora Atomic).
;;;; Registered with REGISTER-PACKAGE-VIA-HANDLER so core's EXECUTE-PACKAGE
;;;; dispatches to it transparently:
;;;;
;;;;   (package :docker :via :rpm-ostree)

(in-package :linacs-fedora)

;;; ---------------------------------------------------------------------------
;;; :rpm-ostree  --  Immutable-filesystem package layering (Fedora Atomic)
;;; ---------------------------------------------------------------------------

(defun rpm-ostree-installed-p (name)
  (shell-ok-p (format nil "rpm -q '~a' 2>/dev/null" name)))

(defun execute-rpm-ostree-package (action name &key mode)
  (declare (ignore name))
  (let ((pkg (catalog-lookup :packages (action-target action) (fact :os))))
    (case mode
      (:check
       (let ((installed (rpm-ostree-installed-p pkg)))
         (report (if installed :unchanged :would-change) :target pkg)))
      (:apply
       (if (rpm-ostree-installed-p pkg)
           (report :unchanged :target pkg)
           (progn
             (info "Layering ~a via rpm-ostree …" pkg)
             (run-privileged (list "rpm-ostree" "install" "-y" pkg))
             (warn* "~a installed via rpm-ostree --- reboot for changes to take effect" pkg)
             (report :changed :target pkg))))
      (:remove
       (when (rpm-ostree-installed-p pkg)
         (info "Removing ~a via rpm-ostree …" pkg)
         (run-privileged (list "rpm-ostree" "uninstall" "-y" pkg))
         (report :removed :target pkg))))))

(register-package-via-handler :rpm-ostree #'execute-rpm-ostree-package)
