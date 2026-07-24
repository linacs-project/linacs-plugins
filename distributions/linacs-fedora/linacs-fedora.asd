;;;; linacs-fedora.asd
;;;;
;;;; ASDF system definition for the linacs-fedora distribution plugin:
;;;; Provides :toolbox and :rpm-ostree :via handlers for the :package
;;;; action type on Fedora and Fedora Atomic Desktops.  This is a
;;;; distribution-specific plugin, not part of LINACS core.
;;;;
;;;; Usage:
;;;;   The plugin is automatically loaded by LINACS's discovery mechanism
;;;;   when it detects a system with toolbox/podman/rpm-ostree installed.
;;;;   Once loaded, the :toolbox and :rpm-ostree :via options become
;;;;   available for use in any LINACS home definition.
;;;;
;;;;   Example:
;;;;     (package :emacs :via :toolbox)
;;;;     (package :docker :via :rpm-ostree)
;;;;
;;;; No explicit installation required - just run LINACS and the plugin
;;;; will be discovered and loaded automatically.

(defsystem "linacs-fedora"
  :description "LINACS distribution plugin: :toolbox and :rpm-ostree :via handlers for :package on Fedora and Fedora Atomic Desktops"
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
     (:file "fedora")))))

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
