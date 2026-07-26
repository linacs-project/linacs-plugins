;;; linacs-editor.asd

(asdf:defsystem "linacs-editor"
  :description "LINACS editor plugin: Emacs and Neovim providers with clone/stow/generate config modes"
  :author "linacs-project"
  :license "MIT"
  :depends-on (:linacs)
  :serial t
  :components ((:module "src"
                :components ((:file "package")
                             (:file "features")
                             (:file "catalogs")
                             (:file "helpers")
                             (:file "templates-emacs")
                             (:file "templates-neovim")
                             (:file "providers-emacs")
                             (:file "providers-neovim")
                             (:file "hooks")))))
