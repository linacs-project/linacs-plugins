;;;; src/catalogs.lisp
;;;;
;;;; Catalog entries for :virtualisation providers.
;;;;
;;;; Package names differ by distribution; these entries let the
;;;; KVM/QEMU provider stay distro-agnostic.

(in-package :linacs-virtualisation)

(register-catalog :packages :qemu
  '((:fedora . "qemu-kvm") (:arch . "qemu-full")
    (:ubuntu . "qemu-kvm") (:debian . "qemu-system-x86")))
(register-catalog :packages :libvirt
  '((:fedora . "libvirt") (:arch . "libvirt")
    (:ubuntu . "libvirt-daemon-system")
    (:debian . "libvirt-daemon-system")))
(register-catalog :packages :virt-manager
  '((:fedora . "virt-manager") (:arch . "virt-manager")
    (:ubuntu . "virt-manager") (:debian . "virt-manager")))
(register-catalog :packages :gnome-boxes
  '((:fedora . "gnome-boxes") (:arch . "gnome-boxes")
    (:ubuntu . "gnome-boxes") (:debian . "gnome-boxes")))
(register-catalog :packages :ovmf
  '((:fedora . "edk2-ovmf") (:arch . "edk2-ovmf")
    (:ubuntu . "ovmf") (:debian . "ovmf")))
