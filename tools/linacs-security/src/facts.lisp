;;; src/facts.lisp
;;;
;;; Hardware security key fact probers, plus kernel-hardening environment
;;; probers.
;;;
;;; Hardware:
;;;   *  YubiKey presence via USB vendor ID in /sys
;;;   *  Any OpenPGP smartcard via gpg --card-status
;;;
;;; Kernel environment:
;;;   *  Router / container-runner detection
;;;   *  Browser presence (Chrome/Chromium)
;;;
;;; Note: :container-p is NOT registered here — the core's built-in
;;; prober already covers the same markers (dockerenv, containerenv,
;;; cgroup) and is registered as "linacs-core".
;;;
;;; All avoid requiring root or external tools beyond what the kernel
;;; exposes in sysfs (/sys/bus/usb/devices/*/idVendor is world-readable).
;;;
;;; Usage:
;;;   (fact :yubikey-p)     -> T if a Yubico device is connected via USB
;;;   (fact :smartcard-p)   -> T if gpg --card-status succeeds
;;;   (fact :is-router)     -> T if ip_forward is enabled
;;;   (fact :has-flatpak)   -> T if the flatpak binary is installed
;;;   (fact :has-docker)    -> T if the docker binary is installed
;;;   (fact :has-podman)    -> T if the podman binary is installed
;;;   (fact :has-chrome)    -> T if Google Chrome binary is in PATH
;;;   (fact :has-chromium)  -> T if Chromium binary is in PATH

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
;;; :is-router  --  IPv4 forwarding enabled
;;; ---------------------------------------------------------------------------

(defun probe-is-router ()
  "Probe whether the machine is acting as an IPv4 router
by reading /proc/sys/net/ipv4/ip_forward (world-readable, no root needed)."
  (ignore-errors
    (string= "1" (string-trim '(#\Newline #\Space)
                 (uiop:read-file-string "/proc/sys/net/ipv4/ip_forward")))))

;;; ---------------------------------------------------------------------------
;;; Helper  —  check if a binary exists in PATH
;;; ---------------------------------------------------------------------------

(defun binary-exists-in-path-p (name)
  "Return T if a binary NAME is reachable via PATH."
  (let ((path-dirs (uiop:split-string
                    (or (uiop:getenv "PATH")
                        "/usr/local/bin:/usr/bin:/bin")
                    :separator '(#\:))))
    (some (lambda (dir)
            (let ((full (format nil "~a/~a"
                                (string-right-trim '(#\/) dir) name)))
              (and (uiop:file-exists-p full)
                   ;; file-exists-p returns the truename for files,
                   ;; nil for directories that exist.
                   (not (uiop:directory-pathname-p full)))))
          path-dirs)))

;;; ---------------------------------------------------------------------------
;;; :has-flatpak  --  Flatpak runtime installed
;;; ---------------------------------------------------------------------------

(defun probe-has-flatpak ()
  "Probe whether the flatpak binary is installed."
  (binary-exists-in-path-p "flatpak"))

;;; ---------------------------------------------------------------------------
;;; :has-docker  --  Docker CLI installed
;;; ---------------------------------------------------------------------------

(defun probe-has-docker ()
  "Probe whether the docker binary is installed."
  (binary-exists-in-path-p "docker"))

;;; ---------------------------------------------------------------------------
;;; :has-podman  --  Podman CLI installed
;;; ---------------------------------------------------------------------------

(defun probe-has-podman ()
  "Probe whether the podman binary is installed."
  (binary-exists-in-path-p "podman"))

;;; ---------------------------------------------------------------------------
;;; :has-chrome  --  Google Chrome browser installed
;;; ---------------------------------------------------------------------------

(defun probe-has-chrome ()
  "Probe whether Google Chrome is installed by looking for its binary in PATH."
  (some #'binary-exists-in-path-p
        '("google-chrome" "google-chrome-stable")))

;;; ---------------------------------------------------------------------------
;;; :has-chromium  --  Chromium browser installed
;;; ---------------------------------------------------------------------------

(defun probe-has-chromium ()
  "Probe whether Chromium is installed by looking for its binary in PATH."
  (some #'binary-exists-in-path-p
        '("chromium" "chromium-browser")))

;;; ---------------------------------------------------------------------------
;;; Registration
;;; ---------------------------------------------------------------------------

(register-fact-prober :yubikey-p   #'probe-yubikey-p   "linacs-security-gpg"
  :type 'boolean
  :doc "T when a Yubico USB device (vendor 0x1050) is detected via sysfs")

(register-fact-prober :smartcard-p #'probe-smartcard-p "linacs-security-gpg"
  :type 'boolean
  :doc "T when gpg --card-status reports an OpenPGP smartcard is present")

;; Router
(register-fact-prober :is-router    #'probe-is-router    "linacs-security-gpg"
  :type 'boolean
  :doc "T when net.ipv4.ip_forward is enabled (machine acts as router)")

(register-fact-prober :has-flatpak  #'probe-has-flatpak  "linacs-security-gpg"
  :type 'boolean
  :doc "T when the flatpak binary is in PATH")

(register-fact-prober :has-docker   #'probe-has-docker   "linacs-security-gpg"
  :type 'boolean
  :doc "T when the docker binary is in PATH")

(register-fact-prober :has-podman   #'probe-has-podman   "linacs-security-gpg"
  :type 'boolean
  :doc "T when the podman binary is in PATH")

(register-fact-prober :has-chrome   #'probe-has-chrome   "linacs-security-gpg"
  :type 'boolean
  :doc "T when Google Chrome binary is in PATH")

(register-fact-prober :has-chromium #'probe-has-chromium "linacs-security-gpg"
  :type 'boolean
  :doc "T when Chromium binary is in PATH")
