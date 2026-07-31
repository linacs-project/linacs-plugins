;;;; src/test-virtualisation.lisp
;;;;
;;;; Tests for the linacs-virtualisation plugin: fact probers, provider
;;;; output, membership helper and executor.  Plain Common Lisp tests with
;;;; no external test framework dependency.

(defpackage #:linacs-virtualisation-tests
  (:use :cl)
  (:import-from :linacs-virtualisation
    #:probe-desktop-environment
    #:probe-current-user
    #:membership-groups
    #:execute-membership)
  (:import-from :linacs.core
    #:find-provider)
  (:export #:run-virtualisation-tests))
(in-package #:linacs-virtualisation-tests)

(defvar *passed* 0)
(defvar *failed* 0)
(defvar *tests* '())

(defmacro test (name &body body)
  `(push (lambda ()
           (format t "  ~a ... " ',name)
           (finish-output)
           (let ((result (multiple-value-list (ignore-errors (progn ,@body (values :pass t))))))
             (if (and (eq (first result) :pass) (second result))
                 (progn (incf *passed*) (format t "PASS~%"))
                 (progn (incf *failed*)
                        (format t "FAIL: ~a~%" (third result))))))
         *tests*))

(defmacro is (form &rest msg)
  (if msg
      `(unless ,form (error ,(first msg) ,@(rest msg)))
      `(unless ,form (error "assertion failed: ~s" ',form))))

(defun run-virtualisation-tests ()
  (setf *passed* 0 *failed* 0 *tests* nil)
  (format t "~&linacs-virtualisation tests~%")
  (format t "---------------------------~%")

  ;; Fact probers
  (format t "~&Fact probers:~%")

  (test probe-desktop-environment-does-not-error
    (multiple-value-bind (result err)
        (ignore-errors (probe-desktop-environment))
      (is (or (null err)
              (member result '(:gnome :kde :xfce :sway :hyprland :i3 :other)
                      :test #'eq))
          "probe-desktop-environment should not error, got ~s ~s" result err)))

  (test probe-current-user-returns-string
    (let ((user (probe-current-user)))
      (is (stringp user))
      (is (plusp (length user)))))

  ;; Provider: :kvm-qemu
  (format t "~&KVM/QEMU provider:~%")

  (test kvm-qemu-provider-registered
    (is (functionp (find-provider :kvm-qemu :for :virtualisation))))

  (test kvm-qemu-gnome-includes-gnome-boxes
    (let ((provider (find-provider :kvm-qemu :for :virtualisation))
          (actions (funcall (find-provider :kvm-qemu :for :virtualisation)
                            (list :desktop :gnome :current-user "alice"))))
      (is (some (lambda (a) (equal (getf a :target) :gnome-boxes)) actions)
          "GNOME desktop should pull in gnome-boxes, got ~s" actions)))

  (test kvm-qemu-non-gnome-omits-gnome-boxes
    (let ((actions (funcall (find-provider :kvm-qemu :for :virtualisation)
                            (list :desktop :kde :current-user "alice"))))
      (is (notany (lambda (a) (equal (getf a :target) :gnome-boxes)) actions)
          "non-GNOME desktop should not pull in gnome-boxes, got ~s" actions)))

  (test kvm-qemu-includes-membership-and-libvirtd
    (let ((actions (funcall (find-provider :kvm-qemu :for :virtualisation)
                            (list :desktop :kde :current-user "alice"))))
      (is (some (lambda (a) (eq (getf a :action) :membership)) actions))
      (is (some (lambda (a) (eq (getf a :action) :service)) actions))
      (is (member "libvirt" (getf (find-if (lambda (a) (eq (getf a :action) :membership)) actions)
                                  :groups)
                  :test #'string=))))

  ;; Membership helper
  (format t "~&Membership helper:~%")

  (test membership-groups-extracts-groups
    (is (equal '("libvirt" "kvm")
               (membership-groups '(:action :membership :target "alice"
                                     :groups ("libvirt" "kvm"))))))

  (test membership-groups-defaults-nil
    (is (null (membership-groups '(:action :membership :target "alice")))))

  ;; Executor ( :check mode only -- no system mutation )
  (format t "~&Membership executor (check mode):~%")

  (test membership-check-returns-plist
    (let* ((action '(:action :membership :target "definitely-no-such-linacs-user"
                      :groups ("libvirt" "kvm")))
           (result (execute-membership action :mode :check)))
      (is (listp result))
      (is (member (getf result :status) '(:unchanged :would-change)))))

  ;; Run all collected tests
  (dolist (tst (reverse *tests*))
    (funcall tst))

  ;; Summary
  (let ((total (+ *passed* *failed*)))
    (format t "~&---------------------------~%")
    (format t "Results: ~d passed, ~d failed, ~d total~%"
            *passed* *failed* total)
    (values (= *failed* 0) *passed* *failed*)))
