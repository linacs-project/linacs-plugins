;;; src/hooks.lisp
;;;
;;; Pipeline hook that logs the :editor feature's resolved actions
;;; at :after-resolve, migrated from linacs-home/hooks/editor-audit.lisp.

(in-package :linacs-editor)

(register-pipeline-hook :after-resolve
  (lambda (facts actions)
    (declare (ignore facts))
    (let ((editor-actions
            (remove-if-not
              (lambda (a) (search "EDITOR" (action-source-label a)))
              actions)))
      (when editor-actions
        (info "editor: resolved ~d action(s) (os=~a display-server=~a)"
              (length editor-actions) (fact :os) (fact :display-server))
        (dolist (a editor-actions)
          (debug* "editor:   ~a ~a~@[ (via ~a)~]~@[ -> ~a~]"
                  (action-type a) (action-target a)
                  (getf a :via) (getf a :to)))))))
