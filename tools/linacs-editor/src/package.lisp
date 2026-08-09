;;; src/package.lisp
;;;;
;;;; Package definition for the linacs-editor plugin. Defines its own
;;;; package (not :linacs.core) and gets its entire surface from
;;;; :linacs.api -- the stable, documented public API package -- rather
;;;; than hand-importing from :linacs.core. (:use :cl :linacs.api) never
;;;; conflicts with CL because :linacs.api deliberately does NOT export
;;;; the two DSL macros that shadow CL names (PACKAGE, DIRECTORY).

(defpackage :linacs-editor
  (:use :cl :linacs.api)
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
