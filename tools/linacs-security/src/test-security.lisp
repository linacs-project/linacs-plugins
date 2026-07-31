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
    #:gpg-custom
    #:probe-yubikey-p
    #:probe-smartcard-p
    #:firewall-files-dir-p
    #:firewall-common-actions
    #:firewall-stow-actions
    #:firewall-zone-actions
    #:firewall-home-actions
    #:firewall-public-actions
    #:firewall-server-actions
    #:firewall-custom
    #:execute-firewall-zone)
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

  ;; GPG: Config-line tests
  (format t "~&GPG config-line generation:~%")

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

  ;; GPG: Provider config line set tests
  (format t "~&GPG provider config line sets:~%")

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

  ;; GPG: Action structure tests
  (format t "~&GPG action structure:~%")

  (test gpg-common-actions-returns-two-actions
    (let ((a (gpg-common-actions)))
      (is (= 2 (length a)))
      (is (eq (getf (first a) :action) :package))
      (is (eq (getf (second a) :action) :ensure-dir))))

  (test gpg-common-actions-defaults-to-system-via
    (is (equal (getf (first (gpg-common-actions)) :via-preference) '(:system))))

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

  ;; GPG: Custom option tests
  (format t "~&GPG custom option fallback:~%")

  (test gpg-custom-returns-value-when-set
    (setf (feature-custom :security-gpg :keyserver) "hkps://test")
    (is (string= (feature-custom :security-gpg :keyserver) "hkps://test"))
    (clear-feature-customs))

  (test gpg-custom-returns-nil-when-unset
    (clear-feature-customs)
    (is (null (feature-custom :security-gpg :nonexistent))))

  ;; -----------------------------------------------------------------------
  ;; Firewall tests
  ;; -----------------------------------------------------------------------

  (format t "~&Firewall action structure:~%")

  (test firewall-common-actions-returns-two-actions
    (let ((a (firewall-common-actions)))
      (is (= 2 (length a)))
      (is (eq (getf (first a) :action) :package))
      (is (eq (getf (second a) :action) :service))
      (is (eq (getf (first a) :target) :firewalld))
      (is (string= (getf (second a) :target) "firewalld"))))

  (test firewall-common-actions-defaults-to-system-via
    (is (equal (getf (first (firewall-common-actions)) :via-preference) '(:system))))

  (test firewall-stow-actions-returns-one-stow-action
    (let ((a (firewall-stow-actions)))
      (is (= 1 (length a)))
      (is (eq (getf (first a) :action) :stow))
      (is (string= (getf (first a) :to) "/etc/firewalld/"))))

  (test firewall-files-dir-p-returns-nil-in-test-env
    (is (null (firewall-files-dir-p))))

  (format t "~&Firewall policy zone actions:~%")

  (test firewall-zone-actions-returns-firewall-zone-action
    (let ((a (firewall-zone-actions "home" '(:ssh :dhcpv6-client) :default t)))
      (is (= 1 (length a)))
      (is (eq (getf (first a) :action) :firewall-zone))
      (is (string= (getf (first a) :target) "home"))
      (is (getf (first a) :default))
      (is (equal (getf (first a) :add-services) '(:ssh :dhcpv6-client)))))

  (test firewall-zone-actions-accepts-zone-override
    (let ((a (firewall-zone-actions "home" '(:ssh) :default nil)))
      (is (string= (getf (first a) :target) "home"))
      (is (null (getf (first a) :default)))))

  (test firewall-home-actions-includes-home-zone
    (let ((a (firewall-home-actions)))
      (is (= 1 (length a)))
      (is (string= (getf (first a) :target) "home"))
      (is (member :ssh (getf (first a) :add-services)))
      (is (member :mdns (getf (first a) :add-services)))))

  (test firewall-public-actions-includes-public-zone
    (let ((a (firewall-public-actions)))
      (is (= 1 (length a)))
      (is (string= (getf (first a) :target) "public"))
      (is (member :ssh (getf (first a) :add-services)))
      (is (not (member :http (getf (first a) :add-services))))))

  (test firewall-server-actions-includes-http-https
    (let ((a (firewall-server-actions)))
      (is (= 1 (length a)))
      (is (string= (getf (first a) :target) "public"))
      (is (member :ssh (getf (first a) :add-services)))
      (is (member :http (getf (first a) :add-services)))
      (is (member :https (getf (first a) :add-services)))))

  (format t "~&Firewall custom option fallback:~%")

  (test firewall-custom-returns-value-when-set
    (setf (feature-custom :security-firewall :zone) "FedoraWorkstation")
    (is (string= (feature-custom :security-firewall :zone) "FedoraWorkstation"))
    (clear-feature-customs))

  (test firewall-custom-returns-nil-when-unset
    (clear-feature-customs)
    (is (null (feature-custom :security-firewall :nonexistent))))

  (test firewall-extra-services-merged-via-custom
    (setf (feature-custom :security-firewall :extra-services) '(:https))
    (setf (feature-custom :security-firewall :remove-services) '(:ssh))
    (let ((a (firewall-home-actions)))
      (is (member :https (getf (first a) :add-services)))
      (is (not (member :ssh (getf (first a) :add-services))))
      (clear-feature-customs)))

  ;; Run all collected tests
  (dolist (tst (reverse *tests*))
    (funcall tst))

  ;; Summary
  (let ((total (+ *passed* *failed*)))
    (format t "~&----------------------~%")
    (format t "Results: ~d passed, ~d failed, ~d total~%"
            *passed* *failed* total)
    (values (= *failed* 0) *passed* *failed*)))
