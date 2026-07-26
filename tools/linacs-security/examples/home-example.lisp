;;;; Example LINACS home definition demonstrating the :security feature
;;;; family: GPG, firewall, and kernel hardening.
;;;;
;;;; The plugin registers :security (umbrella), :security-gpg,
;;;; :security-firewall, and :security-kernel with providers for each.

(define-home my-secure-home
  :traits (:prune-explicitly-disabled)

  ;; ─── GPG ─────────────────────────────────────────────────────────

  ;; Umbrella — enables GPG + firewall with default providers
  ;; (use-feature :security)

  ;; Or select each sub-feature explicitly
  ;; (use-feature :security-gpg :via :gpg-yubikey)
  (use-feature :security-gpg :via (if (fact :yubikey-p) :gpg-yubikey :gpg-hardened))

  ;; GPG with custom options
  ;; (use-feature :security-gpg
  ;;   :via :gpg-hardened
  ;;   :custom (:keyserver   "hkps://keys.mailvelope.com"
  ;;            :cache-ttl   300
  ;;            :pinentry    :pinentry-tty
  ;;            :package-via :toolbox))

  ;; ─── Firewall ────────────────────────────────────────────────────

  (use-feature :security-firewall :via :firewall-home)

  ;; Firewall conditional on facts
  ;; (use-feature :security-firewall
  ;;   :via (if (fact :laptop-p) :firewall-public :firewall-home))

  ;; Firewall with custom zone and services
  ;; (use-feature :security-firewall
  ;;   :via :firewall-home
  ;;   :custom (:zone           "FedoraWorkstation"
  ;;            :extra-services  (:https)
  ;;            :remove-services (:samba-client)))

  ;; Individual port rules compose with provider policy
  ;; (use-feature :security-firewall :via :firewall-home)
  ;; (:action :firewall :target "8080" :protocol "tcp" :allow t)

  ;; ─── Kernel hardening (last — sysctls take effect immediately) ──
  (use-feature :security-kernel)

  ;; Custom override — user-level beats provider-level automatically:
  ;; (sysctl "kernel.perf_event_paranoid" :value 2)

  ;; On machines with perf monitoring tools, allow unprivileged perf:
  ;; (when (fact :perf-p)
  ;;   (use-feature :security-kernel)
  ;;   (sysctl "kernel.perf_event_paranoid" :value 2))

  ;; ─── Standard LINACS forms compose freely ────────────────────────
  (file "~/.ssh/config" :from "ssh/config")
  (authorized-key "deploy" :key "ssh-ed25519 AAAA...")
  (secret "~/.ssh/id_ed25519" :from :pass :path "ssh/id_ed25519" :mode #o600))
