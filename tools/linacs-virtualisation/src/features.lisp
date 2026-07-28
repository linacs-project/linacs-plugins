;;;; src/features.lisp
;;;;
;;;; Feature definition for the :virtualisation umbrella.

(in-package :linacs-virtualisation)

(define-feature :virtualisation
  :description "Virtual machine management: KVM/QEMU with a desktop GUI"
  :tags (:virtualisation :system)
  :provides (:virtualisation)
  :requires nil)
