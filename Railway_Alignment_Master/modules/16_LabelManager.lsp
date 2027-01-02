;;; ===========================================================================
;;; 16_LabelManager.lsp - Labels (RAMLBL) v1.0
;;; Unified information display & label styling across:
;;;   - Survey Points (P / E / N / Z / D + Leader tick)
;;;   - Horizontal Alignment (Stations, TS/SC/CS/ST, Curve Data, ROW)
;;;   - Ground & Vertical Profile (PVI, Grade 1:N & %, High/Low, Structures)
;;;   - Surface Grid Spot Elevations & Structure Plan Callouts
;;; Pure entmakex (AutoCAD LT-safe) & 1-step Undo-safe.
;;; ===========================================================================

(defun ram:lbl-defaults ( / )
  (list
    (cons 'ptNum   T)
    (cons 'ptElev  T)
    (cons 'ptDesc  T)
    (cons 'ptEast  nil)
    (cons 'ptNorth nil)
    (cons 'ptLead  T)
    (cons 'alSta   T)
    (cons 'alGeom  T)
    (cons 'alCurv  T)
    (cons 'alRow   nil)
    (cons 'prPvi   T)
    (cons 'prGrad  T)
    (cons 'prHl    T)
    (cons 'prStr   T)
    (cons 'sfSpot  nil)
    (cons 'stPlan  T)
    (cons 'textMm  1.6)
    (cons 'staStep 50.0)
    (cons 'prec    3)
  )
)

(defun ram:lbl-cfg ( / cfg )
  (setq cfg (ram:get 'labels 'config))
  (if (not cfg)
    (progn
      (setq cfg (ram:lbl-defaults))
      (ram:set 'labels 'config cfg)
    )
  )
  cfg
)

(defun ram:lbl-get (key / p )
  (setq p (assoc key (ram:lbl-cfg)))
  (if p (cdr p) nil)
)

(defun ram:lbl-set (key val / cfg old )
  (setq cfg (ram:lbl-cfg))
  (setq old (assoc key cfg))
  (if old
    (setq cfg (subst (cons key val) old cfg))
    (setq cfg (append cfg (list (cons key val))))
  )
  (ram:set 'labels 'config cfg)
)

(defun ram:lbl-clear-all ( / )
  (ram:clear-layer "RAM-PT-LABEL")
  (ram:clear-layer "RAM-HAL-LBL")
  (ram:clear-layer "RAM-SRF-CLBL")
  (princ "\n[RAM] Cleared Point, Alignment, and Surface label layers.")
  T
)

;; Collision de-overlap helper: bumps label anchor along (dirX, dirY) when within minDist
(defun ram:lbl-deoverlap-offset (pt placed ht dirX dirY / cur minDist tries hit )
  (setq cur pt minDist (* 2.8 ht) tries 0)
  (while (< tries 8)
    (setq hit nil)
    (foreach p placed
      (if (< (ram:dist2d cur p) minDist)
        (setq hit T)
      )
    )
    (if hit
      (progn
        (setq cur (list (+ (car cur) (* dirX ht 1.45)) (+ (cadr cur) (* dirY ht 1.45)) 0.0))
        (setq tries (1+ tries))
      )
      (setq tries 99)
    )
  )
  cur
)

(defun ram:lbl-draw-points ( ht prec / pts cnt x y z pid desc lines ly offX offY anchor placed )
  (setq pts (ram:get 'points 'list))
  (setq cnt 0 placed '())
  (ram:ensure-layer "RAM-PT-LABEL" 7 "CONTINUOUS" 13)
  (ram:clear-layer "RAM-PT-LABEL")
  (foreach pt pts
    (setq pid  (ram:safe-str (nth 0 pt)))
    (setq x    (float (nth 1 pt)))
    (setq y    (float (nth 2 pt)))
    (setq z    (float (nth 3 pt)))
    (setq desc (ram:safe-str (nth 4 pt)))
    (setq lines '())
    (if (ram:lbl-get 'ptNum)   (setq lines (append lines (list (strcat "P:" pid)))))
    (if (ram:lbl-get 'ptElev)  (setq lines (append lines (list (strcat "EL:" (rtos z 2 prec))))))
    (if (and (ram:lbl-get 'ptDesc) (/= desc "")) (setq lines (append lines (list desc))))
    (if (ram:lbl-get 'ptEast)  (setq lines (append lines (list (strcat "E:" (rtos x 2 prec))))))
    (if (ram:lbl-get 'ptNorth) (setq lines (append lines (list (strcat "N:" (rtos y 2 prec))))))
    (if lines
      (progn
        (setq offX (* 1.4 ht) offY (* 1.2 ht))
        (setq anchor (ram:lbl-deoverlap-offset (list (+ x offX) (+ y offY) 0.0) placed ht 0.0 1.35))
        (setq placed (cons anchor placed))
        (if (ram:lbl-get 'ptLead)
          (progn
            (ram:draw-line (list x y 0.0) anchor "RAM-PT-LABEL")
            (ram:draw-line anchor (list (+ (car anchor) (* 4.0 ht)) (cadr anchor) 0.0) "RAM-PT-LABEL")
          )
        )
        (setq ly (+ (cadr anchor) (* 0.35 ht)))
        (foreach ln lines
          (ram:draw-text (list (+ (car anchor) (* 0.25 ht)) ly 0.0) ln ht "RAM-PT-LABEL" 0.0 0 0)
          (setq ly (- ly (* 1.32 ht)))
        )
        (setq cnt (1+ cnt))
      )
    )
  )
  cnt
)

(defun ram:lbl-draw-alignment ( ht prec / elems pis step s0 sEnd sta pt az nx ny
                                          rowOff cnt elTag elType rVal lsIn lsOut placed lblPt )
  (setq elems (ram:get 'halign 'elements))
  (setq pis   (ram:get 'halign 'pis))
  (setq step  (ram:lbl-get 'staStep))
  (if (or (not step) (<= step 0.0)) (setq step 50.0))
  (setq rowOff (ram:get 'project 'rowOffset))
  (if (or (not rowOff) (<= rowOff 0.0)) (setq rowOff 15.0))
  (setq cnt 0 placed '())
  (ram:ensure-layer "RAM-HAL-LBL" 2 "CONTINUOUS" 15)
  (ram:clear-layer "RAM-HAL-LBL")

  (if elems
    (progn
      (setq s0   (nth 2 (car elems)))
      (setq sEnd (nth 3 (last elems)))

      ;; 1. Major station ticks + station labels (honoring station equations)
      (if (ram:lbl-get 'alSta)
        (progn
          (setq sta s0)
          (while (<= sta (+ sEnd 0.001))
            (setq pt (ram:ha-point-at-sta sta))
            (setq az (ram:ha-azimuth-at-sta sta))
            (if (and pt az)
              (progn
                (setq nx (- (sin az)) ny (cos az))
                (ram:draw-line
                  (list (+ (car pt) (* nx ht -0.9)) (+ (cadr pt) (* ny ht -0.9)) 0.0)
                  (list (+ (car pt) (* nx ht 0.9))  (+ (cadr pt) (* ny ht 0.9))  0.0)
                  "RAM-HAL-LBL"
                )
                (setq lblPt (ram:lbl-deoverlap-offset
                              (list (+ (car pt) (* nx ht 1.4)) (+ (cadr pt) (* ny ht 1.4)) 0.0)
                              placed ht nx ny))
                (setq placed (cons lblPt placed))
                (ram:draw-text
                  lblPt
                  (strcat "STA " (ram:fmt-chainage-eq sta (min 2 prec)))
                  (* 0.92 ht) "RAM-HAL-LBL" (+ az (/ pi 2.0)) 0 1
                )
                (if (ram:lbl-get 'alRow)
                  (progn
                    (ram:draw-text
                      (list (+ (car pt) (* nx rowOff)) (+ (cadr pt) (* ny rowOff)) 0.0)
                      (strcat "ROW-L +" (rtos rowOff 2 1) "m")
                      (* 0.72 ht) "RAM-HAL-LBL" az 1 1
                    )
                    (ram:draw-text
                      (list (- (car pt) (* nx rowOff)) (- (cadr pt) (* ny rowOff)) 0.0)
                      (strcat "ROW-R -" (rtos rowOff 2 1) "m")
                      (* 0.72 ht) "RAM-HAL-LBL" az 1 1
                    )
                  )
                )
                (setq cnt (1+ cnt))
              )
            )
            (setq sta (+ sta step))
          )
        )
      )

      ;; 2. Geometry transition point labels (TS / SC / CS / ST) with collision de-overlap
      (if (ram:lbl-get 'alGeom)
        (foreach el elems
          (setq elType (strcase (ram:safe-str (nth 1 el))))
          (setq pt (ram:ha-point-at-sta (nth 2 el)))
          (setq az (ram:ha-azimuth-at-sta (nth 2 el)))
          (setq elTag
            (cond
              ((wcmatch elType "*TRANS*IN*") "TS")
              ((wcmatch elType "*ARC*,*CIRC*") "SC/PC")
              ((wcmatch elType "*TRANS*OUT*") "CS")
              (T "PT/ST")
            )
          )
          (if (and pt az)
            (progn
              (setq nx (- (sin az)) ny (cos az))
              (setq lblPt (ram:lbl-deoverlap-offset
                            (list (- (car pt) (* nx ht 2.2)) (- (cadr pt) (* ny ht 2.2)) 0.0)
                            placed ht (- nx) (- ny)))
              (setq placed (cons lblPt placed))
              (ram:draw-text
                lblPt
                (strcat elTag " " (ram:fmt-chainage-eq (nth 2 el) (min 2 prec)))
                (* 0.85 ht) "RAM-HAL-LBL" (+ az (/ pi 2.0)) 2 1
              )
              (setq cnt (1+ cnt))
            )
          )
        )
      )

      ;; 3. Curve data callouts at PI vertices (R, Ls In / Ls Out)
      (if (and (ram:lbl-get 'alCurv) pis)
        (foreach piRec pis
          (setq rVal  (if (numberp (nth 3 piRec)) (float (nth 3 piRec)) 0.0))
          (setq lsIn  (if (numberp (nth 4 piRec)) (float (nth 4 piRec)) 0.0))
          (setq lsOut (if (numberp (nth 5 piRec)) (float (nth 5 piRec)) 0.0))
          (if (> rVal 0.0)
            (progn
              (ram:draw-symbol-diamond (list (nth 1 piRec) (nth 2 piRec) 0.0) (* 1.1 ht) "RAM-HAL-LBL")
              (ram:draw-text
                (list (+ (nth 1 piRec) (* 1.6 ht)) (+ (nth 2 piRec) (* 1.6 ht)) 0.0)
                (strcat (ram:safe-str (nth 0 piRec))
                        "  R=" (rtos rVal 2 1) "m"
                        "  Ls=" (rtos lsIn 2 0) "/" (rtos lsOut 2 0) "m")
                (* 0.90 ht) "RAM-HAL-LBL" 0.0 0 0
              )
              (setq cnt (1+ cnt))
            )
          )
        )
      )
    )
  )
  cnt
)

(defun ram:lbl-draw-profile ( ht prec / samps pvis curves insPt hScale vScale vExag s0 datum
                                        cnt px py p1 p2 gVal gPct gRatio kVal lenV hlSta hlZ )
  (setq samps  (ram:get 'profile 'samples))
  (setq pvis   (ram:get 'valign 'pvis))
  (setq curves (ram:get 'valign 'curves))
  (setq insPt  (ram:get 'profile 'insertPt))
  (if (not insPt) (setq insPt '(0.0 0.0 0.0)))
  (setq hScale (ram:get 'profile 'hScale))
  (setq vScale (ram:get 'profile 'vScale))
  (if (or (not hScale) (<= hScale 0.0)) (setq hScale 1000.0))
  (if (or (not vScale) (<= vScale 0.0)) (setq vScale 100.0))
  (setq vExag (/ hScale vScale))
  (setq datum (ram:get 'profile 'datumValue))
  (if (not datum) (setq datum 0.0))
  (setq cnt 0)
  (ram:ensure-layer "RAM-PROF-PVI" 6 "CONTINUOUS" 18)

  (if (and samps pvis)
    (progn
      (setq s0 (car (car samps)))

      ;; 1. PVI callout labels (Station, Elevation, Curve Length, K-value)
      (if (ram:lbl-get 'prPvi)
        (foreach pvi pvis
          (setq lenV (if (numberp (nth 3 pvi)) (float (nth 3 pvi)) 0.0))
          (setq px (+ (car insPt) (- (nth 1 pvi) s0)))
          (setq py (+ (cadr insPt) (* (- (nth 2 pvi) datum) vExag)))
          (setq kVal (if (> lenV 0.0)
                       (strcat "  L=" (rtos lenV 2 0) "m")
                       ""))
          (ram:draw-line (list px py 0.0) (list px (+ py (* 6.0 ht)) 0.0) "RAM-PROF-PVI")
          (ram:draw-text
            (list (+ px (* 0.4 ht)) (+ py (* 6.2 ht)) 0.0)
            (strcat (ram:safe-str (nth 0 pvi))
                    "  STA " (ram:fmt-chainage-eq (nth 1 pvi) (min 2 prec))
                    "  EL " (rtos (nth 2 pvi) 2 prec) kVal)
            (* 0.88 ht) "RAM-PROF-PVI" 0.0 0 0
          )
          (setq cnt (1+ cnt))
        )
      )

      ;; 2. Grade slope labels (1:N & %) between consecutive PVIs
      (if (and (ram:lbl-get 'prGrad) (>= (length pvis) 2))
        (progn
          (setq p1 (car pvis))
          (foreach p2 (cdr pvis)
            (if (> (abs (- (nth 1 p2) (nth 1 p1))) 0.001)
              (progn
                (setq gVal   (/ (- (nth 2 p2) (nth 2 p1)) (- (nth 1 p2) (nth 1 p1))))
                (setq gPct   (* 100.0 gVal))
                (setq gRatio (if (> (abs gVal) 1e-6)
                               (strcat "1:" (rtos (abs (/ 1.0 gVal)) 2 0))
                               "LEVEL"))
                (setq px (+ (car insPt) (- (/ (+ (nth 1 p1) (nth 1 p2)) 2.0) s0)))
                (setq py (+ (cadr insPt) (* (- (/ (+ (nth 2 p1) (nth 2 p2)) 2.0) datum) vExag) (* 2.0 ht)))
                (ram:draw-text
                  (list px py 0.0)
                  (strcat (if (>= gVal 0.0) "+" "") (rtos gPct 2 2) "% (" gRatio ")")
                  (* 0.82 ht) "RAM-PROF-PVI" 0.0 1 1
                )
                (setq cnt (1+ cnt))
              )
            )
            (setq p1 p2)
          )
        )
      )

      ;; 3. Crest / Sag High-Low marker labels inside vertical curves
      (if (and (ram:lbl-get 'prHl) curves)
        (foreach vc curves
          (setq hlSta (/ (+ (nth 1 vc) (nth 2 vc)) 2.0))
          (setq hlZ (ram:va-eval-elev hlSta pvis curves))
          (if hlZ
            (progn
              (setq px (+ (car insPt) (- hlSta s0)))
              (setq py (+ (cadr insPt) (* (- hlZ datum) vExag)))
              (ram:draw-symbol-diamond (list px py 0.0) (* 0.8 ht) "RAM-PROF-PVI")
              (ram:draw-text
                (list px (- py (* 3.2 ht)) 0.0)
                (strcat "VC MID " (ram:fmt-chainage-eq hlSta (min 2 prec)) " EL " (rtos hlZ 2 prec))
                (* 0.78 ht) "RAM-PROF-PVI" 0.0 1 1
              )
              (setq cnt (1+ cnt))
            )
          )
        )
      )

      ;; 4. Projected structure labels on Profile
      (if (ram:lbl-get 'prStr)
        (foreach s (ram:get 'structures 'list)
          (setq hlZ (ram:va-eval-elev (nth 2 s) pvis curves))
          (if hlZ
            (progn
              (setq px (+ (car insPt) (- (nth 2 s) s0)))
              (setq py (+ (cadr insPt) (* (- hlZ datum) vExag)))
              (ram:draw-text
                (list (+ px (* 0.4 ht)) (- py (* 6.5 ht)) 0.0)
                (strcat (ram:safe-str (nth 0 s)) " (" (ram:safe-str (nth 1 s)) ") "
                        (ram:fmt-chainage-eq (nth 2 s) 1))
                (* 0.78 ht) "RAM-PROF-PVI" 0.0 0 0
              )
              (setq cnt (1+ cnt))
            )
          )
        )
      )
    )
  )
  cnt
)

(defun ram:lbl-draw-structures ( ht / structs cnt pt az nx ny )
  (setq structs (ram:get 'structures 'list))
  (setq cnt 0)
  (ram:ensure-layer "RAM-STRUCT-MRK" 6 "CONTINUOUS" 25)
  (if (and (ram:lbl-get 'stPlan) structs (ram:get 'halign 'elements))
    (foreach s structs
      (setq pt (ram:ha-point-at-sta (nth 2 s)))
      (setq az (ram:ha-azimuth-at-sta (nth 2 s)))
      (if (and pt az)
        (progn
          (setq nx (- (sin az)) ny (cos az))
          (ram:draw-line
            (list (car pt) (cadr pt) 0.0)
            (list (+ (car pt) (* nx 6.0 ht)) (+ (cadr pt) (* ny 6.0 ht)) 0.0)
            "RAM-STRUCT-MRK"
          )
          (ram:draw-text
            (list (+ (car pt) (* nx 6.4 ht)) (+ (cadr pt) (* ny 6.4 ht)) 0.0)
            (strcat (ram:safe-str (nth 0 s)) " | " (ram:safe-str (nth 1 s))
                    " | " (ram:fmt-chainage-eq (nth 2 s) 1)
                    (if (> (nth 3 s) 0.0) (strcat " | Span " (rtos (nth 3 s) 2 1) "m") ""))
            (* 0.85 ht) "RAM-STRUCT-MRK" 0.0 0 0
          )
          (setq cnt (1+ cnt))
        )
      )
    )
  )
  cnt
)

(defun ram:lbl-apply-all ( / mm ht prec nPt nAl nPr nSt nSf )
  (setq mm   (ram:lbl-get 'textMm))
  (if (or (not mm) (<= mm 0.0)) (setq mm 1.6))
  (setq ht   (ram:text-ht mm))
  (setq prec (ram:lbl-get 'prec))
  (if (or (not prec) (< prec 0)) (setq prec 3))
  (setq nPt (ram:lbl-draw-points ht prec))
  (setq nAl (ram:lbl-draw-alignment ht prec))
  (setq nPr (ram:lbl-draw-profile ht prec))
  (setq nSt (ram:lbl-draw-structures ht))
  (setq nSf 0)
  (if (and (ram:lbl-get 'sfSpot) (fboundp 'ram:srf-get-elev) (ram:get 'surface 'triangles))
    (progn
      (ram:ensure-layer "RAM-SRF-CLBL" 2 "CONTINUOUS" 13)
      (foreach pt (ram:get 'points 'list)
        (ram:draw-text
          (list (+ (nth 1 pt) (* 0.5 ht)) (- (nth 2 pt) (* 1.6 ht)) 0.0)
          (strcat "EG " (rtos (nth 3 pt) 2 2))
          (* 0.72 ht) "RAM-SRF-CLBL" 0.0 0 0
        )
        (setq nSf (1+ nSf))
      )
    )
  )
  (princ (strcat "\n[RAM] Labels updated -> Points: " (itoa nPt)
                 " | Alignment: " (itoa nAl)
                 " | Profile: " (itoa nPr)
                 " | Structures: " (itoa nSt)
                 " | Surface: " (itoa nSf) "\n"))
  T
)

;; Silent auto-update for active labels during dynamic sync (respects liveLabels toggle)
(defun ram:lbl-redraw-active-auto ( / mm ht prec )
  (setq mm (if (ram:lbl-get 'textMm) (ram:lbl-get 'textMm) 1.6))
  (setq ht (ram:text-ht mm))
  (setq prec (if (ram:lbl-get 'prec) (ram:lbl-get 'prec) 3))
  (if (and (ram:get 'points 'list)
           (or (ram:lbl-get 'ptNum) (ram:lbl-get 'ptElev) (ram:lbl-get 'ptDesc)
               (ram:lbl-get 'ptEast) (ram:lbl-get 'ptNorth)))
    (ram:lbl-draw-points ht prec)
  )
  (if (and (ram:get 'halign 'elements)
           (or (ram:lbl-get 'alSta) (ram:lbl-get 'alGeom) (ram:lbl-get 'alCurv) (ram:lbl-get 'alRow)))
    (ram:lbl-draw-alignment ht prec)
  )
  (if (and (ram:get 'valign 'pvis)
           (or (ram:lbl-get 'prPvi) (ram:lbl-get 'prGrad) (ram:lbl-get 'prHl) (ram:lbl-get 'prStr)))
    (ram:lbl-draw-profile ht prec)
  )
  (if (and (ram:get 'structures 'list) (ram:lbl-get 'stPlan))
    (ram:lbl-draw-structures ht)
  )
  T
)

(defun ram:lbl-apply-preset ( mode / )
  (cond
    ((= mode "ALL")
      (foreach k '("lbl_pt_num" "lbl_pt_elev" "lbl_pt_desc" "lbl_pt_east" "lbl_pt_north" "lbl_pt_lead"
                   "lbl_al_sta" "lbl_al_geom" "lbl_al_curv" "lbl_al_row"
                   "lbl_pr_pvi" "lbl_pr_grad" "lbl_pr_hl" "lbl_pr_str"
                   "lbl_sf_spot" "lbl_st_plan")
        (set_tile k "1")
      )
      (set_tile "lbl_status" "Preset applied: All Labels ON.")
    )
    ((= mode "PRINT")
      (foreach k '("lbl_pt_num" "lbl_pt_elev"
                   "lbl_al_sta" "lbl_al_geom" "lbl_al_curv"
                   "lbl_pr_pvi" "lbl_pr_grad" "lbl_pr_hl" "lbl_pr_str"
                   "lbl_st_plan")
        (set_tile k "1")
      )
      (foreach k '("lbl_pt_desc" "lbl_pt_east" "lbl_pt_north" "lbl_pt_lead"
                   "lbl_al_row" "lbl_sf_spot")
        (set_tile k "0")
      )
      (set_tile "lbl_status" "Preset applied: Print Minimal (clean plotting).")
    )
    ((= mode "SURVEY")
      (foreach k '("lbl_pt_num" "lbl_pt_elev" "lbl_pt_desc" "lbl_pt_east" "lbl_pt_north" "lbl_pt_lead"
                   "lbl_sf_spot" "lbl_st_plan")
        (set_tile k "1")
      )
      (foreach k '("lbl_al_sta" "lbl_al_geom" "lbl_al_curv" "lbl_al_row"
                   "lbl_pr_pvi" "lbl_pr_grad" "lbl_pr_hl" "lbl_pr_str")
        (set_tile k "0")
      )
      (set_tile "lbl_status" "Preset applied: Field Survey (Points & Surface).")
    )
  )
)

(defun ram:lbl-autoscale-tiles ( / sc mm step )
  (setq sc (ram:get 'project 'plotScale))
  (if (or (not sc) (<= sc 0.0)) (setq sc 1000.0))
  (cond
    ((<= sc 500.0)  (setq mm 1.8 step 20.0))
    ((<= sc 1000.0) (setq mm 1.6 step 50.0))
    ((<= sc 2500.0) (setq mm 2.0 step 100.0))
    (T              (setq mm 2.2 step 200.0))
  )
  (set_tile "lbl_ht"   (rtos mm 2 2))
  (set_tile "lbl_step" (rtos step 2 1))
  (set_tile "lbl_status"
    (strcat "Auto-Scaled for 1:" (rtos sc 2 0) " -> " (rtos mm 2 1) "mm, step " (rtos step 2 0) "m.")
  )
)

(defun ram:dlg-label-manager ( / dclFile dclId result )
  (setq dclFile (ram:path "dcl/RAM_Labels.dcl"))
  (if (not (findfile dclFile))
    (alert (strcat "Missing DCL file:\n" dclFile))
    (progn
      (setq dclId (load_dialog dclFile))
      (if (and dclId (new_dialog "ram_label_manager" dclId))
        (progn
          (set_tile "lbl_pt_num"   (if (ram:lbl-get 'ptNum)   "1" "0"))
          (set_tile "lbl_pt_elev"  (if (ram:lbl-get 'ptElev)  "1" "0"))
          (set_tile "lbl_pt_desc"  (if (ram:lbl-get 'ptDesc)  "1" "0"))
          (set_tile "lbl_pt_east"  (if (ram:lbl-get 'ptEast)  "1" "0"))
          (set_tile "lbl_pt_north" (if (ram:lbl-get 'ptNorth) "1" "0"))
          (set_tile "lbl_pt_lead"  (if (ram:lbl-get 'ptLead)  "1" "0"))
          (set_tile "lbl_al_sta"   (if (ram:lbl-get 'alSta)   "1" "0"))
          (set_tile "lbl_al_geom"  (if (ram:lbl-get 'alGeom)  "1" "0"))
          (set_tile "lbl_al_curv"  (if (ram:lbl-get 'alCurv)  "1" "0"))
          (set_tile "lbl_al_row"   (if (ram:lbl-get 'alRow)   "1" "0"))
          (set_tile "lbl_pr_pvi"   (if (ram:lbl-get 'prPvi)   "1" "0"))
          (set_tile "lbl_pr_grad"  (if (ram:lbl-get 'prGrad)  "1" "0"))
          (set_tile "lbl_pr_hl"    (if (ram:lbl-get 'prHl)    "1" "0"))
          (set_tile "lbl_pr_str"   (if (ram:lbl-get 'prStr)   "1" "0"))
          (set_tile "lbl_sf_spot"  (if (ram:lbl-get 'sfSpot)  "1" "0"))
          (set_tile "lbl_st_plan"  (if (ram:lbl-get 'stPlan)  "1" "0"))
          (set_tile "lbl_ht"       (rtos (if (ram:lbl-get 'textMm)  (ram:lbl-get 'textMm)  1.6) 2 2))
          (set_tile "lbl_step"     (rtos (if (ram:lbl-get 'staStep) (ram:lbl-get 'staStep) 50.0) 2 1))
          (set_tile "lbl_prec"     (itoa (if (ram:lbl-get 'prec)    (ram:lbl-get 'prec)    3)))

          (action_tile "btn_pre_all"    "(ram:lbl-apply-preset \"ALL\")")
          (action_tile "btn_pre_print"  "(ram:lbl-apply-preset \"PRINT\")")
          (action_tile "btn_pre_survey" "(ram:lbl-apply-preset \"SURVEY\")")
          (action_tile "btn_autoscale"  "(ram:lbl-autoscale-tiles)")

          (action_tile "btn_apply"
            (strcat
              "(ram:lbl-set 'ptNum   (= (get_tile \"lbl_pt_num\")   \"1\"))"
              "(ram:lbl-set 'ptElev  (= (get_tile \"lbl_pt_elev\")  \"1\"))"
              "(ram:lbl-set 'ptDesc  (= (get_tile \"lbl_pt_desc\")  \"1\"))"
              "(ram:lbl-set 'ptEast  (= (get_tile \"lbl_pt_east\")  \"1\"))"
              "(ram:lbl-set 'ptNorth (= (get_tile \"lbl_pt_north\") \"1\"))"
              "(ram:lbl-set 'ptLead  (= (get_tile \"lbl_pt_lead\")  \"1\"))"
              "(ram:lbl-set 'alSta   (= (get_tile \"lbl_al_sta\")   \"1\"))"
              "(ram:lbl-set 'alGeom  (= (get_tile \"lbl_al_geom\")  \"1\"))"
              "(ram:lbl-set 'alCurv  (= (get_tile \"lbl_al_curv\")  \"1\"))"
              "(ram:lbl-set 'alRow   (= (get_tile \"lbl_al_row\")   \"1\"))"
              "(ram:lbl-set 'prPvi   (= (get_tile \"lbl_pr_pvi\")   \"1\"))"
              "(ram:lbl-set 'prGrad  (= (get_tile \"lbl_pr_grad\")  \"1\"))"
              "(ram:lbl-set 'prHl    (= (get_tile \"lbl_pr_hl\")    \"1\"))"
              "(ram:lbl-set 'prStr   (= (get_tile \"lbl_pr_str\")   \"1\"))"
              "(ram:lbl-set 'sfSpot  (= (get_tile \"lbl_sf_spot\")  \"1\"))"
              "(ram:lbl-set 'stPlan  (= (get_tile \"lbl_st_plan\")  \"1\"))"
              "(ram:lbl-set 'textMm  (max 0.5 (ram:to-real (get_tile \"lbl_ht\") 1.6)))"
              "(ram:lbl-set 'staStep (max 5.0 (ram:to-real (get_tile \"lbl_step\") 50.0)))"
              "(ram:lbl-set 'prec    (max 0 (min 4 (atoi (get_tile \"lbl_prec\")))))"
              "(done_dialog 1)"
            )
          )
          (action_tile "btn_clear" "(done_dialog 2)")
          (action_tile "cancel"    "(done_dialog 0)")

          (setq result (start_dialog))
          (unload_dialog dclId)
          (cond
            ((= result 1) (ram:with-undo 'ram:lbl-apply-all))
            ((= result 2) (ram:with-undo 'ram:lbl-clear-all))
            (T (princ))
          )
        )
        (if dclId (unload_dialog dclId))
      )
    )
  )
)

(defun ram:lbl-cmd-points ( / mm ht prec n )
  (setq mm (if (ram:lbl-get 'textMm) (ram:lbl-get 'textMm) 1.6))
  (setq ht (ram:text-ht mm))
  (setq prec (if (ram:lbl-get 'prec) (ram:lbl-get 'prec) 3))
  (setq n (ram:lbl-draw-points ht prec))
  (princ (strcat "\n[RAM] Point labels updated: " (itoa n) "\n"))
  T
)

(defun ram:lbl-cmd-alignment ( / mm ht prec n )
  (setq mm (if (ram:lbl-get 'textMm) (ram:lbl-get 'textMm) 1.6))
  (setq ht (ram:text-ht mm))
  (setq prec (if (ram:lbl-get 'prec) (ram:lbl-get 'prec) 3))
  (setq n (ram:lbl-draw-alignment ht prec))
  (princ (strcat "\n[RAM] Alignment labels updated: " (itoa n) "\n"))
  T
)

(defun ram:lbl-cmd-profile ( / mm ht prec n )
  (setq mm (if (ram:lbl-get 'textMm) (ram:lbl-get 'textMm) 1.6))
  (setq ht (ram:text-ht mm))
  (setq prec (if (ram:lbl-get 'prec) (ram:lbl-get 'prec) 3))
  (setq n (ram:lbl-draw-profile ht prec))
  (princ (strcat "\n[RAM] Profile labels updated: " (itoa n) "\n"))
  T
)

(defun c:RAMLBL    () (ram:dlg-label-manager) (princ))
(defun c:RAMLBLPT  () (ram:with-undo 'ram:lbl-cmd-points) (princ))
(defun c:RAMLBLAL  () (ram:with-undo 'ram:lbl-cmd-alignment) (princ))
(defun c:RAMLBLPR  () (ram:with-undo 'ram:lbl-cmd-profile) (princ))
(defun c:RAMLBLCLR () (ram:with-undo 'ram:lbl-clear-all) (princ))

(princ)
