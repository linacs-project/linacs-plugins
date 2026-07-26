;;;; linacs-security.asd
;;;;
;;;; ASDF system definition for the linacs-security plugin:
;;;; :security feature with :security-gpg sub-feature and providers
;;;; :gpg-default, :gpg-hardened, and :gpg-yubikey.
;;;;
;;;; The plugin is auto-discovered by LINACS via the linacs-* ASDF system
;;;; naming convention.
;;;;
;;;; Once loaded, users can write:
;;;;   (use-feature :security)
;;;; or:
;;;;   (use-feature :security-gpg :via :gpg-yubikey)

(defsystem "linacs-security"
  :description "LINACS plugin: :security feature with GPG management providers"
  :version "1.0.0"
  :author "LINACS project"
  :license "MIT"
  :depends-on ("linacs")
  :serial t
  :components
  ((:module "src"
    :serial t
    :components
     ((:file "package")
     (:file "facts")
     (:file "features")
     (:file "catalogs")
     (:file "providers")))))

(defsystem "linacs-security/test"
  :description "Tests for the linacs-security plugin"
  :author "LINACS project"
  :license "MIT"
  :depends-on ("linacs-security")
  :components
  ((:module "src"
    :serial t
    :components
    ((:file "test-security")))))
