;;;; src/kde-plasma.lisp -- The linacs-kde-plasma plugin: :kde-config (Tier
;;;; 1: single INI keys, via kwriteconfig6/kreadconfig6) and :kde-apply
;;;; (Tier 2: theme/color-scheme/cursor/wallpaper, via the plasma-apply-*
;;;; tools).
;;;;
;;;; UNLIKE a same-project provider/hook file, this is loaded as a
;;;; separate ASDF system into its own package, not into :linacs.core
;;;; directly -- that's really the whole difference between "a file you
;;;; drop into providers/" and "a plugin": this file only depends on
;;;; :linacs.core's actual EXPORTED public API (see src/package.lisp's
;;;; export list in LINACS itself), not on any of its internal
;;;; implementation helpers. Depending only on the exported surface
;;;; means this plugin keeps working even if LINACS's core refactors
;;;; its own internals.
;;;;
;;;; Two of :linacs.core's exports ARE used here for real: ACTION-TARGET and
;;;; EXECUTION-FAILURE. REGISTER-ACTION-TYPE is the actual plugin
;;;; mechanism itself.
;;;;
;;;; Why two action types instead of one bundling everything: every LINACS
;;;; action has ONE identity used for conflict detection and
;;;; :depends-on, and ONE idempotent check. A bundle of unrelated
;;;; settings can't be individually deduped, can't be a dependency target
;;;; for just one of its parts, and can't be checked ("did THIS key
;;;; change" vs "did anything in this blob change") -- so each real unit
;;;; of state gets its own action, same as everywhere else in LINACS.
;;;;
;;;; No sudo anywhere in this file: every tool used here writes to the
;;;; calling user's own ~/.config and talks to their own session D-Bus
;;;; bus, never system-wide state.
;;;;
;;;; Usage -- see README.md for the full reference; in short:
;;;;
;;;;     (kde-config "kdeglobals" "KDE" "SingleClick" "true")
;;;;     (kde-config "kglobalshortcutsrc" ("services" "Alacritty.desktop") "New" "Meta+Return")
;;;;     (kde-apply :desktop-theme "breeze-dark")
;;;;
;;;; Tier 3 (panel layouts, global shortcuts as a whole file, and
;;;; anything else that's a whole-file replacement rather than a single
;;;; value) deliberately has NO action type here -- see README.md for why
;;;; and for the :copy-file + :command recipe that covers it instead.

;;; The package definition lives in its own file (package.lisp) so that
;;; ASDF can compile it first, before the rest of the plugin -- see the
;;; Fedora plugin's package.lisp for why (:use :linacs.core) would fail
;;; (hint: :linacs.core shadows CL:PACKAGE and CL:DIRECTORY, causing a
;;; name-conflict).

(in-package :linacs-kde-plasma)

;;; ------------------------- Tier 1: :kde-config -----------------------

(defun kde-config-groups (group)
  "Normalizes GROUP to a list -- a plain string is one group; a list is
several NESTED groups (kwriteconfig6/kreadconfig6's own convention: repeat
--group for each level, e.g. --group services --group Alacritty.desktop
for the ini file's [services][Alacritty.desktop])."
  (if (listp group) group (list group)))

(defun kde-config-group-args (group)
  (loop for g in (kde-config-groups group) append (list "--group" g)))

(defun kde-config-target-string (file group key)
  "The identity/display string for a :kde-config action -- distinct per
file+group(s)+key, and readable as-is in `linacs plan`/`linacs diff` output.
Nested groups render as [g1][g2]..., matching the ini file's own bracket
notation."
  (format nil "~a ~{[~a]~} ~a" file (kde-config-groups group) key))

(defun kde-config-read (file group key)
  "Current value of FILE's GROUP/KEY via kreadconfig6, or NIL if the tool
itself can't be run (missing key/file just yields an empty string, not an
error, which compares as \"different\" against any real declared value --
exactly what we want)."
  (ignore-errors
   (string-trim '(#\Newline #\Space)
                (uiop:run-program (append (list "kreadconfig6" "--file" file)
                                           (kde-config-group-args group)
                                           (list "--key" key))
                                   :output '(:string :stripped t) :ignore-error-status t))))

(defun execute-kde-config (action &key mode)
  (let* ((file (getf action :file))
         (group (getf action :group))
         (key (getf action :key))
         (value (princ-to-string (getf action :value)))
         (target (action-target action))
         (current (kde-config-read file group key))
         (needed (not (equal current value))))
    (case mode
      (:check (report (if needed :would-change :unchanged) :target target))
      (:apply
       (when needed
          ;; kwriteconfig6's value is a bare POSITIONAL argument, not a
          ;; --value flag -- `kwriteconfig6 --help` lists it separately,
          ;; under Arguments rather than Options. Passing --value makes
          ;; the real tool reject the whole call with "Unknown option
          ;; 'value'." -- a genuine command-line quirk worth getting
          ;; right before you generalize this to your own tool.
         (uiop:run-program (append (list "kwriteconfig6" "--file" file)
                                    (kde-config-group-args group)
                                    (list "--key" key value))
                            :output t :error-output t))
       (report (if needed :changed :unchanged) :target target))
      (:remove
        ;; Best-effort: deleting a key that's already gone shouldn't fail
        ;; the run, same spirit as :command's :remove-run.
       (ignore-errors
        (uiop:run-program (append (list "kwriteconfig6" "--file" file)
                                   (kde-config-group-args group)
                                   (list "--key" key "--delete"))
                           :output t :error-output t))
       (report :removed :target target)))))

(register-action-type :kde-config #'execute-kde-config
  :description "Set one KDE/Plasma INI key via kwriteconfig6, checked via kreadconfig6 -- no sudo, session-scoped")

(defmacro kde-config (file group key value &rest opts)
  "(kde-config \"kdeglobals\" \"KDE\" \"SingleClick\" \"true\") -> :kde-config
action. One key per call; for several keys, write several calls. FILE,
GROUP, and KEY must be literal strings (or, for GROUP, a literal list of
strings for a nested ini group) known at macroexpansion time -- the same
literal-data rule as every other home-level DSL form (LINACS's own
docs/04-reference.md §5); compute them at runtime from a provider
function instead if you need to.

For a NESTED group ([services][Alacritty.desktop] rather than a flat
[Group]), give GROUP as a literal list, outermost first, unquoted:

    (kde-config \"kglobalshortcutsrc\" (\"services\" \"Alacritty.desktop\") \"New\" \"Meta+Return\")

OPTS accepts the usual extras (:disabled, :depends-on, :force, ...), same
as LINACS's own COMMAND/CLONE -- IMPORTANT: unlike inside a provider
function, don't quote :depends-on's value here -- write :depends-on
((:kde-config . \"other [Group] key\")), not :depends-on '((...)). This
macro's arguments are captured as literal data already (that's what makes
FILE/GROUP/KEY above legal without quoting them either); adding your own
quote double-quotes it and the dependency edge silently fails to match
anything, with no error -- it just won't order the way you expect. (This
isn't specific to KDE-CONFIG: the same is true of every :depends-on on
LINACS's own COMMAND/CLONE/etc.)"
  (let ((target (kde-config-target-string file group key)))
    (let ((action (list* :action :kde-config :target target
                         :file file :group group :key key :value value
                         (append opts (list :priority :user :source "plugin:kde-config")))))
      `(push ',action linacs.core:*current-home-actions*))))

;;; -------------------------- Tier 2: :kde-apply -------------------------

(defparameter *kde-apply-aspects*
  ;; aspect -> (plasma-apply-* binary  check-file check-group check-key)
  ;; check-* is NIL where Plasma itself exposes no single queryable value
  ;; (currently just :wallpaper, which Plasma 6 stores per-activity/
  ;; per-screen rather than as one global setting) -- :kde-apply is honest
  ;; about that rather than faking a check, the same principle :command
  ;; uses when given none of :creates/:unless/:only-if.
  '((:lookandfeel   . ("plasma-apply-lookandfeel"   "kdeglobals" "KDE"   "LookAndFeelPackage"))
    (:desktop-theme . ("plasma-apply-desktoptheme"  "plasmarc"   "Theme" "name"))
    (:color-scheme  . ("plasma-apply-colorscheme"   "kdeglobals" "KDE"   "ColorScheme"))
    (:cursor        . ("plasma-apply-cursortheme"   "kcminputrc" "Mouse" "cursorTheme"))
    (:wallpaper     . ("plasma-apply-wallpaperimage" nil nil nil)))
  "One entry per supported :kde-apply :aspect. NOTE there is no :icons
entry -- KDE has no plasma-apply-icontheme; set the icon theme via
:kde-config instead: (kde-config \"kdeglobals\" \"Icons\" \"Theme\" \"Papirus\").")

(defun kde-apply-spec (aspect)
  (or (cdr (assoc aspect *kde-apply-aspects*))
      (error 'execution-failure :action-type :kde-apply :target aspect
             :underlying (format nil "Unknown :kde-apply aspect ~a. Known aspects: ~{~a~^, ~}."
                                  aspect (mapcar #'car *kde-apply-aspects*)))))

(defun execute-kde-apply (action &key mode)
  (destructuring-bind (binary check-file check-group check-key) (kde-apply-spec (action-target action))
    (let* ((aspect (action-target action))
           (value (getf action :value))
           (current (and check-file (kde-config-read check-file check-group check-key)))
           (needed (if check-file (not (equal current value)) t)))
      (case mode
        (:check (report (if needed :would-change :unchanged) :target aspect))
        (:apply
         (when needed (uiop:run-program (list binary value) :output t :error-output t))
         (report (if needed :changed :unchanged) :target aspect))
        (:remove
         ;; Nothing sensible to "remove" for an active theme/cursor/
         ;; wallpaper -- LINACS's own src/action-types/hostname.lisp makes
         ;; the identical call for its own singleton value.
         (report :unchanged :target aspect))))))

(register-action-type :kde-apply #'execute-kde-apply
  :description "Apply a Plasma theme/color-scheme/cursor/wallpaper aspect via the matching plasma-apply-* tool")

(defmacro kde-apply (aspect value &rest opts)
  "(kde-apply :desktop-theme \"breeze-dark\") -> :kde-apply action. ASPECT
must be a literal keyword (one of :lookandfeel :desktop-theme
:color-scheme :cursor :wallpaper), VALUE a literal string, for the same
literal-data reason as KDE-CONFIG above. OPTS accepts the usual extras
(:disabled, :depends-on, :force, ...) -- see KDE-CONFIG's docstring for
why :depends-on's value must NOT be quoted here."
  (let ((action (list* :action :kde-apply :target aspect :value value
                       (append opts (list :priority :user :source "plugin:kde-apply")))))
    `(push ',action linacs.core:*current-home-actions*)))

;;; --------------------------------------------------------------------------
;;; Make KDE-CONFIG and KDE-APPLY usable unqualified from home.lisp, the
;;; same way a built-in DSL form (COMMAND, CLONE, STOW, ...) is. home.lisp
;;; is always read in the :linacs.core package, so without this, a project
;;; would have to write (linacs-kde-plasma:kde-config ...) every time, or add
;;; its own (use-package :linacs-kde-plasma) -- neither of which any built-in
;;; form requires. IMPORT is safe here specifically because :linacs.core has
;;; no pre-existing KDE-CONFIG/KDE-APPLY symbol of its own to collide
;;; with; a plugin importing a name that's already taken would signal a
;;; name-conflict error instead, which is exactly the protection you'd
;;; want if two plugins ever picked the same name.

(import '(linacs-kde-plasma:kde-config linacs-kde-plasma:kde-apply) :linacs.core)
