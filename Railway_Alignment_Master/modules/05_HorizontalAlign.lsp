;;; ===========================================================================
;;; 05_HorizontalAlign.lsp - Module 05: Horizontal Alignment Designer v1.0
;;;   - Supports Asymmetric Transitions (Ls_in != Ls_out)
;;;   - Detects Tangent Overlaps & Near-Zero Deflections
;;;   - Temporary Live Ghost Preview via grdraw before commit
;;;   - Attaches Visual LISP Reactors to source PI polylines
;;; ===========================================================================

(defun ram:ha-recalc-all ( / pis n startSta curSta elems keys warns i
                             pPrev pCur pNext uIn uOut cross deltaRad dir R LsIn LsOut tType useClothoid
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
        (setq tType (if (and (>= (length (nth i pis)) 7) (nth 6 (nth i pis))) (nth 6 (nth i pis)) "Clothoid"))
        (setq useClothoid (wcmatch (strcase (ram:safe-str tType)) "*CLOTHOID*"))

        (setq uIn  (ram:unit-vec pPrev pCur))
        (setq uOut (ram:unit-vec pCur pNext))
        (setq cross (- (* (car uIn) (cadr uOut)) (* (cadr uIn) (car uOut))))
        (setq dir (if (>= cross 0.0) 1 -1))
        (setq deltaRad (abs (ram:norm-angle (- (ram:angle2d pCur pNext) (ram:angle2d pPrev pCur)))))
        (setq cp (if useClothoid
                   (ram:clothoid-asym R LsIn LsOut deltaRad)
                   (ram:cubic-parabola-asym R LsIn LsOut deltaRad)))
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
                  (cons 'trans (if useClothoid "Clothoid-In" "Cubic-In"))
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
                  (cons 'trans (if useClothoid "Clothoid-Out" "Cubic-Out"))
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
       (setq pts (if (wcmatch (strcase (ram:safe-str (cdr (assoc 'trans el)))) "*CLOTHOID*")
                   (ram:sample-clothoid
                     (cdr (assoc 'p1 el)) (cdr (assoc 'uTan el))
                     (cdr (assoc 'radius el)) (cdr (assoc 'length el))
                     (cdr (assoc 'dirSign el)) 16)
                   (ram:sample-cubic-parabola
                     (cdr (assoc 'p1 el)) (cdr (assoc 'uTan el))
                     (cdr (assoc 'radius el)) (cdr (assoc 'length el))
                     (cdr (assoc 'dirSign el)) 16)))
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

(defun ram:ha-ordinal (n / )
  (cond
    ((= n 1) "1st")
    ((= n 2) "2nd")
    ((= n 3) "3rd")
    ((= n 4) "4th")
    (T (strcat (itoa n) "th"))
  )
)

;; Draw a 2m perpendicular station peg centered on alignment with 2 small outer circles & 3-dec chainage label
(defun ram:ha-draw-sta-peg (sta labelPrefix lblHt / info px py azRad nx ny p1 p2 c1 c2 txtPt txtAng )
  (setq info (ram:ha-point-at-sta sta))
  (if info
    (progn
      (setq px (nth 0 info) py (nth 1 info) azRad (ram:deg->rad (nth 2 info)))
      (setq nx (- (sin azRad)) ny (cos azRad))
      ;; 2.0 m total perpendicular peg (-1.0m to +1.0m across centerline)
      (setq p1 (list (- px nx) (- py ny) 0.0))
      (setq p2 (list (+ px nx) (+ py ny) 0.0))
      (ram:draw-line p1 p2 "RAM-HAL-LBL")
      ;; Two small circles placed cleanly on the outer sides of the 2m peg
      (setq c1 (list (- px (* nx 1.28)) (- py (* ny 1.28)) 0.0))
      (setq c2 (list (+ px (* nx 1.28)) (+ py (* ny 1.28)) 0.0))
      (ram:draw-circle c1 0.28 "RAM-HAL-LBL")
      (ram:draw-circle c2 0.28 "RAM-HAL-LBL")
      ;; Perpendicular label readable upright
      (setq txtAng (+ azRad (/ pi 2.0)))
      (while (> txtAng (/ pi 2.0)) (setq txtAng (- txtAng pi)))
      (while (<= txtAng (- (/ pi 2.0))) (setq txtAng (+ txtAng pi)))
      (setq txtPt (list (+ px (* nx 2.15)) (+ py (* ny 2.15)) 0.0))
      (ram:draw-text txtPt
                     (strcat labelPrefix (ram:fmt-chainage-eq sta 3))
                     lblHt "RAM-HAL-LBL" txtAng 0 2)
    )
  )
)

(defun ram:ha-draw-alignment ( / elems pis pts k lblHt sta0 endSta curS pegHt )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-HAL-TANG")
  (ram:clear-layer "RAM-HAL-CIRC")
  (ram:clear-layer "RAM-HAL-TRANS")
  (ram:clear-layer "RAM-HAL-PI")
  (ram:clear-layer "RAM-HAL-LBL")

  (setq lblHt (ram:text-ht 1.6))
  (setq pegHt (ram:text-ht 1.4))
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
       (setq pts (if (wcmatch (strcase (ram:safe-str (cdr (assoc 'trans el)))) "*CLOTHOID*")
                   (ram:sample-clothoid
                     (cdr (assoc 'p1 el)) (cdr (assoc 'uTan el))
                     (cdr (assoc 'radius el)) (cdr (assoc 'length el))
                     (cdr (assoc 'dirSign el)) 24)
                   (ram:sample-cubic-parabola
                     (cdr (assoc 'p1 el)) (cdr (assoc 'uTan el))
                     (cdr (assoc 'radius el)) (cdr (assoc 'length el))
                     (cdr (assoc 'dirSign el)) 20)))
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

  ;; Default station chainage pegs: Start + every 100 m + End (2m peg + 2 outer circles)
  (if (> (length elems) 0)
    (progn
      (setq sta0   (cdr (assoc 'startSta (car elems))))
      (setq endSta (cdr (assoc 'endSta (last elems))))
      (ram:ha-draw-sta-peg sta0 "CH " pegHt)
      (setq curS (* (1+ (fix (/ sta0 100.0))) 100.0))
      (while (< curS (- endSta 0.5))
        (ram:ha-draw-sta-peg curS "CH " pegHt)
        (setq curS (+ curS 100.0))
      )
      (if (> (- endSta sta0) 0.5)
        (ram:ha-draw-sta-peg endSta "END CH " pegHt)
      )
    )
  )

  ;; Perpendicular TS / SC / CS / ST curve point callouts with 3 decimals
  (foreach k (ram:get 'halign 'keyStations)
    (ram:ha-draw-sta-peg
      (cdr (assoc 'sta k))
      (strcat (cdr (assoc 'code k)) "  CH ")
      lblHt
    )
  )
  (princ (strcat "\n[RAM] Alignment drawn (" (itoa (length elems))
                 " elements) with 100m pegs (2m tick + 2 circles) & TS/SC/CS/ST (3 dec)."))
)

(defun ram:dlg-horizontal-align ( / dclFile dclId act ptList idx pt R LsIn LsOut ent h )
  (setq dclFile (ram:path "dcl/RAM_HAlign.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_halign_designer" dclId)))
    (progn (alert "Failed to load RAM_HAlign.dcl") nil)
    (progn
      (set_tile "ed_ha_name"    (ram:safe-str (ram:get 'halign 'name)))
      (set_tile "ed_start_ch"   (ram:fmt-chainage-eq (ram:get 'halign 'startChainage) 3))
      (set_tile "ed_speed"      (rtos (ram:get 'halign 'designSpeed) 2 1))
      (set_tile "ed_radius"     "1000.00")
      (set_tile "ed_ls_in"      "80.00")
      (set_tile "ed_ls_out"     "80.00")

      (start_list "pop_method")
      (mapcar 'add_list '("PI Based Alignment" "Element Based Alignment" "Import Existing Polyline"))
      (end_list)
      (set_tile "pop_method" "0")

      (start_list "pop_trans")
      (mapcar 'add_list '("Clothoid (Euler Spiral)" "Cubic Parabola (Asymmetric)" "None (Circular Only)"))
      (end_list)
      (set_tile "pop_trans" "0")

      (action_tile "btn_pick_pis" "(ram:ha-save-header)(done_dialog 1)")
      (action_tile "btn_from_pl"  "(ram:ha-save-header)(done_dialog 2)")
      (action_tile "btn_preview"  "(ram:ha-save-header)(done_dialog 4)")
      (action_tile "btn_create"   "(ram:ha-save-header)(done_dialog 3)")
      (action_tile "btn_curvetbl" "(ram:ha-save-header)(done_dialog 5)")
      (action_tile "cancel"       "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (setq R     (ram:to-real *RAM:LAST-R* 1000.0))
      (setq LsIn  (ram:to-real *RAM:LAST-LSIN* 80.0))
      (setq LsOut (ram:to-real *RAM:LAST-LSOUT* 80.0))

      (cond
        ((= act 1)
         (setq ptList '() idx 1)
         (while
           (setq pt
             (getpoint
               (if (= idx 1)
                 "\nSelect your 1st point to create an alignment: "
                 (strcat "\nSelect " (ram:ha-ordinal idx) " point to continue alignment (or Enter to finish): ")
               )
             )
           )
           (if (> (length ptList) 0)
             (princ (strcat "  [Leg " (itoa (1- idx)) " length = "
                            (rtos (ram:dist2d (list (nth 1 (car ptList)) (nth 2 (car ptList))) pt) 2 2) " m]"))
           )
           (setq ptList (cons (list (strcat "PI-" (itoa idx)) (car pt) (cadr pt) R LsIn LsOut
                                    (if (and (boundp '*RAM:LAST-TRANS*) *RAM:LAST-TRANS*) *RAM:LAST-TRANS* "Clothoid")) ptList))
           (setq idx (1+ idx))
         )
         (if (>= (length ptList) 2)
           (progn
             (ram:set 'halign 'pis (reverse ptList))
             (ram:rebuild-alignment)
             (princ (strcat "\n[RAM] Created alignment from " (itoa (length ptList))
                            " points. Run RAMCURVETBL to place Curve Data Tables beside each curve."))
           )
           (princ "\n[RAM] Need at least 2 points to create an alignment.")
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
                   (setq ptList (cons (list (strcat "PI-" (itoa idx)) (cadr item) (caddr item) R LsIn LsOut
                                            (if (and (boundp '*RAM:LAST-TRANS*) *RAM:LAST-TRANS*) *RAM:LAST-TRANS* "Clothoid")) ptList))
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
        ((= act 5) (ram:with-undo 'ram:ha-draw-curve-table))
      )
    )
  )
)

;; Render a single Curve Data Table at a given top-left point on RAM-HAL-CURVETBL
(defun ram:ha-render-curve-table (el cNum keys pt / R degC ls1 lc ls2 dirStr totL piId
                                                   x0 y0 ht rowH w1 w2 w3 w4 rows r kMatch kCode )
  (setq R      (float (cdr (assoc 'radius el))))
  (setq degC   (if (> R 1e-3) (/ 1750.0 R) 0.0)) ;; Standard 30.5 m chord railway degree of curve
  (setq ls1    (if (cdr (assoc 'lsIn el)) (float (cdr (assoc 'lsIn el))) 0.0))
  (setq lc     (float (cdr (assoc 'length el))))
  (setq ls2    (if (cdr (assoc 'lsOut el)) (float (cdr (assoc 'lsOut el))) 0.0))
  (setq totL   (+ ls1 lc ls2))
  (setq dirStr (if (= (cdr (assoc 'dir el)) "Left") "Left Hand (LH)" "Right Hand (RH)"))
  (setq piId   (strcat "PI-" (itoa (1+ cNum))))
  (setq ht   (ram:text-ht 1.7))
  (setq rowH (* ht 2.4))
  (setq w1 (* ht 10.0) w2 (* ht 14.0) w3 (* ht 14.0) w4 (* ht 14.0))
  (setq x0 (car pt) y0 (cadr pt))
  (setq rows
    (list
      (list "CURVE NO."   (strcat "C-" (itoa cNum)) "DIRECTION" dirStr)
      (list "RADIUS (D)"  (strcat (rtos R 2 2) "m (" (rtos degC 2 2) " deg)")
            "TOTAL LEN"   (strcat (rtos totL 2 2) " m"))
      (list "TRANS IN Ls1" (strcat (rtos ls1 2 2) " m")
            "CIRCULAR Lc" (strcat (rtos lc 2 2) " m"))
      (list "TRANS OUT Ls2" (strcat (rtos ls2 2 2) " m")
            "CHORD BASIS" "30.5 m")
      (list "POINT" "CHAINAGE" "X (EASTING)" "Y (NORTHING)")
    )
  )
  (foreach kCode '("TS" "SC" "CS" "ST")
    (setq kMatch nil)
    (foreach k keys
      (if (and (not kMatch) (= (cdr (assoc 'code k)) kCode)
               (or (= (cdr (assoc 'piId k)) piId)
                   (= (length (vl-remove-if-not '(lambda (e) (= (cdr (assoc 'type e)) "Circular"))
                                                (ram:get 'halign 'elements))) 1)))
        (setq kMatch k)
      )
    )
    (if kMatch
      (setq rows
        (append rows
          (list
            (list kCode
                  (ram:fmt-chainage-eq (cdr (assoc 'sta kMatch)) 3)
                  (rtos (cdr (assoc 'E kMatch)) 2 3)
                  (rtos (cdr (assoc 'N kMatch)) 2 3))
          )
        )
      )
    )
  )
  (ram:draw-text (list x0 (+ y0 (* rowH 0.45)) 0.0)
                 (strcat "CURVE DATA TABLE - C-" (itoa cNum) " (" dirStr ")")
                 (* 1.15 ht) "RAM-HAL-CURVETBL" 0.0 0 0)
  (setq r 0)
  (foreach row rows
    (ram:draw-line (list x0 (- y0 (* r rowH)) 0.0)
                   (list (+ x0 w1 w2 w3 w4) (- y0 (* r rowH)) 0.0) "RAM-HAL-CURVETBL")
    (ram:draw-text (list (+ x0 (* ht 0.5)) (- y0 (* (+ r 0.65) rowH)) 0.0) (nth 0 row) ht "RAM-HAL-CURVETBL" 0.0 0 0)
    (ram:draw-text (list (+ x0 w1 (* ht 0.5)) (- y0 (* (+ r 0.65) rowH)) 0.0) (nth 1 row) ht "RAM-HAL-CURVETBL" 0.0 0 0)
    (ram:draw-text (list (+ x0 w1 w2 (* ht 0.5)) (- y0 (* (+ r 0.65) rowH)) 0.0) (nth 2 row) ht "RAM-HAL-CURVETBL" 0.0 0 0)
    (ram:draw-text (list (+ x0 w1 w2 w3 (* ht 0.5)) (- y0 (* (+ r 0.65) rowH)) 0.0) (nth 3 row) ht "RAM-HAL-CURVETBL" 0.0 0 0)
    (setq r (1+ r))
  )
  (ram:draw-line (list x0 (- y0 (* r rowH)) 0.0)
                 (list (+ x0 w1 w2 w3 w4) (- y0 (* r rowH)) 0.0) "RAM-HAL-CURVETBL")
  (foreach xLine (list x0 (+ x0 w1) (+ x0 w1 w2) (+ x0 w1 w2 w3) (+ x0 w1 w2 w3 w4))
    (ram:draw-line (list xLine y0 0.0) (list xLine (- y0 (* r rowH)) 0.0) "RAM-HAL-CURVETBL")
  )
)

;; Place formatted Curve Data Table inside drawing beside each curve (command: RAMCURVETBL)
(defun ram:ha-draw-curve-table ( / elems keys circs cNum el pt anchors )
  (setq elems (ram:get 'halign 'elements))
  (setq keys  (ram:get 'halign 'keyStations))
  (setq circs (vl-remove-if-not '(lambda (e) (= (cdr (assoc 'type e)) "Circular")) elems))
  (if (= (length circs) 0)
    (princ "\n[RAM] No curves found in active alignment. Create an alignment with >= 3 points first.")
    (progn
      (ram:ensure-layer "RAM-HAL-CURVETBL" 7 "CONTINUOUS" 18)
      (ram:clear-layer "RAM-HAL-CURVETBL")
      (setq cNum 1 anchors '())
      (foreach el circs
        (setq pt (getpoint (strcat "\nPick top-left position for Curve C-" (itoa cNum) " Data Table (Enter to skip): ")))
        (if pt
          (progn
            (ram:ha-render-curve-table el cNum keys pt)
            (setq anchors (cons (cons cNum pt) anchors))
            (princ (strcat "\n[RAM] Placed Curve Data Table C-" (itoa cNum) " (dynamic auto-update enabled)."))
          )
        )
        (setq cNum (1+ cNum))
      )
      (ram:set 'dynamic 'curveTablePts (reverse anchors))
    )
  )
)

;; Silently redraw all previously placed Curve Data Tables when alignment changes
(defun ram:ha-redraw-curve-table-auto ( / anchors elems keys circs cNum el pair )
  (setq anchors (ram:get 'dynamic 'curveTablePts))
  (if anchors
    (progn
      (setq elems (ram:get 'halign 'elements))
      (setq keys  (ram:get 'halign 'keyStations))
      (setq circs (vl-remove-if-not '(lambda (e) (= (cdr (assoc 'type e)) "Circular")) elems))
      (ram:ensure-layer "RAM-HAL-CURVETBL" 7 "CONTINUOUS" 18)
      (ram:clear-layer "RAM-HAL-CURVETBL")
      (setq cNum 1)
      (foreach el circs
        (setq pair (assoc cNum anchors))
        (if (and pair (cdr pair))
          (ram:ha-render-curve-table el cNum keys (cdr pair))
        )
        (setq cNum (1+ cNum))
      )
    )
  )
)

(defun c:RAMCURVETBL () (ram:with-undo 'ram:ha-draw-curve-table) (princ))

(defun ram:ha-save-header ( / tIdx )
  (ram:set 'halign 'name (get_tile "ed_ha_name"))
  (ram:set 'halign 'startChainage (ram:parse-chainage (get_tile "ed_start_ch")))
  (ram:set 'halign 'designSpeed (ram:to-real (get_tile "ed_speed") 120.0))
  (setq tIdx (atoi (get_tile "pop_trans")))
  (setq *RAM:LAST-R*     (get_tile "ed_radius"))
  (setq *RAM:LAST-TRANS* (cond ((= tIdx 0) "Clothoid") ((= tIdx 1) "Cubic Parabola") (T "None")))
  (setq *RAM:LAST-LSIN*  (if (= tIdx 2) "0" (get_tile "ed_ls_in")))
  (setq *RAM:LAST-LSOUT* (if (= tIdx 2) "0" (get_tile "ed_ls_out")))
)

;; Generate parallel second-line centerline offset (double-track spacing)
(defun ram:ha-draw-parallel-track ( / sp side rawSp pts st angR nx ny off )
  (setq sp (ram:get 'project 'doubleTrackSpacing))
  (if (or (not sp) (<= sp 0.0)) (setq sp 4.725))
  (initget "Left Right")
  (setq side (getkword (strcat "\nSide for parallel track centerline [Left/Right] <Left>: ")))
  (if (not side) (setq side "Left"))
  (setq rawSp (getreal (strcat "\nTrack center-to-center spacing (m) <" (rtos sp 2 3) ">: ")))
  (if rawSp (progn (setq sp rawSp) (ram:set 'project 'doubleTrackSpacing sp)))
  (setq off (if (= side "Right") (- sp) sp))

  (ram:create-project-layers)
  (ram:clear-layer "RAM-HAL-TRACK2")
  (setq pts '())
  (foreach st (ram:get 'chainage 'stations)
    (setq angR (ram:deg->rad (cdr (assoc 'az st))))
    (setq nx (- (sin angR)) ny (cos angR))
    (setq pts (cons (list (+ (cdr (assoc 'E st)) (* nx off))
                          (+ (cdr (assoc 'N st)) (* ny off))) pts))
  )
  (ram:set 'halign 'autoTrack2 T)
  (ram:set 'halign 'track2Side side)
  (if (>= (length pts) 2)
    (progn
      (ram:draw-lwpoly (reverse pts) "RAM-HAL-TRACK2" nil)
      (princ (strcat "\n[RAM] Parallel Track-2 centerline drawn (" side ", " (rtos sp 2 3) "m spacing). Auto-update enabled."))
    )
    (princ "\n[RAM] Generate chainage stations first (Module 07 / RAMBUILD).")
  )
)

;; Silent auto-update for Track-2 during ram:rebuild-alignment
(defun ram:ha-redraw-track2-auto ( / sp side off pts st angR nx ny )
  (if (ram:get 'halign 'autoTrack2)
    (progn
      (setq sp (ram:get 'project 'doubleTrackSpacing))
      (if (or (not sp) (<= sp 0.0)) (setq sp 4.725))
      (setq side (if (ram:get 'halign 'track2Side) (ram:get 'halign 'track2Side) "Left"))
      (setq off (if (= side "Right") (- sp) sp))
      (ram:clear-layer "RAM-HAL-TRACK2")
      (setq pts '())
      (foreach st (ram:get 'chainage 'stations)
        (setq angR (ram:deg->rad (cdr (assoc 'az st))))
        (setq nx (- (sin angR)) ny (cos angR))
        (setq pts (cons (list (+ (cdr (assoc 'E st)) (* nx off))
                              (+ (cdr (assoc 'N st)) (* ny off))) pts))
      )
      (if (>= (length pts) 2)
        (ram:draw-lwpoly (reverse pts) "RAM-HAL-TRACK2" nil)
      )
    )
  )
)

;; Add a realignment station equation (Back Sta = Ahead Sta)
(defun ram:ha-add-station-eq ( / backStr aheadStr lbl bSta aSta eqs )
  (setq backStr  (getstring "\nEnter Back chainage (e.g. 1+250.000): "))
  (setq aheadStr (getstring "\nEnter Ahead chainage (e.g. 1+220.000): "))
  (setq lbl      (getstring T "\nLabel / note (optional): "))
  (if (and (> (strlen backStr) 0) (> (strlen aheadStr) 0))
    (progn
      (setq bSta (ram:parse-chainage backStr))
      (setq aSta (ram:parse-chainage aheadStr))
      (setq eqs  (append (ram:get 'halign 'stationEquations) (list (list bSta aSta lbl))))
      (setq eqs  (vl-sort eqs '(lambda (x y) (< (car x) (car y)))))
      (ram:set 'halign 'stationEquations eqs)
      (ram:mark-dirty 'chainage)
      (if (fboundp 'ram:auto-sync-if-enabled) (ram:auto-sync-if-enabled))
      (princ (strcat "\n[RAM] Station equation added: " (ram:fmt-chainage bSta 3) " Back = "
                     (ram:fmt-chainage aSta 3) " Ahead."))
    )
  )
)

;; Interactive live PI pick-and-move in Plan View (preserves R, LsIn, LsOut, transType)
(defun ram:ha-pick-move-pi ( / pis pPick bestIdx bestD i p d pNew oldPi newPi updated )
  (setq pis (ram:get 'halign 'pis))
  (if (< (length pis) 2)
    (princ "\n[RAM] Need at least 2 PIs in active alignment. Run RAMHA or RAMDEMO first.")
    (progn
      (setq pPick (getpoint "\nClick near any PI / endpoint in Plan View to move: "))
      (if pPick
        (progn
          (setq bestIdx 0 bestD 1e18 i 0)
          (foreach p pis
            (setq d (ram:dist2d (list (car pPick) (cadr pPick)) (list (nth 1 p) (nth 2 p))))
            (if (< d bestD)
              (setq bestD d bestIdx i)
            )
            (setq i (1+ i))
          )
          (setq oldPi (nth bestIdx pis))
          (setq pNew (getpoint (list (nth 1 oldPi) (nth 2 oldPi) 0.0)
                               (strcat "\nClick new location for " (nth 0 oldPi) ": ")))
          (if pNew
            (progn
              (setq newPi (append (list (nth 0 oldPi) (car pNew) (cadr pNew))
                                  (cdddr oldPi)))
              (setq updated '() i 0)
              (foreach p pis
                (setq updated (cons (if (= i bestIdx) newPi p) updated))
                (setq i (1+ i))
              )
              (ram:set 'halign 'pis (reverse updated))
              (ram:mark-dirty 'halign)
              (if (fboundp 'ram:rebuild-alignment)
                (ram:rebuild-alignment)
                (progn
                  (ram:ha-recalc-all)
                  (ram:ha-draw-alignment)
                )
              )
              (princ (strcat "\n[RAM] Moved " (nth 0 oldPi) " to E=" (rtos (car pNew) 2 3)
                             " N=" (rtos (cadr pNew) 2 3) " and rebuilt alignment."))
            )
          )
        )
      )
    )
  )
)

(defun c:RAMPIMOVE () (ram:with-undo 'ram:ha-pick-move-pi) (princ))

(princ)

