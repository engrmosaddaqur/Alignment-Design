;;; ===========================================================================
;;; 05_HorizontalAlign.lsp - Module 05: Horizontal Alignment Designer v1.0
;;;   - Supports Asymmetric Transitions (Ls_in != Ls_out)
;;;   - Detects Tangent Overlaps & Near-Zero Deflections
;;;   - Temporary Live Ghost Preview via grdraw before commit
;;;   - Attaches Visual LISP Reactors to source PI polylines
;;; ===========================================================================

(defun ram:ha-recalc-all ( / pis n startSta curSta elems keys warns i
                             pPrev pCur pNext uIn uOut cross deltaRad dir R LsIn LsOut
                             cp T1 T2 distPrev tanLen tsPt stPt scPt csPt cPt prevAnchor prevT )
  (setq pis (ram:get 'halign 'pis))
  (setq n (length pis))
  (setq startSta (ram:get 'halign 'startChainage))
  (setq curSta startSta elems '() keys '() warns '())

  (if (< n 2)
    (progn
      (ram:set 'halign 'elements '())
      (ram:set 'halign 'keyStations '())
      (ram:set 'halign 'overlapWarnings '())
      nil
    )
    (progn
      (setq prevAnchor (list (nth 1 (car pis)) (nth 2 (car pis))))
      (setq prevT 0.0)
      (setq i 1)
      (while (< i (- n 1))
        (setq pPrev (list (nth 1 (nth (1- i) pis)) (nth 2 (nth (1- i) pis))))
        (setq pCur  (list (nth 1 (nth i pis))      (nth 2 (nth i pis))))
        (setq pNext (list (nth 1 (nth (1+ i) pis)) (nth 2 (nth (1+ i) pis))))
        (setq R     (float (nth 3 (nth i pis))))
        (setq LsIn  (float (nth 4 (nth i pis))))
        (setq LsOut (float (if (>= (length (nth i pis)) 6) (nth 5 (nth i pis)) LsIn)))

        (setq uIn  (ram:unit-vec pPrev pCur))
        (setq uOut (ram:unit-vec pCur pNext))
        (setq cross (- (* (car uIn) (cadr uOut)) (* (cadr uIn) (car uOut))))
        (setq dir (if (>= cross 0.0) 1 -1))
        (setq deltaRad (abs (ram:norm-angle (- (ram:angle2d pCur pNext) (ram:angle2d pPrev pCur)))))
        (setq cp (ram:cubic-parabola-asym R LsIn LsOut deltaRad))
        (setq T1 (cdr (assoc 'T1 cp)))
        (setq T2 (cdr (assoc 'T2 cp)))

        (setq distPrev (ram:dist2d pPrev pCur))
        (if (< (- distPrev prevT T1) 0.0)
          (setq warns (cons (strcat "Tangent overlap before " (nth 0 (nth i pis))
                                    " (short by " (rtos (abs (- distPrev prevT T1)) 2 2) " m).") warns))
        )
        (if (and (> R 0.0) (> deltaRad 1e-4) (not (cdr (assoc 'valid cp))))
          (setq warns (cons (strcat (nth 0 (nth i pis)) ": Transitions exceed deflection angle.") warns))
        )

        (setq tanLen (max 0.0 (- distPrev prevT T1)))
        (setq tsPt (ram:pt-add pCur uIn (- T1)))

        (setq elems
          (cons
            (list
              (cons 'id (strcat "T" (itoa i)))
              (cons 'type "Tangent")
              (cons 'startSta curSta)
              (cons 'endSta (+ curSta tanLen))
              (cons 'length tanLen)
              (cons 'radius nil)
              (cons 'dir "-")
              (cons 'trans "-")
              (cons 'p1 prevAnchor)
              (cons 'p2 tsPt)
            )
            elems
          )
        )
        (setq curSta (+ curSta tanLen))
        (setq keys (cons (list (cons 'piId (nth 0 (nth i pis))) (cons 'code "TS")
                               (cons 'sta curSta) (cons 'E (car tsPt)) (cons 'N (cadr tsPt))) keys))

        (if (and (> R 0.0) (> LsIn 0.0))
          (progn
            (setq scPt (ram:pt-add (ram:pt-add tsPt uIn (cdr (assoc 'X1 cp)))
                                   (ram:perp-vec uIn dir) (cdr (assoc 'Y1 cp))))
            (setq elems
              (cons
                (list
                  (cons 'id (strcat "TR-IN-" (itoa i)))
                  (cons 'type "Transition")
                  (cons 'startSta curSta)
                  (cons 'endSta (+ curSta LsIn))
                  (cons 'length LsIn)
                  (cons 'radius R)
                  (cons 'dir (if (> dir 0) "Left" "Right"))
                  (cons 'trans "Cubic-In")
                  (cons 'p1 tsPt)
                  (cons 'uTan uIn)
                  (cons 'dirSign dir)
                )
                elems
              )
            )
            (setq curSta (+ curSta LsIn))
            (setq keys (cons (list (cons 'piId (nth 0 (nth i pis))) (cons 'code "SC")
                                   (cons 'sta curSta) (cons 'E (car scPt)) (cons 'N (cadr scPt))) keys))
          )
          (setq scPt tsPt)
        )

        (setq stPt (ram:pt-add pCur uOut T2))
        (setq csPt
          (if (and (> R 0.0) (> LsOut 0.0))
            (ram:pt-add (ram:pt-add stPt uOut (- (cdr (assoc 'X2 cp))))
                        (ram:perp-vec uOut dir) (cdr (assoc 'Y2 cp)))
            stPt
          )
        )
        (setq cPt (ram:pt-add (ram:pt-add tsPt uIn (cdr (assoc 'k1 cp)))
                              (ram:perp-vec uIn dir) (+ R (cdr (assoc 's1 cp)))))
        (setq elems
          (cons
            (list
              (cons 'id (strcat "C" (itoa i)))
              (cons 'type "Circular")
              (cons 'startSta curSta)
              (cons 'endSta (+ curSta (cdr (assoc 'Lc cp))))
              (cons 'length (cdr (assoc 'Lc cp)))
              (cons 'radius R)
              (cons 'lsIn LsIn)
              (cons 'lsOut LsOut)
              (cons 'dir (if (> dir 0) "Left" "Right"))
              (cons 'trans "-")
              (cons 'center cPt)
              (cons 'p1 scPt)
              (cons 'p2 csPt)
              (cons 'dirSign dir)
            )
            elems
          )
        )
        (setq curSta (+ curSta (cdr (assoc 'Lc cp))))

        (if (and (> R 0.0) (> LsOut 0.0))
          (progn
            (setq keys (cons (list (cons 'piId (nth 0 (nth i pis))) (cons 'code "CS")
                                   (cons 'sta curSta) (cons 'E (car csPt)) (cons 'N (cadr csPt))) keys))
            (setq elems
              (cons
                (list
                  (cons 'id (strcat "TR-EX-" (itoa i)))
                  (cons 'type "Transition")
                  (cons 'startSta curSta)
                  (cons 'endSta (+ curSta LsOut))
                  (cons 'length LsOut)
                  (cons 'radius R)
                  (cons 'dir (if (> dir 0) "Left" "Right"))
                  (cons 'trans "Cubic-Out")
                  (cons 'p1 stPt)
                  (cons 'uTan (list (- (car uOut)) (- (cadr uOut))))
                  (cons 'dirSign (- dir))
                )
                elems
              )
            )
            (setq curSta (+ curSta LsOut))
          )
        )

        (setq keys (cons (list (cons 'piId (nth 0 (nth i pis))) (cons 'code "ST")
                               (cons 'sta curSta) (cons 'E (car stPt)) (cons 'N (cadr stPt))) keys))

        (setq prevAnchor stPt prevT T2)
        (setq i (1+ i))
      )

      (setq pNext (list (nth 1 (nth (1- n) pis)) (nth 2 (nth (1- n) pis))))
      (setq tanLen (ram:dist2d prevAnchor pNext))
      (setq elems
        (cons
          (list
            (cons 'id (strcat "T" (itoa (1- n))))
            (cons 'type "Tangent")
            (cons 'startSta curSta)
            (cons 'endSta (+ curSta tanLen))
            (cons 'length tanLen)
            (cons 'radius nil)
            (cons 'dir "-")
            (cons 'trans "-")
            (cons 'p1 prevAnchor)
            (cons 'p2 pNext)
          )
          elems
        )
      )
      (ram:set 'halign 'elements (reverse elems))
      (ram:set 'halign 'keyStations (reverse keys))
      (ram:set 'halign 'overlapWarnings (reverse warns))
      (ram:set 'project 'endStation (+ curSta tanLen))
      (reverse elems)
    )
  )
)

;; Temporary live ghost preview (does not modify drawing database)
(defun ram:ha-ghost-preview ( / elems pts )
  (ram:ghost-clear)
  (setq elems (ram:get 'halign 'elements))
  (foreach el elems
    (cond
      ((= (cdr (assoc 'type el)) "Tangent")
       (ram:ghost-polyline (list (cdr (assoc 'p1 el)) (cdr (assoc 'p2 el))) 2)
      )
      ((= (cdr (assoc 'type el)) "Transition")
       (setq pts (ram:sample-cubic-parabola
                   (cdr (assoc 'p1 el)) (cdr (assoc 'uTan el))
                   (cdr (assoc 'radius el)) (cdr (assoc 'length el))
                   (cdr (assoc 'dirSign el)) 16))
       (ram:ghost-polyline pts 3)
      )
      ((= (cdr (assoc 'type el)) "Circular")
       (setq pts (ram:sample-arc
                   (cdr (assoc 'center el)) (cdr (assoc 'radius el))
                   (ram:angle2d (cdr (assoc 'center el)) (cdr (assoc 'p1 el)))
                   (ram:angle2d (cdr (assoc 'center el)) (cdr (assoc 'p2 el)))
                   (cdr (assoc 'dirSign el)) 24))
       (ram:ghost-polyline pts 4)
      )
    )
  )
  (princ "\n[RAM] Ghost preview displayed (Yellow=Tangent, Green=Transition, Cyan=Curve).")
)

(defun ram:ha-draw-alignment ( / elems pis pts k lblHt )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-HAL-TANG")
  (ram:clear-layer "RAM-HAL-CIRC")
  (ram:clear-layer "RAM-HAL-TRANS")
  (ram:clear-layer "RAM-HAL-PI")
  (ram:clear-layer "RAM-HAL-LBL")

  (setq lblHt (ram:text-ht 1.8))
  (setq pis (ram:get 'halign 'pis))
  (if (>= (length pis) 2)
    (ram:draw-lwpoly (mapcar '(lambda (p) (list (nth 1 p) (nth 2 p))) pis) "RAM-HAL-PI" nil)
  )

  (setq elems (ram:get 'halign 'elements))
  (foreach el elems
    (cond
      ((= (cdr (assoc 'type el)) "Tangent")
       (ram:draw-line (cdr (assoc 'p1 el)) (cdr (assoc 'p2 el)) "RAM-HAL-TANG")
      )
      ((= (cdr (assoc 'type el)) "Transition")
       (setq pts (ram:sample-cubic-parabola
                   (cdr (assoc 'p1 el)) (cdr (assoc 'uTan el))
                   (cdr (assoc 'radius el)) (cdr (assoc 'length el))
                   (cdr (assoc 'dirSign el)) 20))
       (ram:draw-lwpoly pts "RAM-HAL-TRANS" nil)
      )
      ((= (cdr (assoc 'type el)) "Circular")
       (setq pts (ram:sample-arc
                   (cdr (assoc 'center el)) (cdr (assoc 'radius el))
                   (ram:angle2d (cdr (assoc 'center el)) (cdr (assoc 'p1 el)))
                   (ram:angle2d (cdr (assoc 'center el)) (cdr (assoc 'p2 el)))
                   (cdr (assoc 'dirSign el)) 32))
       (ram:draw-lwpoly pts "RAM-HAL-CIRC" nil)
      )
    )
  )

  (foreach k (ram:get 'halign 'keyStations)
    (ram:draw-text
      (list (cdr (assoc 'E k)) (cdr (assoc 'N k)) 0.0)
      (strcat (cdr (assoc 'code k)) " " (ram:fmt-chainage (cdr (assoc 'sta k)) 2))
      lblHt "RAM-HAL-LBL" 0.0 0 0
    )
  )
  (princ (strcat "\n[RAM] Horizontal Alignment drawn with " (itoa (length elems)) " elements."))
)

(defun ram:dlg-horizontal-align ( / dclFile dclId act ptList idx pt R LsIn LsOut ent h )
  (setq dclFile (ram:path "dcl/RAM_HAlign.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_halign_designer" dclId)))
    (progn (alert "Failed to load RAM_HAlign.dcl") nil)
    (progn
      (set_tile "ed_ha_name"    (ram:safe-str (ram:get 'halign 'name)))
      (set_tile "ed_start_ch"   (ram:fmt-chainage (ram:get 'halign 'startChainage) 3))
      (set_tile "ed_speed"      (rtos (ram:get 'halign 'designSpeed) 2 1))
      (set_tile "ed_radius"     "1000.00")
      (set_tile "ed_ls_in"      "80.00")
      (set_tile "ed_ls_out"     "80.00")

      (start_list "pop_method")
      (mapcar 'add_list '("PI Based Alignment" "Element Based Alignment" "Import Existing Polyline"))
      (end_list)
      (set_tile "pop_method" "0")

      (start_list "pop_trans")
      (mapcar 'add_list '("Cubic Parabola (Asymmetric Allowed)" "None (Circular Only)"))
      (end_list)
      (set_tile "pop_trans" "0")

      (action_tile "btn_pick_pis" "(ram:ha-save-header)(done_dialog 1)")
      (action_tile "btn_from_pl"  "(ram:ha-save-header)(done_dialog 2)")
      (action_tile "btn_preview"  "(ram:ha-save-header)(done_dialog 4)")
      (action_tile "btn_create"   "(ram:ha-save-header)(done_dialog 3)")
      (action_tile "cancel"       "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (setq R     (ram:to-real *RAM:LAST-R* 1000.0))
      (setq LsIn  (ram:to-real *RAM:LAST-LSIN* 80.0))
      (setq LsOut (ram:to-real *RAM:LAST-LSOUT* 80.0))

      (cond
        ((= act 1)
         (setq ptList '() idx 1)
         (while (setq pt (getpoint (strcat "\nPick PI-" (itoa idx) " (Enter to finish): ")))
           (setq ptList (cons (list (strcat "PI-" (itoa idx)) (car pt) (cadr pt) R LsIn LsOut "Cubic Parabola") ptList))
           (setq idx (1+ idx))
         )
         (if (>= (length ptList) 2)
           (progn
             (ram:set 'halign 'pis (reverse ptList))
             (ram:rebuild-alignment)
           )
         )
        )
        ((= act 2)
         (setq ent (car (entsel "\nSelect existing LWPolyline for PI reference (reactor attached): ")))
         (if ent
           (progn
             (setq ptList '() idx 1)
             (foreach item (entget ent)
               (if (= (car item) 10)
                 (progn
                   (setq ptList (cons (list (strcat "PI-" (itoa idx)) (cadr item) (caddr item) R LsIn LsOut "Cubic Parabola") ptList))
                   (setq idx (1+ idx))
                 )
               )
             )
             (setq h (ram:attach-object-reactor ent "ALIGN_PI"))
             (ram:set 'halign 'sourceHandle h)
             (ram:set 'halign 'pis (reverse ptList))
             (ram:rebuild-alignment)
           )
         )
        )
        ((= act 3) (ram:rebuild-alignment))
        ((= act 4)
         (ram:ha-recalc-all)
         (ram:ha-ghost-preview)
        )
      )
    )
  )
)

(defun ram:ha-save-header ( / )
  (ram:set 'halign 'name (get_tile "ed_ha_name"))
  (ram:set 'halign 'startChainage (ram:parse-chainage (get_tile "ed_start_ch")))
  (ram:set 'halign 'designSpeed (ram:to-real (get_tile "ed_speed") 120.0))
  (setq *RAM:LAST-R*     (get_tile "ed_radius"))
  (setq *RAM:LAST-LSIN*  (if (= (get_tile "pop_trans") "1") "0" (get_tile "ed_ls_in")))
  (setq *RAM:LAST-LSOUT* (if (= (get_tile "pop_trans") "1") "0" (get_tile "ed_ls_out")))
)

(princ)
