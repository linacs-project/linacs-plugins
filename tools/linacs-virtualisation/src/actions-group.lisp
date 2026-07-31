;;;; src/actions-group.lisp
;;;;
;;;; The :membership executor.  Idempotently ensures a user belongs
;;;; to one or more supplementary groups.
;;;;
;;;; Usage:
;;;;   (:action :membership :target "alice" :groups ("libvirt" "kvm"))
;;;;
;;;; Identity:
;;;;   (:membership . "alice")
;;;;
;;;; Apply mode:
;;;;   For each group in :groups that the user is not already a member of,
;;;;   run: usermod -aG <group> <user>
;;;;
;;;; Check mode:
;;;;   Report :would-change if any specified group is missing.
;;;;
;;;; Remove mode:
;;;;   Remove the user from each of the specified groups.

(in-package :linacs-virtualisation)

(defun user-groups (name)
  "Return a list of supplementary group names for user NAME.
Parses `id -nG <NAME>` output."
  (let ((out (ignore-errors
               (uiop:run-program (list "id" "-nG" name)
                                 :output '(:string :stripped t)))))
    (when out
      (uiop:split-string (string-trim '(#\Newline #\Space) out)
                         :separator '(#\Space)))))

(defun membership-groups (action)
  "Extract the :groups list from a membership action plist."
  (getf action :groups))

(defun execute-membership (action &key mode)
  (let* ((name (action-target action))
         (desired (membership-groups action))
         (current (user-groups name))
         (missing (set-difference desired current :test #'string=))
         (extra (when (and current)
                  (set-difference current desired :test #'string=))))
    (case mode
      (:check
       (if missing
           (progn
             (report :would-change :target name
                     :detail (format nil "add to groups: ~{~a~^, ~}" missing))
             (when extra
               (report :would-change :target name
                       :detail (format nil "remove from groups: ~{~a~^, ~}" extra))))
           (report :unchanged :target name)))
      (:apply
       (cond (missing
              (run-privileged
                (append (list "usermod" "-aG"
                              (format nil "~{~a~^,~}" missing))
                        (list name)))
              (report :changed :target name
                      :detail (format nil "added to groups: ~{~a~^, ~}" missing)))
             (t
              (report :unchanged :target name))))
      (:remove
       (let ((to-remove (intersection desired (user-groups name)
                                      :test #'string=)))
         (when to-remove
           (run-privileged
             (append (list "gpasswd" "-d" name)
                     (list (first to-remove))))
           (dolist (g (rest to-remove))
             (run-privileged (list "gpasswd" "-d" name g)))
           (report :removed :target name
                   :detail (format nil "removed from groups: ~{~a~^, ~}" to-remove)))
         (unless to-remove
           (report :unchanged :target name)))))))

(register-action-type :membership #'execute-membership
  :description "Ensure a user belongs to one or more supplementary groups")
(register-sudo-requiring-action-type :membership)
