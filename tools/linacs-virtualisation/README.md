# linacs-virtualisation

LINACS plugin: virtual machine management with KVM/QEMU and desktop GUI.

## Feature

`(use-feature :virtualisation)`

## Providers

| Provider | Key | Default | Description |
|----------|-----|---------|-------------|
| KVM/QEMU | `:kvm-qemu` | ✓ | KVM hypervisor with libvirt and a desktop VM manager |

## Desktop GUI Selection

The `:kvm-qemu` provider selects the VM GUI based on the `:desktop` fact:

| Desktop fact | GUI installed                   |
|-------------|---------------------------------|
| GNOME       | `virt-manager` + `gnome-boxes`  |
| KDE / Other | `virt-manager`                  |
| Headless    | `virt-manager` (install only)   |

## Example

```lisp
(define-home my-home
  (use-feature :virtualisation)
  (use-feature :virtualisation :via :kvm-qemu))
```

## Requirements

- Linux with KVM-capable CPU (most Intel/AMD CPUs since ~2010)
- Root access via sudo (for package installs, service management, group membership)
