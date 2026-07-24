;;;; Example LINACS home definition demonstrating the Fedora plugin.
;;;;
;;;; The plugin registers :toolbox and :rpm-ostree as :via handlers for the
;;;; standard :package action, so the core (package ... :via ...) macro
;;;; dispatches to them transparently.

(define-home my-fedora-home
  :traits (:prune-explicitly-disabled)

  ;; Use toolbox for CLI tools -- creates the 'linacs' container automatically.
  ;; Package names are resolved through the :packages catalog (e.g. :rg → ripgrep).
  (package :rg :via :toolbox)
  (package :fd-find :via :toolbox)
  (package :jq :via :toolbox)
  (package :fzf :via :toolbox)

  ;; Use Flatpak for GUI applications (standard :via :flatpak in core)
  (package "org.videolan.VLC" :via :flatpak)
  (package "com.spotify.Client" :via :flatpak)

  ;; Use rpm-ostree for system-level packages (requires reboot)
  (when (fact :rpm-ostree-p)
    (package :docker :via :rpm-ostree)
    (package :podman :via :rpm-ostree))

  ;; Custom container name for different tooling needs
  (package :terraform :via :toolbox :container-name "dev")
  (package :kubectl  :via :toolbox :container-name "dev")

  ;; Mix of methods -- use the best one for each case
  (package :emacs :via :toolbox)                     ; CLI tool (container)
  (package "org.libreoffice.LibreOffice" :via :flatpak)  ; GUI app
  (package "vim" :via :system)                       ; Standard Fedora (dnf)

  ;; Explicitly disable removal
  (package :deprecated-tool :via :rpm-ostree :disabled t))
