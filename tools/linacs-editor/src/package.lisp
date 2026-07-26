;;; src/package.lisp

(defpackage :linacs-editor
  (:use :cl)
  (:import-from :linacs.core
    #:action #:action-source-label #:action-target #:action-type
    #:define-feature #:define-provider
    #:expand-home #:fact #:feature-custom
    #:register-catalog #:register-pipeline-hook)
  (:import-from :linacs.log
    #:info #:debug*)
  (:export
    ;; Helpers
    #:editor-config-actions
    #:editor-environment-actions
    #:files-subdir-exists-p
    ;; Emacs templates
    #:render-early-init-el
    #:render-init-el
    ;; Neovim templates
    #:render-neovim-init-lua))
