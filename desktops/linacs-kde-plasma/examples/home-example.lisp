;;;; Example LINACS home definition demonstrating the KDE Plasma plugin.
;;;;
;;;; The plugin registers :kde-config and :kde-apply action types, plus
;;;; their convenience macros, which become available in any home definition
;;;; once the plugin is loaded.

(define-home my-kde-home
  :traits (:prune-explicitly-disabled)

  ;; Tier 1: single INI keys via kwriteconfig6/kreadconfig6
  (kde-config "kdeglobals" "KDE"    "SingleClick" "true")
  (kde-config "kdeglobals" "Icons"  "Theme"       "Papirus")
  (kde-config "kdeglobals" "KDE"    "AnimationDurationFactor" "2")

  ;; Nested group (e.g. [services][Alacritty.desktop])
  (kde-config "kglobalshortcutsrc" ("services" "Alacritty.desktop")
              "New" "Meta+Return")

  ;; Tier 2: theme/color-scheme/cursor/wallpaper
  (kde-apply :lookandfeel   "org.kde.breezedark.desktop")
  (kde-apply :desktop-theme "breeze-dark")
  (kde-apply :color-scheme  "BreezeDark")
  (kde-apply :cursor        "Breeze")
  (kde-apply :wallpaper     "/home/me/Pictures/wallpaper.jpg")

  ;; Removal: disabling a key deletes it from the config file
  (kde-config "kdeglobals" "KDE" "SingleClick" :disabled t))
