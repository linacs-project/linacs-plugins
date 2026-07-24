;;;; src/demo-facts.lisp
;;;;
;;;; Standalone demonstration script for the linacs-fedora plugin.

(defpackage :linacs-fedora-demo
  (:use :cl)
  (:import-from :linacs-fedora
    #:probe-rpm-ostree-p
    #:probe-toolbox-p
    #:probe-flatpak-p)
  (:import-from :linacs.core #:fact))

(in-package :linacs-fedora-demo)

(defun demo-facts ()
  "Print current detection status and example usage."
  (format t "~&=== LINACS Fedora Plugin  ---  Facts ===~%")
  (format t "~%  :rpm-ostree-p   ~a~%" (probe-rpm-ostree-p))
  (format t "  :toolbox-p      ~a~%" (probe-toolbox-p))
  (format t "  :flatpak-p      ~a~%" (probe-flatpak-p))

  (format t "~%  (also available via (fact :rpm-ostree-p) etc. inside a home definition)~%")

  (format t "~%=== Example usage snippets ===~%")
  (format t "~%  ;; Default container (linacs) — uses the :packages catalog:")
  (format t "  (package :rg :via :toolbox)           ; installs ripgrep, creates ~/.local/bin/rg")
  (format t "  (package :fd-find :via :toolbox)")
  (format t "~%  ;; Custom container name:")
  (format t "  (package :terraform :via :toolbox :container-name \"dev\")")
  (format t "  (package :kubectl  :via :toolbox :container-name \"dev\")")
  (format t "~%  ;; Custom wrapper name (overrides the default derived from the target):")
  (format t "  (package :ripgrep :via :toolbox :as \"rg\")")
  (format t "~%  ;; rpm-ostree (requires reboot):")
  (format t "  (package :docker :via :rpm-ostree)")
  (format t "  (package :podman :via :rpm-ostree)~%"))

(demo-facts)
