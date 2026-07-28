;; Example home.lisp snippet using the linacs-virtualisation plugin.

(define-home my-home
  ;; ... other features ...

  ;; Auto-select :kvm-qemu (the default provider)
  (use-feature :virtualisation)

  ;; Explicit provider selection:
  ;; (use-feature :virtualisation :via :kvm-qemu)

  ;; Conditional — only on desktops, skip for headless servers
  ;; (when (fact :desktop)
  ;;   (use-feature :virtualisation))
  )
