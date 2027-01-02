;;; ===========================================================================
;;; RAM_Reactors.lsp - Two-Way Visual LISP Object & Command Reactors
;;; Watches tracked AutoCAD PI polylines, breaklines & surface boundaries.
;;; Uses deferred command-ended syncing (never mutates inside :vlr-modified)
;;; so grip-edits, MOVE, STRETCH, PEDIT, ROTATE & SCALE safely pull fresh
;;; vertices into *RAM:DATA* and automatically cascade downstream updates.
;;; ===========================================================================

(if (not (boundp '*RAM:REACTORS*)) (setq *RAM:REACTORS* '()))
(if (not (boundp '*RAM:CMD-REACTOR*)) (setq *RAM:CMD-REACTOR* nil))
(if (not (boundp '*RAM:PENDING-MOD-HANDLES*)) (setq *RAM:PENDING-MOD-HANDLES* '()))

;; Extract 2D/3D vertices from LWPOLYLINE or legacy POLYLINE handle (pure entget)
(defun ram:extract-poly-pts-by-handle (h / ent ed pts vEnt vEd )
  (setq ent (if (and h (= (type h) 'STR) (> (strlen h) 0)) (handent h) nil))
  (if (and ent (setq ed (entget ent)))
    (cond
      ((= (cdr (assoc 0 ed)) "LWPOLYLINE")
       (setq pts '())
       (foreach pair ed
         (if (= (car pair) 10)
           (setq pts (cons (list (cadr pair) (caddr pair)) pts))
         )
       )
       (reverse pts)
      )
      ((= (cdr (assoc 0 ed)) "POLYLINE")
       (setq pts '() vEnt (entnext ent))
       (while (and vEnt (setq vEd (entget vEnt)) (/= (cdr (assoc 0 vEd)) "SEQEND"))
         (if (= (cdr (assoc 0 vEd)) "VERTEX")
           (setq pts (cons (cdr (assoc 10 vEd)) pts))
         )
         (setq vEnt (entnext vEnt))
       )
       (reverse pts)
      )
      (T nil)
    )
    nil
  )
)

;; Pull fresh geometry from modified tracked AutoCAD entities into *RAM:DATA*
(defun ram:sync-tracked-geometry (handles / alignH brkHs bndH updatedAlign updatedSrf
                                            pts oldPis newPis i p oldPi rVal ls1 ls2 tType
                                            newBrks )
  (setq alignH (ram:get 'halign 'sourceHandle))
  (setq brkHs  (ram:get 'surface 'breaklineHandles))
  (setq bndH   (ram:get 'surface 'outerBoundaryHandle))
  (setq updatedAlign nil updatedSrf nil)

  ;; 1. Sync tracked PI polyline vertices (preserving existing R/Ls1/Ls2 per PI)
  (if (and alignH (member alignH handles))
    (progn
      (setq pts (ram:extract-poly-pts-by-handle alignH))
      (if (and pts (>= (length pts) 2))
        (progn
          (setq oldPis (ram:get 'halign 'pis))
          (setq newPis '() i 0)
          (foreach p pts
            (setq oldPi (if (< i (length oldPis)) (nth i oldPis) nil))
            (setq rVal  (if (and oldPi (>= (length oldPi) 4)) (nth 3 oldPi) 800.0))
            (setq ls1   (if (and oldPi (>= (length oldPi) 5)) (nth 4 oldPi) 80.0))
            (setq ls2   (if (and oldPi (>= (length oldPi) 6)) (nth 5 oldPi) ls1))
            (setq tType (if (and oldPi (>= (length oldPi) 7) (nth 6 oldPi)) (nth 6 oldPi) "Cubic Parabola"))
            (setq newPis (cons (list (strcat "PI-" (itoa (1+ i))) (car p) (cadr p) rVal ls1 ls2 tType) newPis))
            (setq i (1+ i))
          )
          (ram:set 'halign 'pis (reverse newPis))
          (ram:mark-dirty 'halign)
          (setq updatedAlign T)
        )
      )
    )
  )

  ;; 2. Sync tracked breakline polylines (rebuild list from live handles)
  (if (and brkHs (vl-some '(lambda (bh) (member bh handles)) brkHs))
    (progn
      (setq newBrks '())
      (foreach bh brkHs
        (setq pts (ram:extract-poly-pts-by-handle bh))
        (if (and pts (>= (length pts) 2))
          (setq newBrks (cons pts newBrks))
        )
      )
      (ram:set 'surface 'breaklines (reverse newBrks))
      (ram:mark-dirty 'surface)
      (setq updatedSrf T)
    )
  )

  ;; 3. Sync tracked outer surface boundary polyline
  (if (and bndH (member bndH handles))
    (progn
      (setq pts (ram:extract-poly-pts-by-handle bndH))
      (if (and pts (>= (length pts) 3))
        (progn
          (ram:set 'surface 'outerBoundary pts)
          (ram:mark-dirty 'surface)
          (setq updatedSrf T)
        )
      )
    )
  )

  (if (or updatedAlign updatedSrf)
    (progn
      (princ (strcat "\n[RAM LIVE] Synced grip-edit geometry ("
                     (if updatedAlign "Alignment PI" "")
                     (if (and updatedAlign updatedSrf) " + " "")
                     (if updatedSrf "Surface" "") ")."))
      (if (fboundp 'ram:auto-sync-if-enabled) (ram:auto-sync-if-enabled))
    )
  )
)

(defun ram:reactor-on-modified (notifier reactor params / h )
  (if (not (and (boundp '*RAM:UPDATING*) *RAM:UPDATING*))
    (progn
      (setq h (vl-catch-all-apply 'vla-get-Handle (list notifier)))
      (if (and h (not (vl-catch-all-error-p h)) (not (member h *RAM:PENDING-MOD-HANDLES*)))
        (setq *RAM:PENDING-MOD-HANDLES* (cons h *RAM:PENDING-MOD-HANDLES*))
      )
    )
  )
  (princ)
)

(defun ram:sync-anchor-moves (handles / h ent ed lay )
  (foreach h handles
    (setq ent (if (and h (= (type h) 'STR) (> (strlen h) 0)) (handent h) nil))
    (if (and ent (setq ed (entget ent)))
      (progn
        (setq lay (cdr (assoc 8 ed)))
        (cond
          ((= lay "RAM-HAL-CURVETBL") (if (fboundp 'ram:ha-redraw-curve-table-auto) (ram:mark-dirty 'halign)))
          ((= lay "RAM-CANT-DIAG")    (if (fboundp 'ram:cant-redraw-diagram-auto) (ram:mark-dirty 'cant)))
          ((= lay "RAM-XSEC-BOQ")     (if (fboundp 'ram:xsec-redraw-boq-auto) (ram:mark-dirty 'xsec)))
          ((= lay "RAM-MASS-HAUL")    (if (fboundp 'ram:draw-mass-haul-auto) (ram:mark-dirty 'xsec)))
        )
      )
    )
  )
)

(defun ram:reactor-on-command-ended (reactor params / cmdName pending )
  (setq cmdName (if (and params (car params)) (strcase (car params)) ""))
  (if (and *RAM:PENDING-MOD-HANDLES*
           (not (and (boundp '*RAM:UPDATING*) *RAM:UPDATING*))
           (wcmatch cmdName "*GRIP*,*MOVE*,*STRETCH*,*PEDIT*,*ROTATE*,*SCALE*,*MIRROR*,*ALIGN*,*ERASE*,*JOIN*"))
    (progn
      (setq pending *RAM:PENDING-MOD-HANDLES*)
      (setq *RAM:PENDING-MOD-HANDLES* '())
      (if (wcmatch cmdName "*MOVE*")
        (vl-catch-all-apply 'ram:sync-anchor-moves (list pending))
      )
      (vl-catch-all-apply 'ram:sync-tracked-geometry (list pending))
    )
  )
  (princ)
)

(defun ram:ensure-command-reactor ( / )
  (if (and (not *RAM:CMD-REACTOR*) (fboundp 'vlr-command-reactor))
    (progn
      (setq *RAM:CMD-REACTOR*
        (vl-catch-all-apply 'vlr-command-reactor
          (list "RAM_CMD" '((:vlr-commandEnded . ram:reactor-on-command-ended))))
      )
      (if (vl-catch-all-error-p *RAM:CMD-REACTOR*) (setq *RAM:CMD-REACTOR* nil))
    )
  )
)

(defun ram:attach-object-reactor (ent tag / vobj r h )
  (ram:ensure-command-reactor)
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

(defun ram:reattach-all-reactors ( / alignH bndH brkHs ent )
  (ram:clear-all-reactors)
  (ram:ensure-command-reactor)
  (setq alignH (ram:get 'halign 'sourceHandle))
  (if (and alignH (setq ent (handent alignH)))
    (ram:attach-object-reactor ent "ALIGN_PI")
  )
  (setq bndH (ram:get 'surface 'outerBoundaryHandle))
  (if (and bndH (setq ent (handent bndH)))
    (ram:attach-object-reactor ent "OBND")
  )
  (setq brkHs (ram:get 'surface 'breaklineHandles))
  (foreach bh brkHs
    (if (and bh (setq ent (handent bh)))
      (ram:attach-object-reactor ent "BRK")
    )
  )
  T
)

(defun ram:clear-all-reactors ( / )
  (if (fboundp 'vlr-remove)
    (progn
      (foreach r *RAM:REACTORS*
        (vl-catch-all-apply 'vlr-remove (list r))
      )
      (if *RAM:CMD-REACTOR*
        (vl-catch-all-apply 'vlr-remove (list *RAM:CMD-REACTOR*))
      )
    )
  )
  (setq *RAM:REACTORS* '())
  (setq *RAM:CMD-REACTOR* nil)
  (setq *RAM:PENDING-MOD-HANDLES* '())
  T
)

(princ)
