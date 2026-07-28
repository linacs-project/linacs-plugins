;;;; src/facts.lisp
;;;;
;;;; Fact probers for the linacs-virtualisation plugin.
;;;;
;;;;   :desktop  —  Keyword identifying the running desktop
;;;;               environment (:gnome, :kde, :other), or
;;;;               nil if none is detected (headless/SSH).
;;;;   :current-user         —  String name of the calling user.

(in-package :linacs-virtualisation)

;;; ---------------------------------------------------------------------------
;;; :desktop-environment
;;; ---------------------------------------------------------------------------

(defun probe-desktop-environment ()
  "Probe the active desktop environment from $XDG_CURRENT_DESKTOP.

Returns :GNOME, :KDE, :XFCE, :SWAY, :HYPRLAND, or a generic :OTHER for any
recognizable desktop; returns NIL if the variable is unset (headless/SSH)."
  (let* ((raw (uiop:getenv "XDG_CURRENT_DESKTOP"))
         (desktop (and raw (string-trim '(#\Space) raw))))
    (when (and desktop (plusp (length desktop)))
      (cond
        ((search "GNOME" desktop :test #'char-equal)    :gnome)
        ((search "KDE" desktop :test #'char-equal)      :kde)
        ((search "XFCE" desktop :test #'char-equal)     :xfce)
        ((search "SWAY" desktop :test #'char-equal)     :sway)
        ((search "Hyprland" desktop :test #'char-equal) :hyprland)
        ((search "i3" desktop :test #'char-equal)       :i3)
        (t                                              :other)))))

;;; ---------------------------------------------------------------------------
;;; :current-user
;;; ---------------------------------------------------------------------------

(defun probe-current-user ()
  "Return the non-root calling username — SUDO_USER if elevated, else USER."
  (or (uiop:getenv "SUDO_USER")
      (uiop:getenv "USER")
      "unknown"))

;;; ---------------------------------------------------------------------------
;;; Registration
;;; ---------------------------------------------------------------------------

(register-fact-prober :desktop #'probe-desktop-environment
  "linacs-virtualisation"
  :type '(or null (member :gnome :kde :xfce :sway :hyprland :i3 :other))
  :doc "Desktop environment from $XDG_CURRENT_DESKTOP, or nil if headless/SSH")

(register-fact-prober :current-user #'probe-current-user
  "linacs-virtualisation"
  :type 'string
  :doc "Non-root calling username (SUDO_USER if elevated, else USER)")
