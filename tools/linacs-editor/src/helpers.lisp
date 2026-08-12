;;; src/helpers.lisp
;;;
;;; Shared helpers for the :emacs and :neovim providers.

(in-package :linacs-editor)

(defun files-subdir-exists-p (name)
  "Check whether NAME/ exists under the asset root.
Resolves against *asset-root* -- bound to the resolved asset root (default:
the -C/--root value) by the pipeline while providers run -- so it works even
when linacs is invoked from a different cwd. Falls back to the current
directory if not bound."
  (ignore-errors
    (uiop:directory-exists-p
      (merge-pathnames (make-pathname :directory (list :relative name))
                       (uiop:ensure-directory-pathname *asset-root*)))))

(defun editor-config-actions (&key config-dir config-url files-dirname generate-fn)
  "Return actions for an editor's configuration, choosing among three modes:
  1. :custom giturl set  --  :clone the repo to CONFIG-DIR
  2. FILES-DIRNAME/ exists under the asset root  --  :stow it to ~
  3. otherwise  --  call GENERATE-FN (a thunk returning action plists)"
  (cond
    (config-url
     (list (list :action :clone :target config-dir :url config-url
                 :depends-on (list (cons :package (cons :system :git))))))
    ((files-subdir-exists-p files-dirname)
     (list (list :action :stow :target files-dirname)))
    (t
     (append
       (list (list :action :ensure-dir :target config-dir :mode #o755))
       (funcall generate-fn)))))

(defun editor-environment-actions (editor visual pager sudo-editor)
  "Return actions to set EDITOR/VISUAL/PAGER/SUDO_EDITOR via
~/.config/environment.d/20-editor.conf."
  (list
    (list :action :ensure-dir :target "~/.config/environment.d" :mode #o755)
    (list :action :config-lines :target "~/.config/environment.d/20-editor.conf"
          :ensure (list (format nil "EDITOR=~a" editor)
                        (format nil "VISUAL=~a" visual)
                        (format nil "PAGER=~a" pager)
                        (format nil "SUDO_EDITOR=~a" sudo-editor)))))
