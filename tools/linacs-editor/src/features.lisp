;;; src/features.lisp

(in-package :linacs-editor)

(define-feature :editor
  :description "Text editor: Emacs or Neovim with clone, stow, or generate configuration modes"
  :tags (:core :editing)
  :provides (:editor)
  :requires nil)
