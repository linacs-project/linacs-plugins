;;; src/providers-emacs.lisp
;;;
;;; :emacs provider for the :editor feature with three configuration
;;; modes: clone git repo, stow emacs/ under the asset root, or generate
;;; starter config.

(in-package :linacs-editor)

(define-provider :emacs :for :editor
  :default t
  :description
  "GNU Emacs: clone git repo, stow emacs, or generate starter config"
  (lambda (facts)
    (declare (ignore facts))
    (let* ((config-url  (feature-custom :editor :url))
           (config-dir  "~/.emacs.d")
           (os          (fact :os))
           (display-svr (fact :display-server))
           (package-key (cond
                          ((and (eq os :fedora) (eq display-svr :wayland)) :emacs-pgtk)
                          ((eq os :fedora) :emacs-gtk)
                          (t :emacs)))
           (editor-cmd       "emacs -nw")
           (visual-cmd       (if display-svr "emacs" "emacs -nw"))
           (pager-cmd        "less -R")
           (sudo-editor-cmd  editor-cmd))
      (debug* "editor(emacs): os=~a display-server=~a -> package=~a, url=~a"
              os display-svr package-key config-url)
      (append
        (list
          (list :action :package :target package-key :via :system)
          (list :action :package :target :git :via :system))
        (editor-config-actions
          :config-dir config-dir
          :config-url config-url
          :files-dirname "emacs"
          :generate-fn (lambda ()
                         (list
                           (list :action :copy-file
                                 :to (format nil "~a/early-init.el" config-dir)
                                 :content (render-early-init-el))
                           (list :action :copy-file
                                 :to (format nil "~a/init.el" config-dir)
                                 :content (render-init-el)))))
        (editor-environment-actions
          editor-cmd visual-cmd pager-cmd sudo-editor-cmd)))))
