;;;; Example LINACS home definition demonstrating the :security feature.
;;;;
;;;; The plugin registers :security and :security-gpg features with three
;;;; providers: :gpg-default, :gpg-hardened, and :gpg-yubikey.
;;;;
;;;; Stow mode: if files/gpg/ exists in the project root, the providers
;;;; stow it onto ~/.gnupg/ instead of managing config lines.

(define-home my-secure-home
  :traits (:prune-explicitly-disabled)

  ;; Auto-select the :security-gpg provider
  (use-feature :security)

  ;; Explicit provider
  ;; (use-feature :security-gpg :via :gpg-yubikey)

  ;; Conditional on detected hardware:
  ;;   Probes :yubikey-p (USB vendor ID 0x1050 in sysfs)
  ;;   and :smartcard-p (gpg --card-status) — both registered by this plugin.
  ;; (use-feature :security-gpg
  ;;   :via (cond
  ;;          ((fact :yubikey-p)   :gpg-yubikey)
  ;;          ((fact :smartcard-p) :gpg-yubikey)
  ;;          (t                   :gpg-hardened)))

  ;; Custom package install method (e.g. Fedora Atomic)
  ;; (use-feature :security-gpg :custom (:package-via :toolbox))

  ;; Full customisation
  ;; (use-feature :security-gpg
  ;;   :via :gpg-hardened
  ;;   :custom (:keyserver   "hkps://keys.mailvelope.com"
  ;;            :cache-ttl   300
  ;;            :pinentry    :pinentry-tty
  ;;            :package-via :toolbox))

  ;; Standard LINACS forms compose freely
  (file "~/.ssh/config" :from "ssh/config")
  (authorized-key "deploy" :key "ssh-ed25519 AAAA...")
  (secret "~/.ssh/id_ed25519" :from :pass :path "ssh/id_ed25519" :mode #o600))
