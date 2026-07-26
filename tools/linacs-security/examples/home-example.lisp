;;;; Example LINACS home definition demonstrating the :security feature.
;;;;
;;;; The plugin registers :security (umbrella), :security-gpg, and
;;;; :security-firewall with providers for each.

(define-home my-secure-home
  :traits (:prune-explicitly-disabled)

  ;; Umbrella — enables GPG + firewall with default providers
  (use-feature :security)

  ;; Or select each sub-feature explicitly
  ;; (use-feature :security-gpg :via :gpg-yubikey)
  ;; (use-feature :security-firewall :via :firewall-home)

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

  ;; GPG with custom options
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
