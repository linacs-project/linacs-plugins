;;;; linacs-virtualisation.asd
;;;;
;;;; ASDF system definition for the linacs-virtualisation plugin:
;;;; :virtualisation umbrella feature with KVM/QEMU providers.
;;;;
;;;; The plugin is auto-discovered by LINACS via the linacs-* ASDF system
;;;; naming convention.
;;;;
;;;; Once loaded, users can write:
;;;;   (use-feature :virtualisation)
;;;;   (use-feature :virtualisation :via :kvm-qemu)

(defsystem "linacs-virtualisation"
  :description "LINACS plugin: :virtualisation feature with KVM/QEMU desktop virtualisation"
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
      (:file "actions-group")
      (:file "providers-kvm-qemu")))))

(defsystem "linacs-virtualisation/test"
  :description "Tests for the linacs-virtualisation plugin"
  :author "LINACS project"
  :license "MIT"
  :depends-on ("linacs-virtualisation")
  :components
  ((:module "src"
    :serial t
    :components
    ((:file "test-virtualisation")))))
