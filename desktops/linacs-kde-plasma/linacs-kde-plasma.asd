;;;; linacs-kde-plasma.asd
;;;;
;;;; ASDF system definition for the linacs-kde-plasma plugin:
;;;; :kde-config and :kde-apply action types for KDE Plasma.
;;;;
;;;; The plugin is auto-discovered by LINACS when it is placed under a
;;;; project's plugins/ directory (via discover-project-plugins) or
;;;; registered with ASDF via the usual Quicklisp/source-registry mechanism.
;;;;
;;;; Once loaded, the kde-config and kde-apply macros are usable directly
;;;; in any home definition without a package prefix -- DEFINE-DSL-FORM
;;;; registers them into :linacs.api at load time (no-clobber conflict check
;;;; included).
;;;;
;;;;   (kde-config "kdeglobals" "KDE" "SingleClick" "true")
;;;;   (kde-apply :desktop-theme "breeze-dark")

(defsystem "linacs-kde-plasma"
  :description "LINACS plugin: :kde-config and :kde-apply action types for KDE Plasma"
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
     (:file "kde-plasma")))))

(defsystem "linacs-kde-plasma/test"
  :description "Tests for the linacs-kde-plasma plugin"
  :author "LINACS project"
  :license "MIT"
  :depends-on ("linacs-kde-plasma" "fiveam")
  :components
  ((:module "src"
    :serial t
    :components
    ((:file "test-kde-plasma")))))
