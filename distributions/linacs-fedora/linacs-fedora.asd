;;;; linacs-fedora.asd
;;;;
;;;; ASDF system definition for the linacs-fedora distribution plugin:
;;;; Provides the :rpm-ostree :via handler for the :package action type
;;;; on Fedora Atomic Desktops.  This is a distribution-specific plugin,
;;;; not part of LINACS core.
;;;;
;;;; Note: :toolbox, :podman, :flatpak, and :appimage are core :via
;;;; handlers since v1.1.0 -- this plugin covers only :rpm-ostree.
;;;;
;;;; Usage:
;;;;   The plugin is automatically loaded by LINACS's discovery mechanism
;;;;   when it detects a system with rpm-ostree installed.  Once loaded,
;;;;   the :rpm-ostree :via option becomes available for use in any
;;;;   LINACS home definition.
;;;;
;;;;   Example:
;;;;     (package :docker :via :rpm-ostree)
;;;;
;;;; No explicit installation required - just run LINACS and the plugin
;;;; will be discovered and loaded automatically.

(defsystem "linacs-fedora"
  :description "LINACS distribution plugin: :dnf-copr repository method and :rpm-ostree :via handler for :package on Fedora"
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
     (:file "probe-facts")
     (:file "fedora")
     (:file "repositories")))))

(defsystem "linacs-fedora/test"
  :description "Tests for the linacs-fedora plugin"
  :author "LINACS project"
  :license "MIT"
  :depends-on ("linacs-fedora" "fiveam")
  :components
  ((:module "src"
    :serial t
    :components
    ((:file "test-fedora")))))
