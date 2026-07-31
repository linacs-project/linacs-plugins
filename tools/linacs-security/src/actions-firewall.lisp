;;;; src/actions-firewall.lisp
;;;;
;;;; The :firewall-zone action type: configure a firewalld zone and its
;;;; allowed services.  Replaces multiple :command actions with a single,
;;;; idempotent, testable action type.
;;;;
;;;; Usage:
;;;;   (:action :firewall-zone :target "FedoraWorkstation"
;;;;            :default t
;;;;            :add-services (:ssh :dhcpv6-client :samba-client))
;;;;
;;;;   (:action :firewall-zone :target "public"
;;;;            :add-services (:ssh :http :https))

(in-package :linacs-security-gpg)

;;; ---------------------------------------------------------------------------
;;; Helpers
;;; ---------------------------------------------------------------------------

(defun firewall-cmd (&rest args)
  "Run firewall-cmd with ARGS, returning (values exit-code stdout).
Signals an error if firewall-cmd is not available."
  (let ((command (list* "firewall-cmd" args)))
    (uiop:run-program command :output '(:string :stripped t)
                      :ignore-error-status t)))

(defun firewall-current-default-zone ()
  "Return the current default zone name as a string."
  (nth-value 1 (firewall-cmd "--get-default-zone")))

(defun firewall-service-in-zone-p (zone service)
  "Return T if SERVICE is already in ZONE."
  (zerop (nth-value 2 (firewall-cmd "--zone" zone "--query-service"
                                    (string-downcase (string service))))))

(defun firewall-services-to-add (zone services)
  "Return the subset of SERVICES not already present in ZONE."
  (remove-if (lambda (s) (firewall-service-in-zone-p zone s)) services))

;;; ---------------------------------------------------------------------------
;;; Executor
;;; ---------------------------------------------------------------------------

(defun execute-firewall-zone (action &key mode)
  (let* ((zone (string (action-target action)))
         (set-default-p (getf action :default))
         (services (getf action :add-services))
         (current-default (ignore-errors (firewall-current-default-zone)))
         (needs-default-change (and set-default-p
                                    current-default
                                    (not (string= current-default zone))))
         (services-to-add (ignore-errors (firewall-services-to-add zone services)))
         (changed (or needs-default-change services-to-add)))
    (case mode
      (:check
       (report (if changed :would-change :unchanged)
               :target zone
               :current (list :default-zone current-default)
               :desired (if changed
                            (list :default-zone (when set-default-p zone)
                                  :add-services services-to-add)
                            :unchanged)))
      (:apply
       (when changed
         (when needs-default-change
           (run-privileged (list "firewall-cmd" "--set-default-zone" zone)))
         (dolist (svc services-to-add)
           (run-privileged
             (list "firewall-cmd" "--permanent" "--zone" zone
                   "--add-service" (string-downcase (string svc)))))
         (run-privileged (list "firewall-cmd" "--reload")))
       (report (if changed :changed :unchanged) :target zone))
      (:remove
       (dolist (svc services)
         (run-privileged
           (list "firewall-cmd" "--permanent" "--zone" zone
                 "--remove-service" (string-downcase (string svc)))))
       (run-privileged (list "firewall-cmd" "--reload"))
       (report :removed :target zone)))))

;;; ---------------------------------------------------------------------------
;;; Registration
;;; ---------------------------------------------------------------------------

(register-action-type :firewall-zone #'execute-firewall-zone
  :description "Configure a firewalld zone: set as default, add services")
(register-sudo-requiring-action-type :firewall-zone)
