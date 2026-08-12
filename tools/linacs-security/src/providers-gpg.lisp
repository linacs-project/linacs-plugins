;;;; src/providers.lisp
;;;;
;;;; Providers for the :security-gpg feature.  Each provider detects whether
;;;; gpg/ exists under the asset root (default: the project root) and
;;;; switches accordingly:
;;;;
;;;;   Stow mode (gpg/ exists):
;;;;     - Install gnupg package
;;;;     - Ensure ~/.gnupg/ exists with mode 700
;;;;     - Stow gpg/ onto ~/.gnupg/
;;;;
;;;;   Config-lines mode (no gpg/):
;;;;     - Install gnupg package
;;;;     - Ensure ~/.gnupg/ exists with mode 700
;;;;     - Ensure specific config lines in gpg.conf and gpg-agent.conf
;;;;
;;;; All config values have per-provider defaults and may be overridden
;;;; via :custom in the use-feature form.  See README.md for the full
;;;; list of custom keys.

(in-package :linacs-security-gpg)

;;; --- Custom option reader ------------------------------------------------

(defun gpg-custom (key &optional default)
  "Read a :custom option from the use-feature, falling back to DEFAULT."
  (or (feature-custom :security-gpg key) default))

;;; --- Project state helpers -----------------------------------------------

(defun gpg-files-dir-p ()
  "True when gpg/ exists as a directory under the asset root (default: the
project root; a home may lift it via :asset-root)."
  (uiop:directory-exists-p
    (merge-pathnames "gpg/" (uiop:ensure-directory-pathname *asset-root*))))

(defun gpg-common-actions ()
  "Actions shared by all GPG providers regardless of mode.
Package :via method can be overridden via :custom:
  (use-feature :security-gpg :custom (:package-via :toolbox))"
  (let ((package-via (gpg-custom :package-via :system)))
    (list
      (list :action :package :target :gnupg :via-preference (list package-via))
      (list :action :ensure-dir :target "~/.gnupg/" :mode #o700))))

(defun gpg-stow-actions ()
  "Actions for stow mode: symlink gpg/ onto ~/.gnupg/."
  (list
    (list :action :stow :target "gpg" :to "~/.gnupg/")))

;;; --- Config-line helpers -------------------------------------------------

(defun gpg-pinentry-path (pinentry-key)
  "Resolve a pinentry catalog key to its binary path for the current distro."
  (catalog-lookup :gpg-pinentry pinentry-key (fact :os)))

(defun gpg-conf-ensure (&key
                          provider-extra-lines
                          (keyserver        (gpg-custom :keyserver        "hkps://keys.openpgp.org"))
                          (cipher-pref      (gpg-custom :cipher-preference "AES256 AES192 AES"))
                          (digest-pref      (gpg-custom :digest-preference "SHA512 SHA384 SHA256"))
                          (cert-digest      (gpg-custom :cert-digest-algo  "SHA512"))
                          (keyid-fmt        (gpg-custom :keyid-format      "0xlong"))
                          (with-fp          (gpg-custom :with-fingerprint  t))
                          (extra-custom     (gpg-custom :extra-gpg-conf    nil)))
  "Build the :ensure list for gpg.conf.  Every keyword argument may be
overridden via :custom in use-feature; PROVIDER-EXTRA-LINES are additional
lines a specific provider always adds (hardened s2k, yubikey reader-port)."
  (let ((lines (list
                 (format nil "keyserver ~a" keyserver)
                 (format nil "personal-cipher-preferences ~a" cipher-pref)
                 (format nil "personal-digest-preferences ~a" digest-pref)
                 (format nil "cert-digest-algo ~a" cert-digest)
                 (format nil "keyid-format ~a" keyid-fmt)
                 "require-cross-certification")))
    (when with-fp
      (push "with-fingerprint" lines))
    (append (nreverse lines)
            provider-extra-lines
            extra-custom)))

(defun gpg-agent-conf-ensure (&key
                                provider-extra-lines
                                (cache-ttl       (gpg-custom :cache-ttl       600))
                                (max-cache-ttl   (gpg-custom :max-cache-ttl   (* 12 cache-ttl)))
                                (pinentry-key    (gpg-custom :pinentry        :pinentry-curses))
                                (extra-custom    (gpg-custom :extra-gpg-agent-conf nil)))
  "Build the :ensure list for gpg-agent.conf.  Every keyword argument may be
overridden via :custom in use-feature; PROVIDER-EXTRA-LINES are additional
lines a specific provider always adds."
  (append
    (list
      (format nil "default-cache-ttl ~d" cache-ttl)
      (format nil "max-cache-ttl ~d" max-cache-ttl)
      (format nil "pinentry-program ~a" (gpg-pinentry-path pinentry-key)))
    provider-extra-lines
    extra-custom))

;;; --- Provider config line sets ------------------------------------------

(defun gpg-default-config-lines ()
  "Config lines for the :gpg-default provider."
  (list
    (list :action :config-lines :target "~/.gnupg/gpg.conf"
          :ensure (gpg-conf-ensure))
    (list :action :config-lines :target "~/.gnupg/gpg-agent.conf"
          :ensure (gpg-agent-conf-ensure))))

(defun gpg-hardened-config-lines ()
  "Config lines for the :gpg-hardened provider."
  (list
    (list :action :config-lines :target "~/.gnupg/gpg.conf"
          :ensure (gpg-conf-ensure
                    :provider-extra-lines
                    (list
                      "s2k-count 65011712"
                      "s2k-digest-algo SHA512"
                      "no-emit-version"
                      "no-comments")))
    (list :action :config-lines :target "~/.gnupg/gpg-agent.conf"
          :ensure (gpg-agent-conf-ensure
                    :cache-ttl 60
                    :max-cache-ttl 300))))

(defun gpg-yubikey-config-lines ()
  "Config lines for the :gpg-yubikey provider."
  (list
    (list :action :config-lines :target "~/.gnupg/gpg.conf"
          :ensure (gpg-conf-ensure
                    :provider-extra-lines
                    (list
                      "s2k-count 65011712"
                      "s2k-digest-algo SHA512"
                      "no-emit-version"
                      "no-comments"
                      "reader-port Yubico YubiKey"
                      "disable-ccid")))
    (list :action :config-lines :target "~/.gnupg/gpg-agent.conf"
          :ensure (gpg-agent-conf-ensure
                    :cache-ttl 60
                    :max-cache-ttl 300))))

;;; --- Umbrella provider ----------------------------------------------------

(define-provider :security-default :for :security
  :default t
  :description "Umbrella provider for :security — no actions of its own"
  (lambda (facts)
    (declare (ignore facts))
    nil))

;;; --- Provider bodies (mode switching) -----------------------------------

(defun gpg-provider-body (config-lines-fn)
  "Common body for all GPG providers: stow mode if gpg/ exists under the
asset root, otherwise config-lines mode using CONFIG-LINES-FN."
  (if (gpg-files-dir-p)
      (append (gpg-common-actions) (gpg-stow-actions))
      (append (gpg-common-actions) (funcall config-lines-fn))))

(define-provider :gpg-default :for :security-gpg
  :default t
  :description "GnuPG with sensible defaults: standard ciphers, 10m cache, OpenPGP keyserver"
  (lambda (facts)
    (declare (ignore facts))
    (gpg-provider-body #'gpg-default-config-lines)))

(define-provider :gpg-hardened :for :security-gpg
  :description "GnuPG hardened: strong s2k parameters, short 1m cache, no version/comments"
  (lambda (facts)
    (declare (ignore facts))
    (gpg-provider-body #'gpg-hardened-config-lines)))

(define-provider :gpg-yubikey :for :security-gpg
  :description "GnuPG with YubiKey/smartcard support: reader-port, disable-ccid, hardened settings"
  (lambda (facts)
    (declare (ignore facts))
    (gpg-provider-body #'gpg-yubikey-config-lines)))
