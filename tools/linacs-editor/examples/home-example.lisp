;;;; Example LINACS home definition demonstrating the :editor feature.

(define-home my-editor-home
  ;; Emacs with generated starter config (no emacs/ under the asset root, no :custom url)
  (use-feature :editor :via :emacs)

  ;; Neovim with generated starter config
  ;; (use-feature :editor :via :neovim)

  ;; Emacs config cloned from git
  ;; (use-feature :editor
  ;;   :via :emacs
  ;;   :custom (:url "https://github.com/user/emacs.d.git"))

  ;; Conditional on facts
  ;; (use-feature :editor
  ;;   :via (if (fact :laptop-p) :neovim :emacs))

  ;; Standard forms compose freely
  (package :mg :via :system)
  (file "~/.ssh/config" :from "ssh/config"))
