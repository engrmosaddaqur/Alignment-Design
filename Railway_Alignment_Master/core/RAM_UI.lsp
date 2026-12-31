;;; ===========================================================================
;;; RAM_UI.lsp - Universal UI Architecture, Undo Safety & Scale Helpers
;;; Provides:
;;;   - Single-step AutoCAD Undo marks (vla-StartUndoMark / vla-EndUndoMark)
;;;   - Safe CMDECHO / OSMODE / REGENAUTO suppression & restoration
;;;   - Scale-aware annotation text height (1:500 / 1:1000 / 1:2000)
;;;   - Persistent dialog state (*RAM:PREFS*) across commands
;;;   - Live ghost preview polyline helper using grdraw
;;; ===========================================================================

(if (not (boundp '*RAM:PREFS*))
  (setq *RAM:PREFS*
    (list
      (cons 'lastFolder "")
      (cons 'lastDlgIdx '())
      (cons 'lastStatusMsg "Ready.")
    )
  )
)

(defun ram:pref-get (key / p )
  (setq p (assoc key *RAM:PREFS*))
  (if p (cdr p) nil)
)

(defun ram:pref-set (key val / p )
  (setq p (assoc key *RAM:PREFS*))
  (if p
    (setq *RAM:PREFS* (subst (cons key val) p *RAM:PREFS*))
    (setq *RAM:PREFS* (append *RAM:PREFS* (list (cons key val))))
  )
  val
)

;; Save & restore AutoCAD system vars around heavy drawing operations
(defun ram:with-undo (fn / doc oldCmd oldOs oldReg oldErr err )
  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object)))
  (setq oldCmd (getvar "CMDECHO"))
  (setq oldOs  (getvar "OSMODE"))
  (setq oldReg (getvar "REGENMODE"))
  (setq oldErr *error*)

  (defun *error* (msg)
    (if (not (member msg '("Function cancelled" "quit / exit abort")))
      (princ (strcat "\n[RAM ERROR] " msg))
    )
    (vl-catch-all-apply 'setvar (list "CMDECHO" oldCmd))
    (vl-catch-all-apply 'setvar (list "OSMODE" oldOs))
    (vl-catch-all-apply 'setvar (list "REGENMODE" oldReg))
    (vl-catch-all-apply 'vla-EndUndoMark (list doc))
    (setq *error* oldErr)
    (princ)
  )

  (vl-catch-all-apply 'vla-StartUndoMark (list doc))
  (setvar "CMDECHO" 0)
  (setvar "OSMODE" 0)
  (setvar "REGENMODE" 0)

  (setq err (vl-catch-all-apply fn '()))
  (if (vl-catch-all-error-p err)
    (princ (strcat "\n[RAM ERROR] " (vl-catch-all-error-message err)))
  )

  (setvar "CMDECHO" oldCmd)
  (setvar "OSMODE" oldOs)
  (setvar "REGENMODE" oldReg)
  (vl-catch-all-apply 'vla-EndUndoMark (list doc))
  (setq *error* oldErr)
  (not (vl-catch-all-error-p err))
)

;; Scale-aware text height in drawing units (baseMm at plotted sheet scale)
;; e.g. baseMm = 1.8 at 1:1000 -> 1.8 m; at 1:500 -> 0.9 m; at 1:2000 -> 3.6 m
(defun ram:text-ht (baseMm / sc )
  (setq sc (ram:get 'project 'plotScale))
  (if (or (not sc) (<= sc 0.0)) (setq sc 1000.0))
  (* baseMm (/ sc 1000.0))
)

;; Draw temporary rubber-band ghost preview using grdraw (cleared on redraw)
(defun ram:ghost-polyline (pts aciColor / i p1 p2 )
  (if (>= (length pts) 2)
    (progn
      (setq i 0)
      (while (< i (1- (length pts)))
        (setq p1 (nth i pts))
        (setq p2 (nth (1+ i) pts))
        (grdraw (list (car p1) (cadr p1) 0.0)
                (list (car p2) (cadr p2) 0.0)
                aciColor
                1)
        (setq i (1+ i))
      )
    )
  )
)

;; Clear temporary grdraw ghost graphics
(defun ram:ghost-clear ( / )
  (redraw)
)

;; Display inline dialog status safely (never crashes if tile missing)
(defun ram:set-status (msg / )
  (ram:pref-set 'lastStatusMsg msg)
  (vl-catch-all-apply 'set_tile (list "txt_status" msg))
)

;; Save & load remembered list box index per dialog name
(defun ram:remember-idx (dlgKey idx / lst pair )
  (setq lst (ram:pref-get 'lastDlgIdx))
  (if (not (listp lst)) (setq lst '()))
  (setq pair (assoc dlgKey lst))
  (if pair
    (ram:pref-set 'lastDlgIdx (subst (cons dlgKey idx) pair lst))
    (ram:pref-set 'lastDlgIdx (append lst (list (cons dlgKey idx))))
  )
)

(defun ram:recall-idx (dlgKey maxLen / lst pair v )
  (setq lst (ram:pref-get 'lastDlgIdx))
  (if (and (listp lst) (setq pair (assoc dlgKey lst)))
    (progn
      (setq v (cdr pair))
      (if (and (numberp v) (>= v 0) (< v maxLen)) v 0)
    )
    0
  )
)

;; Format cant gradient "1 in 720"
(defun ram:fmt-slope-ratio (denom / )
  (if (or (not denom) (<= denom 0.0))
    "FLAT"
    (strcat "1 in " (rtos denom 2 0))
  )
)

(princ)
