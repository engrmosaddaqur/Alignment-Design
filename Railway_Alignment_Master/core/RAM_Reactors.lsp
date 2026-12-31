;;; ===========================================================================
;;; RAM_Reactors.lsp - Lightweight Visual LISP Object Reactors
;;; Watches tracked AutoCAD PI polylines and surface boundaries so grip-edits
;;; automatically flag downstream RAM modules as needing update.
;;; ===========================================================================

(if (not (boundp '*RAM:REACTORS*))
  (setq *RAM:REACTORS* '())
)

(defun ram:reactor-on-modified (notifier reactor params / h alignH )
  (setq h (vl-catch-all-apply 'vla-get-Handle (list notifier)))
  (if (not (vl-catch-all-error-p h))
    (progn
      (setq alignH (ram:get 'halign 'sourceHandle))
      (cond
        ((and alignH (= h alignH))
         (ram:mark-dirty 'halign)
         (princ "\n[RAM] Tracked PI polyline modified. Run RAM -> Update Alignment.")
        )
        ((member h (ram:get 'surface 'breaklineHandles))
         (ram:mark-dirty 'surface)
         (princ "\n[RAM] Tracked breakline modified. Run RAMSRF -> Rebuild Surface.")
        )
        ((= h (ram:get 'surface 'outerBoundaryHandle))
         (ram:mark-dirty 'surface)
         (princ "\n[RAM] Outer boundary modified. Run RAMSRF -> Rebuild Surface.")
        )
      )
    )
  )
  (princ)
)

(defun ram:attach-object-reactor (ent tag / vobj r h )
  (if (and ent (entget ent))
    (progn
      (setq h (cdr (assoc 5 (entget ent))))
      (if (and (fboundp 'vlax-ename->vla-object) (fboundp 'vlr-object-reactor))
        (progn
          (setq vobj (vl-catch-all-apply 'vlax-ename->vla-object (list ent)))
          (if (and vobj (not (vl-catch-all-error-p vobj)))
            (progn
              (setq r (vl-catch-all-apply 'vlr-object-reactor
                        (list (list vobj) tag '((:vlr-modified . ram:reactor-on-modified)))))
              (if (not (vl-catch-all-error-p r))
                (setq *RAM:REACTORS* (cons r *RAM:REACTORS*))
              )
              (setq h (vl-catch-all-apply 'vla-get-Handle (list vobj)))
              (if (vl-catch-all-error-p h) (cdr (assoc 5 (entget ent))) h)
            )
            h
          )
        )
        h
      )
    )
    nil
  )
)

(defun ram:clear-all-reactors ( / )
  (if (fboundp 'vlr-remove)
    (foreach r *RAM:REACTORS*
      (vl-catch-all-apply 'vlr-remove (list r))
    )
  )
  (setq *RAM:REACTORS* '())
  T
)

(princ)
