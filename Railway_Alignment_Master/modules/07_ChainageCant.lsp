;;; ===========================================================================
;;; 07_ChainageCant.lsp - Module 07: Chainage & Cant Design v1.0
;;;   - Exact Exit-Transition (CS->ST) walking & rotated azimuth theta = x^2/(2*R*Ls)
;;;   - Curve Gauge Widening calculation (extra clearance on sharp curves)
;;;   - Dual Gauge (BG & MG) independent equilibrium, deficiency, excess & 1:N check
;;;   - Draws ROW (Right-of-Way) offset lines alongside alignment & Cant Diagram
;;; ===========================================================================

(defun ram:ha-element-at (sta / elems found )
  (setq elems (ram:get 'halign 'elements) found nil)
  (foreach el elems
    (if (and (not found)
             (>= sta (- (cdr (assoc 'startSta el)) 1e-4))
             (<= sta (+ (cdr (assoc 'endSta el)) 1e-4)))
      (setq found el)
    )
  )
  found
)

;; Exact rotated azimuth on cubic parabola: theta(x) = x^2 / (2 * R * Ls)
(defun ram:ha-point-at-sta (sta / el tLen isExit dist x y r dirSign u uPerp p1 theta ang cPt ang1 ang2 sweep a )
  (setq el (ram:ha-element-at sta))
  (if (not el)
    nil
    (cond
      ((= (cdr (assoc 'type el)) "Tangent")
       (setq p1 (cdr (assoc 'p1 el)))
       (setq u (ram:unit-vec p1 (cdr (assoc 'p2 el))))
       (setq dist (- sta (cdr (assoc 'startSta el))))
       (setq p1 (ram:pt-add p1 u dist))
       (list (car p1) (cadr p1) (ram:rad->deg (ram:angle2d '(0.0 0.0) u)))
      )
      ((= (cdr (assoc 'type el)) "Transition")
       (setq tLen (max 1e-6 (cdr (assoc 'length el))))
       (setq isExit (= (cdr (assoc 'trans el)) "Cubic-Out"))
       (setq dist (max 0.0 (min tLen (- sta (cdr (assoc 'startSta el))))))
       (setq x (if isExit (- tLen dist) dist))
       (setq r (max 1e-3 (cdr (assoc 'radius el))))
       (setq dirSign (cdr (assoc 'dirSign el)))
       (setq u (cdr (assoc 'uTan el)))
       (setq uPerp (ram:perp-vec u dirSign))
       (setq y (/ (* x x x) (* 6.0 r tLen)))
       (setq p1 (ram:pt-add (ram:pt-add (cdr (assoc 'p1 el)) u x) uPerp y))
       (setq theta (/ (* x x) (* 2.0 r tLen)))
       (setq ang (+ (ram:angle2d '(0.0 0.0) u) (* dirSign theta)))
       (if isExit (setq ang (+ ang pi)))
       (list (car p1) (cadr p1) (ram:rad->deg ang))
      )
      ((= (cdr (assoc 'type el)) "Circular")
       (setq cPt (cdr (assoc 'center el)) r (cdr (assoc 'radius el)))
       (setq dirSign (cdr (assoc 'dirSign el)))
       (setq ang1 (ram:angle2d cPt (cdr (assoc 'p1 el))))
       (setq ang2 (ram:angle2d cPt (cdr (assoc 'p2 el))))
       (setq sweep (ram:norm-angle (- ang2 ang1)))
       (if (and (> dirSign 0) (< sweep 0.0)) (setq sweep (+ sweep (* 2.0 pi))))
       (if (and (< dirSign 0) (> sweep 0.0)) (setq sweep (- sweep (* 2.0 pi))))
       (setq tLen (max 1e-6 (cdr (assoc 'length el))))
       (setq a (+ ang1 (* sweep (/ (- sta (cdr (assoc 'startSta el))) tLen))))
       (list (+ (car cPt) (* r (cos a))) (+ (cadr cPt) (* r (sin a)))
             (ram:rad->deg (+ a (* dirSign (/ pi 2.0)))))
      )
    )
  )
)

;; Gauge widening allowance on sharp curves (mm)
(defun ram:calc-gauge-widening (R wheelbaseM / )
  (if (or (not R) (<= R 0.0) (> R 440.0))
    0.0
    (min 25.0 (/ (* 1000.0 wheelbaseM wheelbaseM) (* 2.0 R)))
  )
)

(defun ram:ch-generate-stations ( / startSta endSta step s listSta res pt el lblHt rowOff lPts rPts angR nx ny )
  (setq startSta (ram:get 'halign 'startChainage))
  (setq endSta   (ram:get 'project 'endStation))
  (setq step     (max 1.0 (ram:get 'chainage 'interval)))
  (setq listSta '() s startSta)
  (while (<= s (+ endSta 1e-4))
    (setq listSta (cons s listSta))
    (setq s (+ s step))
  )
  (if (ram:get 'chainage 'includeKeyStations)
    (foreach k (ram:get 'halign 'keyStations)
      (setq listSta (cons (cdr (assoc 'sta k)) listSta))
    )
  )
  (setq listSta (vl-sort listSta '<))

  (setq res '() prev -1e12 lPts '() rPts '())
  (setq rowOff (max 5.0 (ram:get 'project 'rowOffset)))
  (foreach s listSta
    (if (> (abs (- s prev)) 0.01)
      (progn
        (setq pt (ram:ha-point-at-sta s))
        (setq el (ram:ha-element-at s))
        (if pt
          (progn
            (setq angR (ram:deg->rad (nth 2 pt)))
            (setq nx (- (sin angR)) ny (cos angR))
            (setq lPts (cons (list (+ (nth 0 pt) (* nx rowOff)) (+ (nth 1 pt) (* ny rowOff))) lPts))
            (setq rPts (cons (list (- (nth 0 pt) (* nx rowOff)) (- (nth 1 pt) (* ny rowOff))) rPts))
            (setq res
              (cons
                (list
                  (cons 'sta s) (cons 'E (nth 0 pt)) (cons 'N (nth 1 pt)) (cons 'az (nth 2 pt))
                  (cons 'elType (if el (cdr (assoc 'type el)) "Tangent"))
                  (cons 'R (if (and el (cdr (assoc 'radius el))) (cdr (assoc 'radius el)) 0.0))
                  (cons 'note "")
                )
                res
              )
            )
          )
        )
        (setq prev s)
      )
    )
  )
  (ram:set 'chainage 'stations (reverse res))
  (ram:clear-layer "RAM-HAL-STA")
  (ram:clear-layer "RAM-HAL-ROW")
  (setq lblHt (ram:text-ht 1.2))
  (foreach st (reverse res)
    (ram:draw-text
      (list (cdr (assoc 'E st)) (cdr (assoc 'N st)) 0.0)
      (ram:fmt-chainage-eq (cdr (assoc 'sta st)) 2)
      lblHt "RAM-HAL-STA" 0.0 0 0
    )
  )
  ;; Draft Left & Right ROW boundary lines
  (if (>= (length lPts) 2) (ram:draw-lwpoly (reverse lPts) "RAM-HAL-ROW" nil))
  (if (>= (length rPts) 2) (ram:draw-lwpoly (reverse rPts) "RAM-HAL-ROW" nil))
  (princ (strcat "\n[RAM] Generated " (itoa (length res)) " chainage stations + ROW lines."))
  (reverse res)
)

(defun ram:cant-recalculate ( / mode speed gradLim elems records r lsIn lsOut sSta eSta bgRes mgRes midSta gw )
  (setq mode    (ram:get 'cant 'gaugeMode))
  (setq speed   (ram:get 'halign 'designSpeed))
  (setq gradLim (ram:get 'cant 'cantGradLimit))
  (setq elems   (ram:get 'halign 'elements))
  (setq records '())

  (foreach el elems
    (if (and (= (cdr (assoc 'type el)) "Circular") (cdr (assoc 'radius el)))
      (progn
        (setq r     (cdr (assoc 'radius el)))
        (setq lsIn  (if (cdr (assoc 'lsIn el)) (cdr (assoc 'lsIn el)) 80.0))
        (setq lsOut (if (cdr (assoc 'lsOut el)) (cdr (assoc 'lsOut el)) lsIn))
        (setq sSta  (cdr (assoc 'startSta el)))
        (setq eSta  (cdr (assoc 'endSta el)))
        (setq midSta (/ (+ sSta eSta) 2.0))
        (setq gw    (ram:calc-gauge-widening r 3.8))
        (if (or (= mode "BG") (ram:is-dual-gauge-p mode))
          (progn
            (setq bgRes (ram:calc-cant
                          (ram:get 'cant 'bgEffGauge) speed r
                          (ram:get 'cant 'bgActualCant) (min lsIn lsOut)
                          (if (ram:is-dual-gauge-p mode) 145.0 (ram:get 'cant 'bgMaxCant))
                          (ram:get 'cant 'bgMaxCd)
                          (ram:get 'cant 'bgMaxCx) gradLim))
            (setq records
              (cons (append (list (cons 'chainage midSta) (cons 'gauge "BG")
                                  (cons 'radius r) (cons 'speed speed) (cons 'widening gw)
                                  (cons 'tsSta (- sSta lsIn)) (cons 'scSta sSta)
                                  (cons 'csSta eSta) (cons 'stSta (+ eSta lsOut)))
                            bgRes)
                    records))
          )
        )
        (if (or (= mode "MG") (ram:is-dual-gauge-p mode))
          (progn
            (setq mgRes (ram:calc-cant
                          (ram:get 'cant 'mgEffGauge) speed r
                          (ram:get 'cant 'mgActualCant) (min lsIn lsOut)
                          (ram:get 'cant 'mgMaxCant) (ram:get 'cant 'mgMaxCd)
                          (ram:get 'cant 'mgMaxCx) gradLim))
            (setq records
              (cons (append (list (cons 'chainage midSta) (cons 'gauge "MG")
                                  (cons 'radius r) (cons 'speed speed) (cons 'widening gw)
                                  (cons 'tsSta (- sSta lsIn)) (cons 'scSta sSta)
                                  (cons 'csSta eSta) (cons 'stSta (+ eSta lsOut)))
                            mgRes)
                    records))
          )
        )
      )
    )
  )
  (ram:set 'cant 'records (reverse records))
  (princ (strcat "\n[RAM] Cant, runoff gradient & widening recalculated (" mode ")."))
  (reverse records)
)

(defun ram:cant-render-diagram (pt / x0 y0 records rec pts startSta yScale ht )
  (if pt
    (progn
      (ram:create-project-layers)
      (ram:clear-layer "RAM-CANT-DIAG")
      (setq x0 (car pt) y0 (cadr pt) yScale 0.25 ht (ram:text-ht 1.6))
      (setq startSta (ram:get 'halign 'startChainage))
      (setq records (ram:get 'cant 'records))
      (ram:draw-line (list x0 y0) (list (+ x0 (- (ram:get 'project 'endStation) startSta)) y0) "RAM-CANT-DIAG")
      (ram:draw-text (list (- x0 36.0) y0 0.0) "Cant Diagram (mm)" ht "RAM-CANT-DIAG" 0.0 0 0)
      (foreach rec records
        (setq pts
          (list
            (list (+ x0 (- (cdr (assoc 'tsSta rec)) startSta)) y0)
            (list (+ x0 (- (cdr (assoc 'scSta rec)) startSta)) (+ y0 (* (cdr (assoc 'Ca rec)) yScale)))
            (list (+ x0 (- (cdr (assoc 'csSta rec)) startSta)) (+ y0 (* (cdr (assoc 'Ca rec)) yScale)))
            (list (+ x0 (- (cdr (assoc 'stSta rec)) startSta)) y0)
          )
        )
        (ram:draw-lwpoly pts "RAM-CANT-DIAG" nil)
        (ram:draw-text
          (list (+ x0 (- (cdr (assoc 'chainage rec)) startSta))
                (+ y0 (* (cdr (assoc 'Ca rec)) yScale) ht) 0.0)
          (strcat (cdr (assoc 'gauge rec)) " Ca=" (rtos (cdr (assoc 'Ca rec)) 2 0)
                  "mm  GW=" (rtos (cdr (assoc 'widening rec)) 2 0) "mm")
          (* ht 0.85) "RAM-CANT-DIAG" 0.0 1 0
        )
      )
    )
  )
)

(defun ram:draw-cant-diagram ( / pt )
  (setq pt (getpoint "\nPick insertion point for Cant Runoff Diagram: "))
  (if pt
    (progn
      (ram:set 'dynamic 'cantDiagPt pt)
      (ram:cant-render-diagram pt)
      (princ "\n[RAM] Cant runoff diagram drawn on RAM-CANT-DIAG (dynamic auto-update enabled).")
    )
  )
)

(defun ram:cant-redraw-diagram-auto ( / pt )
  (setq pt (ram:get 'dynamic 'cantDiagPt))
  (if pt (ram:cant-render-diagram pt))
)

(defun ram:dlg-chainage-cant ( / dclFile dclId act intervals idx )
  (setq dclFile (ram:path "dcl/RAM_ChainageCant.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_chainage_cant" dclId)))
    (progn (alert "Failed to load RAM_ChainageCant.dcl") nil)
    (progn
      (setq intervals '("5" "10" "20" "25" "50" "100"))
      (start_list "pop_interval")
      (mapcar 'add_list intervals)
      (end_list)
      (setq idx (vl-position (rtos (ram:get 'chainage 'interval) 2 0) intervals))
      (set_tile "pop_interval" (itoa (if idx idx 3)))
      (set_tile "chk_key_sta"  (if (ram:get 'chainage 'includeKeyStations) "1" "0"))

      (start_list "pop_gauge")
      (mapcar 'add_list '("BG" "MG" "Dual Gauge"))
      (end_list)
      (set_tile "pop_gauge"
        (cond
          ((= (ram:get 'cant 'gaugeMode) "BG") "0")
          ((= (ram:get 'cant 'gaugeMode) "MG") "1")
          (T "2")
        )
      )
      (set_tile "ed_speed"     (rtos (ram:get 'halign 'designSpeed) 2 1))
      (set_tile "ed_grad_lim"  (rtos (ram:get 'cant 'cantGradLimit) 2 0))
      (set_tile "ed_bg_gauge"  (rtos (ram:get 'cant 'bgEffGauge) 2 1))
      (set_tile "ed_bg_ca"     (rtos (ram:get 'cant 'bgActualCant) 2 1))
      (set_tile "ed_mg_gauge"  (rtos (ram:get 'cant 'mgEffGauge) 2 1))
      (set_tile "ed_mg_ca"     (rtos (ram:get 'cant 'mgActualCant) 2 1))

      (start_list "lst_cant")
      (foreach c (ram:get 'cant 'records)
        (add_list
          (strcat (ram:fmt-chainage-eq (cdr (assoc 'chainage c)) 2) " | "
                  (cdr (assoc 'gauge c)) " | R=" (rtos (cdr (assoc 'radius c)) 2 0)
                  " | Ce=" (rtos (cdr (assoc 'Ce c)) 2 1)
                  " | Ca=" (rtos (cdr (assoc 'Ca c)) 2 1)
                  " | GW=" (rtos (cdr (assoc 'widening c)) 2 0)
                  " | " (ram:fmt-slope-ratio (cdr (assoc 'gradDen c)))
                  " | " (cdr (assoc 'status c)))
        )
      )
      (end_list)

      (action_tile "btn_diag" "(ram:cant-save-tiles intervals)(done_dialog 2)")
      (action_tile "accept"   "(ram:cant-save-tiles intervals)(done_dialog 1)")
      (action_tile "cancel"   "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (cond
        ((= act 1) (ram:rebuild-alignment))
        ((= act 2)
         (ram:rebuild-alignment)
         (ram:with-undo 'ram:draw-cant-diagram)
        )
      )
    )
  )
)

(defun ram:cant-save-tiles (intervals / gMode )
  (ram:set 'chainage 'interval (atof (nth (atoi (get_tile "pop_interval")) intervals)))
  (ram:set 'chainage 'includeKeyStations (= (get_tile "chk_key_sta") "1"))
  (setq gMode (nth (atoi (get_tile "pop_gauge")) '("BG" "MG" "Dual Gauge")))
  (ram:set 'cant 'gaugeMode gMode)
  (ram:set 'project 'gaugeMode gMode)
  (ram:set 'halign 'designSpeed (ram:to-real (get_tile "ed_speed") 120.0))
  (ram:set 'cant 'cantGradLimit (ram:to-real (get_tile "ed_grad_lim") 720.0))
  (ram:set 'project 'cantGradLimit (ram:to-real (get_tile "ed_grad_lim") 720.0))
  (ram:set 'cant 'bgEffGauge   (ram:to-real (get_tile "ed_bg_gauge") 1750.0))
  (ram:set 'cant 'bgActualCant (ram:to-real (get_tile "ed_bg_ca") 85.0))
  (ram:set 'cant 'mgEffGauge   (ram:to-real (get_tile "ed_mg_gauge") 1072.0))
  (ram:set 'cant 'mgActualCant (ram:to-real (get_tile "ed_mg_ca") 55.0))
)

(princ)
