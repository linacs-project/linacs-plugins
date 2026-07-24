;;;; src/probe-facts.lisp
;;;;
;;;; Fedora-specific fact probers.  These detect:
;;;;   *  rpm-ostree presence (for Fedora Atomic)
;;;;   *  toolbox (or podman) availability (for containerised CLI tools)
;;;;   *  flatpak availability (for applications)
;;;;
;;;; Usage:
;;;;   (fact :rpm-ostree-p)   -> T if on Fedora with rpm-ostree
;;;;   (fact :toolbox-p)      -> T if toolbox / podman available
;;;;   (fact :flatpak-p)      -> T if flatpak available

(in-package :linacs-fedora)

;;; ---------------------------------------------------------------------------
;;; Small local helper -- /etc/os-release ID parsing (no core export covers
;;; this, and the :os fact isn't available during probing).
;;; ---------------------------------------------------------------------------

(defun read-os-release-id ()
  "Read the ID line from /etc/os-release and return it as a keyword, or
NIL if the file can't be read or doesn't contain ID=."
  (ignore-errors
    (with-open-file (f "/etc/os-release")
      (loop for line = (read-line f nil nil)
            while line
            when (and (>= (length line) 3) (string= line "ID=" :end1 3))
              do (return
                   (intern (string-upcase
                             (string-trim "\"" (subseq line 3)))
                           :keyword))
            finally (return nil)))))

;;; ---------------------------------------------------------------------------
;;; :rpm-ostree-p  --  presence of rpm-ostree on Fedora (atomic or not)
;;; ---------------------------------------------------------------------------

(defun probe-rpm-ostree-p ()
  (and (which "rpm-ostree")
       (let ((id (read-os-release-id)))
         (member id '(:fedora :fedora-atomic)))))

;;; ---------------------------------------------------------------------------
;;; :toolbox-p  --  toolbox or podman available
;;; ---------------------------------------------------------------------------

(defun probe-toolbox-p ()
  (or (which "toolbox")
      (which "podman")))

;;; ---------------------------------------------------------------------------
;;; :flatpak-p  --  flatpak available
;;; ---------------------------------------------------------------------------

(defun probe-flatpak-p ()
  (which "flatpak"))

;;; ---------------------------------------------------------------------------
;;; Registration
;;; ---------------------------------------------------------------------------

(register-fact-prober :rpm-ostree-p #'probe-rpm-ostree-p "linacs-fedora")
(register-fact-prober :toolbox-p    #'probe-toolbox-p    "linacs-fedora")
(register-fact-prober :flatpak-p    #'probe-flatpak-p    "linacs-fedora")
