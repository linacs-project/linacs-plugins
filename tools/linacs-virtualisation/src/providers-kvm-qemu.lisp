;;;; src/providers-kvm-qemu.lisp
;;;;
;;;; Provider for the :virtualisation feature: KVM/QEMU with desktop GUI.
;;;;
;;;; Uses the :desktop fact to choose the VM GUI:
;;;;   - GNOME  → virt-manager + gnome-boxes
;;;;   - KDE    → virt-manager
;;;;   - other  → virt-manager
;;;;   - nil    → virt-manager (headless — GUI still installed in case
;;;;              the user later connects via Remote Viewer)
;;;;
;;;; Additional actions:
;;;;   - Enable and start libvirtd
;;;;   - Add the current user to the libvirt and kvm groups

(in-package :linacs-virtualisation)

(define-provider :kvm-qemu :for :virtualisation
  :default t
  (lambda (facts)
    (let* ((desktop (getf facts :desktop))
           (user (getf facts :current-user))
           (actions (list
                     (list :action :package :target :qemu
                           :description "QEMU system emulator")
                     (list :action :package :target :libvirt
                           :description "Libvirt daemon")
                     (list :action :package :target :ovmf
                           :description "UEFI firmware for VMs")
                     (list :action :package :target :virt-manager
                           :description "Desktop VM manager")
                     (list :action :service :target "libvirtd"
                           :enabled t :running t
                           :description "Libvirt virtualisation daemon")
                     (list :action :membership :target user
                           :groups '("libvirt" "kvm")
                           :description (format nil "Add ~a to libvirt and kvm groups" user)))))
      (if (eq desktop :gnome)
          (cons (list :action :package :target :gnome-boxes
                      :description "GNOME Boxes VM client")
                actions)
          actions))))
