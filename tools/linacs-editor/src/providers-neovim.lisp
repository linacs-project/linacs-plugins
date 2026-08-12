;;; src/providers-neovim.lisp
;;;
;;; :neovim provider for the :editor feature with three configuration
;;; modes: clone git repo, stow nvim/ under the asset root, or generate
;;; starter init.lua.

(in-package :linacs-editor)

(define-provider :neovim :for :editor
  :description
  "Neovim: clone git repo, stow nvim, or generate starter init.lua"
  (lambda (facts)
    (declare (ignore facts))
    (let* ((config-url      (feature-custom :editor :url))
           (config-dir      "~/.config/nvim")
           (editor-cmd      "nvim")
           (visual-cmd      "nvim")
           (pager-cmd       "less -R")
           (sudo-editor-cmd editor-cmd))
      (debug* "editor(neovim): url=~a" config-url)
      (append
        (list (list :action :package :target :neovim :via :system))
        (editor-config-actions
          :config-dir config-dir
          :config-url config-url
          :files-dirname "nvim"
          :generate-fn (lambda ()
                         (list
                           (list :action :copy-file
                                 :to (format nil "~a/init.lua" config-dir)
                                 :content (render-neovim-init-lua)))))
        (editor-environment-actions
          editor-cmd visual-cmd pager-cmd sudo-editor-cmd)))))
