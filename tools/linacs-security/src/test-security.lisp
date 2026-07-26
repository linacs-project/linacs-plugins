;;;; src/test-security.lisp
;;;;
;;;; Tests for the linacs-security plugin: config-line generation, custom
;;;; option fallback, action list structure.  Plain Common Lisp tests with
;;;; no external test framework dependency.

(defpackage #:linacs-security-tests
  (:use :cl)
  (:import-from :linacs-security-gpg
    #:gpg-files-dir-p
    #:gpg-common-actions
    #:gpg-stow-actions
    #:gpg-conf-ensure
    #:gpg-agent-conf-ensure
    #:gpg-default-config-lines
    #:gpg-hardened-config-lines
    #:gpg-yubikey-config-lines
    #:probe-yubikey-p
    #:probe-smartcard-p)
  (:import-from :linacs.core
    #:feature-custom
    #:clear-feature-customs)
  (:export #:run-security-tests))
(in-package #:linacs-security-tests)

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

(defmacro is (form &optional msg)
  `(unless ,form
     (error (or ,msg "assertion failed: ~s") ',form)))

(defun run-security-tests ()
  (setf *passed* 0 *failed* 0 *tests* nil)
  (format t "~&linacs-security tests~%")
  (format t "----------------------~%")

  ;; Config-line tests
  (format t "~&Config-line generation:~%")

  (test gpg-conf-ensure-has-keyserver
    (is (some (lambda (l) (search "keyserver" l)) (gpg-conf-ensure))))

  (test gpg-conf-ensure-has-require-cross-cert
    (is (find "require-cross-certification" (gpg-conf-ensure) :test #'string=)))

  (test gpg-conf-ensure-includes-with-fingerprint-by-default
    (is (find "with-fingerprint" (gpg-conf-ensure) :test #'string=)))

  (test gpg-conf-ensure-omits-with-fingerprint-when-disabled
    (is (not (find "with-fingerprint" (gpg-conf-ensure :with-fp nil) :test #'string=))))

  (test gpg-conf-ensure-accepts-keyserver-override
    (is (find "keyserver hkps://custom" (gpg-conf-ensure :keyserver "hkps://custom") :test #'string=)))

  (test gpg-conf-ensure-includes-provider-extra-lines
    (is (find "s2k-count 65011712" (gpg-conf-ensure :provider-extra-lines '("s2k-count 65011712")) :test #'string=)))

  (test gpg-conf-ensure-includes-extra-custom-lines
    (is (find "custom-opt 1" (gpg-conf-ensure :extra-custom '("custom-opt 1")) :test #'string=)))

  (test gpg-agent-conf-ensure-has-cache-ttl
    (is (some (lambda (l) (search "default-cache-ttl" l)) (gpg-agent-conf-ensure))))

  (test gpg-agent-conf-ensure-has-pinentry
    (is (some (lambda (l) (search "pinentry-program" l)) (gpg-agent-conf-ensure))))

  (test gpg-agent-conf-ensure-honors-cache-ttl-override
    (is (find "default-cache-ttl 999" (gpg-agent-conf-ensure :cache-ttl 999) :test #'string=)))

  (test gpg-agent-conf-ensure-honors-max-cache-ttl-override
    (is (find "max-cache-ttl 99" (gpg-agent-conf-ensure :max-cache-ttl 99) :test #'string=)))

  (test gpg-agent-conf-ensure-default-max-is-12x-cache-ttl
    (is (find "max-cache-ttl 7200" (gpg-agent-conf-ensure :cache-ttl 600) :test #'string=)))

  ;; Provider config line set tests
  (format t "~&Provider config line sets:~%")

  (test gpg-default-config-lines-returns-two-actions
    (let ((a (gpg-default-config-lines)))
      (is (= 2 (length a)))
      (is (every (lambda (x) (eq (getf x :action) :config-lines)) a))))

  (test gpg-hardened-config-lines-includes-s2k
    (let* ((a (gpg-hardened-config-lines))
           (lines (getf (first a) :ensure)))
      (is (find "s2k-count 65011712" lines :test #'string=))))

  (test gpg-yubikey-config-lines-includes-reader-port
    (let* ((a (gpg-yubikey-config-lines))
           (lines (getf (first a) :ensure)))
      (is (find "reader-port Yubico YubiKey" lines :test #'string=))))

  ;; Action structure tests
  (format t "~&Action structure:~%")

  (test gpg-common-actions-returns-two-actions
    (let ((a (gpg-common-actions)))
      (is (= 2 (length a)))
      (is (eq (getf (first a) :action) :package))
      (is (eq (getf (second a) :action) :ensure-dir))))

  (test gpg-common-actions-defaults-to-system-via
    (is (eq (getf (first (gpg-common-actions)) :via) :system)))

  (test gpg-stow-actions-returns-one-stow-action
    (let ((a (gpg-stow-actions)))
      (is (= 1 (length a)))
      (is (eq (getf (first a) :action) :stow))))

  (test gpg-files-dir-p-returns-nil-in-test-env
    (is (null (gpg-files-dir-p))))

  ;; Fact prober tests
  (format t "~&Fact probers:~%")

  (test probe-yubikey-p-does-not-error
    (is (member (probe-yubikey-p) '(nil t))))

  (test probe-smartcard-p-does-not-error
    (is (member (probe-smartcard-p) '(nil t))))

  ;; Custom option tests
  (format t "~&Custom option fallback:~%")

  (test gpg-custom-returns-value-when-set
    (setf (feature-custom :security-gpg :keyserver) "hkps://test")
    (is (string= (feature-custom :security-gpg :keyserver) "hkps://test"))
    (clear-feature-customs))

  (test gpg-custom-returns-nil-when-unset
    (clear-feature-customs)
    (is (null (feature-custom :security-gpg :nonexistent))))

  ;; Run all collected tests
  (dolist (tst (reverse *tests*))
    (funcall tst))

  ;; Summary
  (let ((total (+ *passed* *failed*)))
    (format t "~&----------------------~%")
    (format t "Results: ~d passed, ~d failed, ~d total~%"
            *passed* *failed* total)
    (values (= *failed* 0) *passed* *failed*)))
