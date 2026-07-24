;;;; src/fedora.lisp
;;;;
;;;; Fedora-specific :package :via handlers for :toolbox and :rpm-ostree.
;;;; Registered with REGISTER-PACKAGE-VIA-HANDLER so core's EXECUTE-PACKAGE
;;;; dispatches to them transparently:
;;;;
;;;;   (package :rg :via :toolbox)
;;;;   (package :docker :via :rpm-ostree)

(in-package :linacs-fedora)

;;; ---------------------------------------------------------------------------
;;; :toolbox  --  Containerised package installation (toolbox / podman)
;;; ---------------------------------------------------------------------------

(defun container-name (action)
  (or (getf action :container-name) "linacs"))

(defun toolbox-container-exists-p (container)
  (shell-ok-p (format nil "toolbox list --containers 2>/dev/null | grep -Fq '~a'" container)))

(defun create-toolbox-container (container)
  (unless (toolbox-container-exists-p container)
    (info "Creating toolbox container '~a' …" container)
    (unless (zerop (nth-value 2
                    (uiop:run-program (list "toolbox" "create" "--assumeyes" "--container" container)
                                      :output t :error-output t :ignore-error-status t)))
      (error 'execution-failure :action-type :package :target container
             :underlying "toolbox create failed"))))

(defun toolbox-package-installed-p (container package)
  (shell-ok-p (format nil "toolbox run --container '~a' rpm -q '~a' 2>/dev/null"
                       container package)))

(defun wrapper-command (action name)
  (or (getf action :as) name))

(defun ensure-wrapper-script (cmd container)
  (let* ((dir (uiop:ensure-directory-pathname
               (format nil "~a/.local/bin/" (uiop:getenv "HOME"))))
         (path (make-pathname :name cmd :directory (pathname-directory dir))))
    (ensure-directories-exist dir)
    (unless (uiop:file-exists-p path)
      (with-open-file (f path :direction :output :if-exists :supersede)
        (format f "#!/bin/sh
exec toolbox run --container '~a' ~a \"$@\"~%"
                container cmd))
      (uiop:run-program (list "chmod" "+x" (namestring path)))
      (info "Created wrapper: ~a" (namestring path)))))

(defun remove-wrapper-script (cmd)
  (let ((path (format nil "~a/.local/bin/~a" (uiop:getenv "HOME") cmd)))
    (when (uiop:file-exists-p path)
      (delete-file path)
      (info "Removed wrapper: ~a" path))))

(defun toolbox-sudo-run (container args)
  "Run ARGS with sudo inside toolbox CONTAINER.
Tries sudo -n first (cached credentials inside the container).
Falls back to prompting for a password and using sudo -S with piped
stdin, so the password is forwarded through toolbox to the container's
sudo without needing direct terminal access."
  (let* ((cmd (list* "toolbox" "run" "--container" container "sudo" "-n" args))
         (exit (nth-value 2
                 (uiop:run-program cmd :output t :error-output t
                                   :ignore-error-status t))))
    (if (zerop exit)
        exit
        (let ((password (read-sudo-password)))
          (nth-value 2
            (uiop:run-program
              (list* "toolbox" "run" "--container" container "sudo" "-S" args)
              :input (make-string-input-stream (format nil "~a~%" password))
              :output t :error-output t
              :ignore-error-status t))))))

(defun execute-toolbox-package (action name &key mode)
  (let* ((container (container-name action))
         (cmd       (wrapper-command action name))
         ;; Resolve the dnf package name through the :packages catalog so
         ;; (package :rg :via :toolbox) installs "ripgrep" inside the container.
         (pkg       (catalog-lookup :packages (action-target action) (fact :os))))
    (case mode
      (:check
       (let ((installed (and (toolbox-container-exists-p container)
                             (toolbox-package-installed-p container pkg))))
         (report (if installed :unchanged :would-change) :target name)))
      (:apply
       (create-toolbox-container container)
       (if (toolbox-package-installed-p container pkg)
           (report :unchanged :target name)
           (progn
             (info "Installing ~a in toolbox container '~a' …" pkg container)
             (unless (zerop (toolbox-sudo-run container (list "dnf" "install" "-y" pkg)))
               (error 'execution-failure :action-type :package :target pkg
                      :underlying "dnf install inside the toolbox container failed"))
             (ensure-wrapper-script cmd container)
             (report :changed :target name))))
      (:remove
       (when (and (toolbox-container-exists-p container)
                  (toolbox-package-installed-p container pkg))
         (info "Removing ~a from toolbox container '~a' …" pkg container)
         (unless (zerop (toolbox-sudo-run container (list "dnf" "remove" "-y" pkg)))
           (error 'execution-failure :action-type :package :target pkg
                  :underlying "dnf remove inside the toolbox container failed")))
       (remove-wrapper-script cmd)
       (report :removed :target name)))))

(register-package-via-handler :toolbox #'execute-toolbox-package)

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
