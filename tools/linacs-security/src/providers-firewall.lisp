;;;; src/providers-firewall.lisp
;;;;
;;;; Providers for the :security-firewall feature.  Each provider detects
;;;; whether firewalld/ exists under the asset root (default: the project
;;;; root) and switches accordingly:
;;;;
;;;;   Stow mode (firewalld/ exists):
;;;;     - Install firewalld package
;;;;     - Enable and start firewalld.service
;;;;     - Stow firewalld/ onto /etc/firewalld/
;;;;
;;;;   Policy mode (no firewalld/):
;;;;     - Install firewalld package
;;;;     - Enable and start firewalld.service
;;;;     - Set default zone and add allowed services via :firewall-zone
;;;;
;;;; All service lists have per-provider defaults and may be overridden
;;;; via :custom in the use-feature form.

(in-package :linacs-security-gpg)

;;; --- Custom option reader ------------------------------------------------

(defun firewall-custom (key &optional default)
  "Read a :custom option from the use-feature, falling back to DEFAULT."
  (or (feature-custom :security-firewall key) default))

;;; --- Project state helpers -----------------------------------------------

(defun firewall-files-dir-p ()
  "True when firewalld/ exists as a directory under the asset root
(default: the project root; a home may lift it via :asset-root)."
  (uiop:directory-exists-p
    (merge-pathnames "firewalld/" (uiop:ensure-directory-pathname *asset-root*))))

(defun firewall-common-actions ()
  "Actions shared by all firewall providers regardless of mode.
Package :via method can be overridden via :custom:
  (use-feature :security-firewall :custom (:package-via :toolbox))"
  (let ((package-via (firewall-custom :package-via :system)))
    (list
      (list :action :package :target :firewalld :via-preference (list package-via))
      (list :action :service :target "firewalld" :enabled t :running t))))

(defun firewall-stow-actions ()
  "Actions for stow mode: symlink firewalld/ onto /etc/firewalld/."
  (list
    (list :action :stow :target "firewalld" :to "/etc/firewalld/")))

;;; --- Policy helpers ------------------------------------------------------

(defun firewall-zone-actions (zone-name services &key default)
  "Build a :firewall-zone action for ZONE-NAME with the given SERVICES.
DEFAULT (default t) sets it as the default zone.
Extra services and removed services can be injected via :custom."
  (let* ((extra (firewall-custom :extra-services nil))
         (remove (firewall-custom :remove-services nil))
         (zone-override (firewall-custom :zone nil))
         (effective-zone (or zone-override zone-name))
         (all-services (remove-if (lambda (s) (member s remove))
                                  (append services extra))))
    (list
      (list :action :firewall-zone :target effective-zone
            :default default
            :add-services all-services))))

;;; --- Provider action sets ------------------------------------------------

(defun firewall-home-actions ()
  "Actions for the :firewall-home provider.
Zone: home, Services: ssh, dhcpv6-client, mdns, samba-client."
  (firewall-zone-actions "home"
    '(:ssh :dhcpv6-client :mdns :samba-client)
    :default t))

(defun firewall-public-actions ()
  "Actions for the :firewall-public provider.
Zone: public, Services: ssh only."
  (firewall-zone-actions "public"
    '(:ssh)
    :default t))

(defun firewall-server-actions ()
  "Actions for the :firewall-server provider.
Zone: public, Services: ssh, http, https."
  (firewall-zone-actions "public"
    '(:ssh :http :https)
    :default t))

;;; --- Provider bodies (mode switching) ------------------------------------

(defun firewall-provider-body (policy-actions-fn)
  "Common body for all firewall providers: stow mode if firewalld/ exists
under the asset root, otherwise policy mode using POLICY-ACTIONS-FN."
  (if (firewall-files-dir-p)
      (append (firewall-common-actions) (firewall-stow-actions))
      (append (firewall-common-actions) (funcall policy-actions-fn))))

;;; --- Provider registrations ----------------------------------------------

(define-provider :firewall-home :for :security-firewall
  :default t
  :description "Home/workstation firewall: home zone, DHCP/mDNS/SSH/samba permitted"
  (lambda (facts)
    (declare (ignore facts))
    (firewall-provider-body #'firewall-home-actions)))

(define-provider :firewall-public :for :security-firewall
  :description "Public/restrictive firewall: public zone, SSH only"
  (lambda (facts)
    (declare (ignore facts))
    (firewall-provider-body #'firewall-public-actions)))

(define-provider :firewall-server :for :security-firewall
  :description "Server firewall: public zone, SSH/HTTP/HTTPS permitted"
  (lambda (facts)
    (declare (ignore facts))
    (firewall-provider-body #'firewall-server-actions)))
