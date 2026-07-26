;;;; linacs-security.asd
;;;;
;;;; ASDF system definition for the linacs-security plugin:
;;;; :security umbrella with :security-gpg and :security-firewall
;;;; sub-features.
;;;;
;;;; GPG providers: :gpg-default, :gpg-hardened, :gpg-yubikey
;;;; Firewall providers: :firewall-home, :firewall-public, :firewall-server
;;;;
;;;; The plugin is auto-discovered by LINACS via the linacs-* ASDF system
;;;; naming convention.
;;;;
;;;; Once loaded, users can write:
;;;;   (use-feature :security)

(defsystem "linacs-security"
  :description "LINACS plugin: :security feature with GPG and firewall management"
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
      (:file "actions-firewall")
      (:file "providers-gpg")
      (:file "providers-firewall")
      (:file "providers-kernel")))))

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
