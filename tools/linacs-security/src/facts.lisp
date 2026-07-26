;;;; src/facts.lisp
;;;;
;;;; Hardware security key fact probers.  These detect:
;;;;   *  YubiKey presence via USB vendor ID in /sys
;;;;   *  Any OpenPGP smartcard via gpg --card-status
;;;;
;;;; Both avoid requiring root or external tools beyond what the kernel
;;;; exposes in sysfs (/sys/bus/usb/devices/*/idVendor is world-readable).
;;;;
;;;; Usage:
;;;;   (fact :yubikey-p)     -> T if a Yubico device is connected via USB
;;;;   (fact :smartcard-p)   -> T if gpg --card-status succeeds

(in-package :linacs-security-gpg)

;;; ---------------------------------------------------------------------------
;;; :yubikey-p  --  Yubico USB device detected
;;; ---------------------------------------------------------------------------

(defun probe-yubikey-p ()
  "Probe for any Yubico USB device by scanning /sys/bus/usb/devices/*/idVendor
for Yubico's vendor ID (0x1050).  Iterates subdirectories because the device
entries are symlinks and uiop:directory-files cannot wildcard across them."
  (let ((usb-dir "/sys/bus/usb/devices/"))
    (when (uiop:directory-exists-p usb-dir)
      (some (lambda (subdir)
              (let ((vendor-file (format nil "~aidVendor" subdir)))
                (ignore-errors
                  (string= (string-trim '(#\Newline) (uiop:read-file-line vendor-file))
                           "1050"))))
            (uiop:subdirectories usb-dir)))))

;;; ---------------------------------------------------------------------------
;;; :smartcard-p  --  any OpenPGP smartcard detected
;;; ---------------------------------------------------------------------------

(defun probe-smartcard-p ()
  "Probe for any OpenPGP smartcard using gpg --card-status.
Returns T if gpg is available and reports a card present.
This is intentionally a probe that relies on the gpg binary being
installed — if GnuPG isn't present, there's nothing to configure."
  (ignore-errors
    (zerop (nth-value 2 (uiop:run-program
                          (list "gpg" "--card-status")
                          :output nil :ignore-error-status t)))))

;;; ---------------------------------------------------------------------------
;;; Registration
;;; ---------------------------------------------------------------------------

(register-fact-prober :yubikey-p   #'probe-yubikey-p   "linacs-security-gpg"
  :type 'boolean
  :doc "T when a Yubico USB device (vendor 0x1050) is detected via sysfs")

(register-fact-prober :smartcard-p #'probe-smartcard-p "linacs-security-gpg"
  :type 'boolean
  :doc "T when gpg --card-status reports an OpenPGP smartcard is present")
