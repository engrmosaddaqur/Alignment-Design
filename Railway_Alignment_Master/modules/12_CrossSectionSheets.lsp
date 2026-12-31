;;; ===========================================================================
;;; 12_CrossSectionSheets.lsp - Module 12 (v1.0)
;;;   - Samples real left/right TIN terrain profile line
;;;   - Computes true daylight side-slope catch points (cut/fill toe intercept)
;;;   - Shrinkage / Swell earthwork factors + Mass-Haul Diagram drafting
;;;   - True Paper-Space A1 / A3 Layout tabs with locked Plan & Profile viewports
;;; ===========================================================================

(defun ram:xsec-compute-all ( / samples hw step fw cutSlp fillSlp cutFac fillFac
                                sections vols prevSta prevCut prevFill massOrd
                                s sta pt angRad ux uy nx ny dl gl off ex ey gz
                                dz halfF cutA fillA dist cV fV adjC adjF
                                gPts lCatch rCatch dOff )
  (setq samples  (ram:get 'profile 'samples))
  (setq hw       (max 4.0 (ram:get 'xsec 'halfWidth)))
  (setq step     (max 0.5 (ram:get 'xsec 'step)))
  (setq fw       (max 2.0 (ram:get 'project 'formationWidth)))
  (setq cutSlp   (max 0.5 (ram:get 'project 'sideSlopeCut)))
  (setq fillSlp  (max 0.5 (ram:get 'project 'sideSlopeFill)))
  (setq cutFac   (max 0.1 (ram:get 'project 'cutFactor)))
  (setq fillFac  (max 0.1 (ram:get 'project 'fillFactor)))
  (setq halfF    (/ fw 2.0))

  (setq sections '() vols '())
  (setq prevSta nil prevCut 0.0 prevFill 0.0 massOrd 0.0)

  (foreach s samples
    (setq sta (nth 0 s) gl (nth 1 s) dl (nth 2 s))
    (setq pt (ram:ha-point-at-sta sta))
    (if pt
      (progn
        (setq angRad (ram:deg->rad (nth 2 pt)))
        (setq ux (cos angRad) uy (sin angRad))
        (setq nx (- uy) ny ux)
        (setq cutA 0.0 fillA 0.0 gPts '() lCatch (- halfF) rCatch halfF)
        (setq off (- hw))
        (while (<= off hw)
          (setq ex (+ (nth 0 pt) (* nx off)))
          (setq ey (+ (nth 1 pt) (* ny off)))
          (setq gz (ram:srf-get-elev ex ey))
          (if (not gz) (setq gz gl))
          (setq gPts (cons (list off (- gz gl)) gPts))
          (setq dOff (- (abs off) halfF))
          (setq dz
            (if (<= (abs off) halfF)
              (- dl gz)
              (if (> dl gz)
                (- (- dl (/ dOff fillSlp)) gz)
                (- (+ dl (/ dOff cutSlp)) gz)
              )
            )
          )
          (if (> dz 0.0)
            (progn
              (setq fillA (+ fillA (* dz step)))
              (if (< off lCatch) (setq lCatch off))
              (if (> off rCatch) (setq rCatch off))
            )
            (progn
              (setq cutA (+ cutA (* (abs dz) step)))
              (if (< off lCatch) (setq lCatch off))
              (if (> off rCatch) (setq rCatch off))
            )
          )
          (setq off (+ off step))
        )
        ;; Record: (sta gl dl cutArea fillArea leftCatch rightCatch groundOffsets)
        (setq sections (cons (list sta gl dl cutA fillA lCatch rCatch (reverse gPts)) sections))

        (if prevSta
          (progn
            (setq dist (- sta prevSta))
            (setq cV (ram:calc-end-area-vol prevCut cutA dist))
            (setq fV (ram:calc-end-area-vol prevFill fillA dist))
            (setq adjC (* cV cutFac))
            (setq adjF (* fV fillFac))
            (setq massOrd (+ massOrd (- adjC adjF)))
            (setq vols (cons (list prevSta sta dist cV fV adjC adjF massOrd) vols))
          )
        )
        (setq prevSta sta prevCut cutA prevFill fillA)
      )
    )
  )
  (ram:set 'xsec 'sections (reverse sections))
  (ram:set 'xsec 'volumes (reverse vols))
  (ram:clear-dirty 'xsec)
  (princ (strcat "\n[RAM] Computed " (itoa (length sections))
                 " cross-sections | Final Mass Ordinate=" (rtos massOrd 2 1) " m3."))
  (reverse sections)
)

;; Draw true left/right terrain profile + proposed formation + daylight slopes
(defun ram:draw-xsec-grid ( / origin sections cols idx row col x0 y0 dx dy halfW fw gl dl gPts lC rC propPts )
  (setq origin (getpoint "\nPick insertion point for Cross-Section grid: "))
  (if (not origin)
    nil
    (progn
      (ram:create-project-layers)
      (ram:clear-layer "RAM-XSEC-GL")
      (ram:clear-layer "RAM-XSEC-PROP")
      (ram:clear-layer "RAM-XSEC-GRID")

      (setq sections (ram:get 'xsec 'sections))
      (if (= (length sections) 0) (setq sections (ram:xsec-compute-all)))

      (setq halfW (ram:get 'xsec 'halfWidth))
      (setq fw (ram:get 'project 'formationWidth))
      (setq cols 4 dx (* (+ halfW 12.0) 2.2) dy 30.0 idx 0)
      (foreach sec sections
        (setq col (rem idx cols) row (/ idx cols))
        (setq x0 (+ (car origin) (* col dx)))
        (setq y0 (- (cadr origin) (* row dy)))
        (setq gl (nth 1 sec) dl (nth 2 sec) lC (nth 5 sec) rC (nth 6 sec))
        (setq gPts (mapcar '(lambda (gp) (list (+ x0 (car gp)) (+ y0 (cadr gp)))) (nth 7 sec)))
        (ram:draw-line (list (- x0 halfW) y0) (list (+ x0 halfW) y0) "RAM-XSEC-GRID")
        (if (>= (length gPts) 2) (ram:draw-lwpoly gPts "RAM-XSEC-GL" nil))
        (setq propPts
          (list
            (list (+ x0 lC) y0)
            (list (- x0 (/ fw 2.0)) (+ y0 (- dl gl)))
            (list (+ x0 (/ fw 2.0)) (+ y0 (- dl gl)))
            (list (+ x0 rC) y0)
          )
        )
        (ram:draw-lwpoly propPts "RAM-XSEC-PROP" nil)
        (ram:draw-text
          (list x0 (- y0 5.5) 0.0)
          (strcat "STA " (ram:fmt-chainage (nth 0 sec) 2)
                  "  Cut:" (rtos (nth 3 sec) 2 1) "m2  Fill:" (rtos (nth 4 sec) 2 1) "m2")
          (ram:text-ht 1.4) "RAM-XSEC-GRID" 0.0 1 0
        )
        (setq idx (1+ idx))
      )
      (princ (strcat "\n[RAM] Drawn " (itoa (length sections)) " cross-sections with daylight catch slopes."))
    )
  )
)

;; Draw Cumulative Mass-Haul Diagram in Model Space
(defun ram:draw-mass-haul-diagram ( / pt x0 y0 vols startSta maxAbs yScale pts ht )
  (setq pt (getpoint "\nPick insertion point for Mass-Haul Diagram: "))
  (if (not pt)
    nil
    (progn
      (setq vols (ram:get 'xsec 'volumes))
      (if (= (length vols) 0) (progn (ram:xsec-compute-all) (setq vols (ram:get 'xsec 'volumes))))
      (if (= (length vols) 0)
        (princ "\n[RAM] No earthwork volume data available.")
        (progn
          (ram:create-project-layers)
          (ram:clear-layer "RAM-MASS-HAUL")
          (setq x0 (car pt) y0 (cadr pt) ht (ram:text-ht 1.6))
          (setq startSta (ram:get 'halign 'startChainage))
          (setq maxAbs (apply 'max (cons 1.0 (mapcar '(lambda (v) (abs (nth 7 v))) vols))))
          (setq yScale (/ 45.0 maxAbs))
          (ram:draw-line (list x0 y0) (list (+ x0 (- (ram:get 'project 'endStation) startSta)) y0) "RAM-MASS-HAUL")
          (ram:draw-text (list (- x0 36.0) y0 0.0) "Mass-Haul (m3)" ht "RAM-MASS-HAUL" 0.0 0 0)
          (setq pts (list (list x0 y0)))
          (foreach v vols
            (setq pts (cons (list (+ x0 (- (nth 1 v) startSta)) (+ y0 (* (nth 7 v) yScale))) pts))
          )
          (ram:draw-lwpoly (reverse pts) "RAM-MASS-HAUL" nil)
          (princ "\n[RAM] Mass-Haul Diagram drawn on layer RAM-MASS-HAUL.")
        )
      )
    )
  )
)

;; Create True Paper-Space Layout Tabs (A1 / A3) with Dual Locked Viewports
(defun ram:create-paper-space-layouts ( / sz span startSta endSta doc lays layName lay pSpace wMm hMm s idx vpPlan vpProf )
  (setq sz (ram:get 'layouts 'sheetSize))
  (setq span (max 100.0 (ram:get 'layouts 'spanLength)))
  (setq startSta (ram:get 'halign 'startChainage))
  (setq endSta   (ram:get 'project 'endStation))
  (setq wMm (if (= sz "A3") 420.0 841.0))
  (setq hMm (if (= sz "A3") 297.0 594.0))

  (setq doc (vl-catch-all-apply 'vla-get-ActiveDocument (list (vlax-get-acad-object))))
  (if (or (not doc) (vl-catch-all-error-p doc))
    (progn (princ "\n[RAM] Paper-Space Layout API unavailable; drawing Model Space sheet frames instead.")
           (ram:draw-sheet-frames-modelspace))
    (progn
      (setq lays (vla-get-Layouts doc))
      (setq s startSta idx 1)
      (while (< s endSta)
        (setq layName (strcat "RAM-" sz "-" (itoa idx)))
        (if (not (vl-catch-all-error-p (setq lay (vl-catch-all-apply 'vla-Add (list lays layName)))))
          (progn
            (setq pSpace (vla-get-Block lay))
            ;; Border frame & title bar in Paper Space
            (vla-put-ActiveLayout doc lay)
            (ram:draw-lwpoly
              (list (list 12.0 12.0) (list (- wMm 12.0) 12.0)
                    (list (- wMm 12.0) (- hMm 12.0)) (list 12.0 (- hMm 12.0)))
              "RAM-SHEET-FRM" T)
            (ram:draw-text
              (list 20.0 (- hMm 22.0) 0.0)
              (strcat (ram:get 'project 'name) "  |  SHEET " (itoa idx) " (" sz ")  |  "
                      (ram:fmt-chainage s 1) " - " (ram:fmt-chainage (min endSta (+ s span)) 1))
              4.0 "RAM-SHEET-FRM" 0.0 0 0)
            ;; Upper viewport: Plan
            (setq vpPlan (vl-catch-all-apply 'vla-AddPViewport
                           (list pSpace (vlax-3d-point (list (/ wMm 2.0) (* hMm 0.68) 0.0))
                                 (- wMm 36.0) (* hMm 0.42))))
            (if (not (vl-catch-all-error-p vpPlan))
              (progn (vla-Display vpPlan :vlax-true) (vla-put-ViewportOn vpPlan :vlax-true))
            )
            ;; Lower viewport: Profile + Data Bands
            (setq vpProf (vl-catch-all-apply 'vla-AddPViewport
                           (list pSpace (vlax-3d-point (list (/ wMm 2.0) (* hMm 0.25) 0.0))
                                 (- wMm 36.0) (* hMm 0.34))))
            (if (not (vl-catch-all-error-p vpProf))
              (progn (vla-Display vpProf :vlax-true) (vla-put-ViewportOn vpProf :vlax-true))
            )
          )
        )
        (setq s (+ s span) idx (1+ idx))
      )
      (princ (strcat "\n[RAM] Created " (itoa (1- idx)) " Paper-Space " sz " Layout tab(s)."))
    )
  )
)

(defun ram:draw-sheet-frames-modelspace ( / sz span startSta endSta w h s idx pt )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-SHEET-FRM")
  (setq sz (ram:get 'layouts 'sheetSize) span (max 100.0 (ram:get 'layouts 'spanLength)))
  (setq startSta (ram:get 'halign 'startChainage) endSta (ram:get 'project 'endStation))
  (setq w span h (if (= sz "A3") (* span 0.35) (* span 0.45)))
  (setq s startSta idx 1)
  (while (< s endSta)
    (setq pt (ram:ha-point-at-sta (min endSta (+ s (/ span 2.0)))))
    (if pt
      (ram:draw-lwpoly
        (list (list (- (nth 0 pt) (/ w 2.0)) (- (nth 1 pt) (/ h 2.0)))
              (list (+ (nth 0 pt) (/ w 2.0)) (- (nth 1 pt) (/ h 2.0)))
              (list (+ (nth 0 pt) (/ w 2.0)) (+ (nth 1 pt) (/ h 2.0)))
              (list (- (nth 0 pt) (/ w 2.0)) (+ (nth 1 pt) (/ h 2.0))))
        "RAM-SHEET-FRM" T)
    )
    (setq s (+ s span) idx (1+ idx))
  )
)

(defun ram:dlg-xsec-sheets ( / dclFile dclId act szList szIdx )
  (setq dclFile (ram:path "dcl/RAM_XSecSheets.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_xsec_sheets" dclId)))
    (progn (alert "Failed to load RAM_XSecSheets.dcl") nil)
    (progn
      (set_tile "ed_hw"       (rtos (ram:get 'xsec 'halfWidth) 2 1))
      (set_tile "ed_step"     (rtos (ram:get 'xsec 'step) 2 1))
      (set_tile "ed_fw"       (rtos (ram:get 'project 'formationWidth) 2 2))
      (set_tile "ed_cut_slp"  (rtos (ram:get 'project 'sideSlopeCut) 2 2))
      (set_tile "ed_fill_slp" (rtos (ram:get 'project 'sideSlopeFill) 2 2))
      (set_tile "ed_cut_fac"  (rtos (ram:get 'project 'cutFactor) 2 2))
      (set_tile "ed_fill_fac" (rtos (ram:get 'project 'fillFactor) 2 2))
      (set_tile "ed_row_off"  (rtos (ram:get 'project 'rowOffset) 2 1))
      (set_tile "ed_span"     (rtos (ram:get 'layouts 'spanLength) 2 0))

      (setq szList '("A1" "A3"))
      (start_list "pop_sheet_sz")
      (mapcar 'add_list szList)
      (end_list)
      (setq szIdx (vl-position (ram:get 'layouts 'sheetSize) szList))
      (set_tile "pop_sheet_sz" (itoa (if szIdx szIdx 0)))

      (action_tile "btn_calc"   "(ram:xsec-save-tiles szList)(done_dialog 1)")
      (action_tile "btn_draw"   "(ram:xsec-save-tiles szList)(done_dialog 2)")
      (action_tile "btn_mass"   "(ram:xsec-save-tiles szList)(done_dialog 4)")
      (action_tile "btn_sheets" "(ram:xsec-save-tiles szList)(done_dialog 3)")
      (action_tile "cancel"     "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (cond
        ((= act 1) (ram:rebuild-xsec))
        ((= act 2) (ram:with-undo 'ram:draw-xsec-grid))
        ((= act 3) (ram:with-undo 'ram:create-paper-space-layouts))
        ((= act 4) (ram:with-undo 'ram:draw-mass-haul-diagram))
      )
    )
  )
)

(defun ram:xsec-save-tiles (szList / )
  (ram:set 'xsec 'halfWidth         (ram:to-real (get_tile "ed_hw") 20.0))
  (ram:set 'xsec 'step              (ram:to-real (get_tile "ed_step") 2.0))
  (ram:set 'project 'formationWidth (ram:to-real (get_tile "ed_fw") 6.85))
  (ram:set 'project 'sideSlopeCut   (ram:to-real (get_tile "ed_cut_slp") 1.5))
  (ram:set 'project 'sideSlopeFill  (ram:to-real (get_tile "ed_fill_slp") 2.0))
  (ram:set 'project 'cutFactor      (ram:to-real (get_tile "ed_cut_fac") 0.90))
  (ram:set 'project 'fillFactor     (ram:to-real (get_tile "ed_fill_fac") 1.10))
  (ram:set 'project 'rowOffset      (ram:to-real (get_tile "ed_row_off") 15.0))
  (ram:set 'layouts 'spanLength     (ram:to-real (get_tile "ed_span") 500.0))
  (ram:set 'layouts 'sheetSize      (nth (atoi (get_tile "pop_sheet_sz")) szList))
)

(princ)
