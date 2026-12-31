;;; ===========================================================================
;;; 12_CrossSectionSheets.lsp - Module 12 (v1.0)
;;;   - True daylight catch-point zero-crossing interpolation (left & right)
;;;   - Full railway track template: ballast prism, cess, side drains,
;;;     deep-cut benching/berms, and curve cant tilt (Ca)
;;;   - Prismoidal & Average-End-Area earthwork volumes + Mass-Haul Diagram
;;;   - Framed Paper-Space A1 / A3 Plan & Profile Layouts (Target/Scale/Twist/
;;;     Lock + Match Lines) AND automated Cross-Section Sheet Layouts
;;; ===========================================================================

;; Helper: compute proposed template elevation at transverse offset `off`
;; from centerline given formation level `dl`, half-formation `halfF`, slopes,
;; and whether cutting or filling at shoulder.
(defun ram:xsec-proposed-z (off dl gz halfF cutSlp fillSlp drainW drainD benchH benchW / aOff dOff mode hRel nB effD )
  (setq aOff (abs off))
  (if (<= aOff halfF)
    dl
    (progn
      (setq dOff (- aOff halfF))
      (setq mode (if (> dl gz) "FILL" "CUT"))
      (if (= mode "FILL")
        (- dl (/ dOff fillSlp))
        (progn
          ;; Side drain trench immediately outside cess in cut sections
          (if (<= dOff drainW)
            (- dl drainD)
            (progn
              (setq effD (- dOff drainW))
              (setq hRel (* effD (/ 1.0 (max 0.5 cutSlp))))
              (if (and (> benchH 0.5) (> hRel benchH))
                (progn
                  (setq nB (fix (/ hRel benchH)))
                  (setq effD (max 0.0 (- effD (* nB benchW))))
                )
              )
              (+ dl (/ effD cutSlp))
            )
          )
        )
      )
    )
  )
)

;; Walk outward from shoulder (`sign` = -1 left or +1 right) and linearly
;; interpolate the FIRST crossing where proposed template meets natural ground.
(defun ram:xsec-find-catch (sign halfF hw step dl gl pt nx ny cutSlp fillSlp drainW drainD benchH benchW /
                            off prevOff prevDiff curOff gz pz curDiff found )
  (setq off (* sign halfF))
  (setq gz (ram:srf-get-elev (+ (car pt) (* nx off)) (+ (cadr pt) (* ny off))))
  (if (not gz) (setq gz gl))
  (setq prevOff off prevDiff (- dl gz) found nil)
  (setq curOff (+ off (* sign step)))
  (while (and (not found) (<= (abs curOff) (+ hw 1e-6)))
    (setq gz (ram:srf-get-elev (+ (car pt) (* nx curOff)) (+ (cadr pt) (* ny curOff))))
    (if (not gz) (setq gz gl))
    (setq pz (ram:xsec-proposed-z curOff dl gz halfF cutSlp fillSlp drainW drainD benchH benchW))
    (setq curDiff (- pz gz))
    (if (or (= curDiff 0.0)
            (and (> prevDiff 0.0) (<= curDiff 0.0))
            (and (< prevDiff 0.0) (>= curDiff 0.0)))
      (progn
        (setq found
          (if (< (abs (- curDiff prevDiff)) 1e-9)
            (list curOff gz)
            (list
              (ram:lerp prevDiff prevOff curDiff curOff 0.0)
              (ram:lerp prevDiff (+ gz prevDiff) curDiff gz 0.0)
            )
          )
        )
      )
    )
    (setq prevOff curOff prevDiff curDiff)
    (setq curOff (+ curOff (* sign step)))
  )
  (if found found (list (* sign hw) (if gz gz gl)))
)

;; Compute cut/fill area for a single station using trapezoidal integration
;; between the exact daylight catch points (not clamped to full half-width).
(defun ram:xsec-sample-station (sta gl dl hw step halfF cutSlp fillSlp drainW drainD benchH benchW /
                                pt angRad nx ny lCatchPt rCatchPt lC rC cutA fillA gPts off ex ey gz pz dz dOff wSeg )
  (setq pt (ram:ha-point-at-sta sta))
  (if (not pt)
    nil
    (progn
      (setq angRad (ram:deg->rad (nth 2 pt)))
      (setq nx (- (sin angRad)) ny (cos angRad))
      (setq lCatchPt (ram:xsec-find-catch -1.0 halfF hw step dl gl pt nx ny cutSlp fillSlp drainW drainD benchH benchW))
      (setq rCatchPt (ram:xsec-find-catch  1.0 halfF hw step dl gl pt nx ny cutSlp fillSlp drainW drainD benchH benchW))
      (setq lC (car lCatchPt) rC (car rCatchPt))
      (setq cutA 0.0 fillA 0.0 gPts '())
      (setq off (- hw))
      (while (<= off (+ hw 1e-6))
        (setq ex (+ (nth 0 pt) (* nx off)))
        (setq ey (+ (nth 1 pt) (* ny off)))
        (setq gz (ram:srf-get-elev ex ey))
        (if (not gz) (setq gz gl))
        (setq gPts (cons (list off (- gz gl)) gPts))
        (if (and (>= off (- lC 1e-6)) (<= off (+ rC 1e-6)))
          (progn
            (setq pz (ram:xsec-proposed-z off dl gz halfF cutSlp fillSlp drainW drainD benchH benchW))
            (setq dz (- pz gz))
            (setq wSeg (if (or (< (abs (- off lC)) step) (< (abs (- off rC)) step)) (* 0.5 step) step))
            (if (> dz 0.0)
              (setq fillA (+ fillA (* dz wSeg)))
              (setq cutA  (+ cutA  (* (abs dz) wSeg)))
            )
          )
        )
        (setq off (+ off step))
      )
      ;; Record: (sta gl dl cutArea fillArea leftCatch rightCatch groundOffsets leftCatchZ rightCatchZ)
      (list sta gl dl cutA fillA lC rC (reverse gPts) (cadr lCatchPt) (cadr rCatchPt))
    )
  )
)

;; Lookup cant (mm) at station for tilting track rail top on cross-sections
(defun ram:xsec-cant-at-sta (sta / recs found )
  (setq recs (ram:get 'cant 'records) found 0.0)
  (foreach r recs
    (if (and (cdr (assoc 'tsSta r)) (cdr (assoc 'stSta r))
             (>= sta (cdr (assoc 'tsSta r))) (<= sta (cdr (assoc 'stSta r))))
      (cond
        ((and (>= sta (cdr (assoc 'scSta r))) (<= sta (cdr (assoc 'csSta r))))
         (setq found (cdr (assoc 'Ca r))))
        ((< sta (cdr (assoc 'scSta r)))
         (setq found (* (cdr (assoc 'Ca r))
                        (/ (- sta (cdr (assoc 'tsSta r)))
                           (max 1e-3 (- (cdr (assoc 'scSta r)) (cdr (assoc 'tsSta r))))))))
        (T
         (setq found (* (cdr (assoc 'Ca r))
                        (/ (- (cdr (assoc 'stSta r)) sta)
                           (max 1e-3 (- (cdr (assoc 'stSta r)) (cdr (assoc 'csSta r))))))))
      )
    )
  )
  found
)

(defun ram:xsec-compute-all ( / samples hw step fw cutSlp fillSlp cutFac fillFac
                                drainW drainD benchH benchW method halfF
                                sections vols prevRec rec sta gl dl dist
                                midSta midGl midDl midRec cV fV adjC adjF massOrd )
  (setq samples  (ram:get 'profile 'samples))
  (setq hw       (max 4.0 (ram:get 'xsec 'halfWidth)))
  (setq step     (max 0.5 (ram:get 'xsec 'step)))
  (setq fw       (max 2.0 (ram:get 'project 'formationWidth)))
  (setq cutSlp   (max 0.5 (ram:get 'project 'sideSlopeCut)))
  (setq fillSlp  (max 0.5 (ram:get 'project 'sideSlopeFill)))
  (setq cutFac   (max 0.1 (ram:get 'project 'cutFactor)))
  (setq fillFac  (max 0.1 (ram:get 'project 'fillFactor)))
  (setq drainW   (max 0.0 (ram:get 'project 'drainWidth)))
  (setq drainD   (max 0.0 (ram:get 'project 'drainDepth)))
  (setq benchH   (max 0.0 (ram:get 'project 'benchHeight)))
  (setq benchW   (max 0.0 (ram:get 'project 'benchWidth)))
  (setq method   (ram:safe-str (ram:get 'project 'volMethod)))
  (setq halfF    (/ fw 2.0))

  (setq sections '() vols '() prevRec nil massOrd 0.0)

  (foreach s samples
    (setq sta (nth 0 s) gl (nth 1 s) dl (nth 2 s))
    (setq rec (ram:xsec-sample-station sta gl dl hw step halfF cutSlp fillSlp drainW drainD benchH benchW))
    (if rec
      (progn
        (setq sections (cons rec sections))
        (if prevRec
          (progn
            (setq dist (- sta (nth 0 prevRec)))
            (if (= method "Prismoidal")
              (progn
                (setq midSta (* 0.5 (+ (nth 0 prevRec) sta)))
                (setq midGl  (* 0.5 (+ (nth 1 prevRec) gl)))
                (setq midDl  (* 0.5 (+ (nth 2 prevRec) dl)))
                (setq midRec (ram:xsec-sample-station midSta midGl midDl hw step halfF cutSlp fillSlp drainW drainD benchH benchW))
                (setq cV (ram:calc-prismoidal-vol (nth 3 prevRec) (if midRec (nth 3 midRec) (nth 3 rec)) (nth 3 rec) dist))
                (setq fV (ram:calc-prismoidal-vol (nth 4 prevRec) (if midRec (nth 4 midRec) (nth 4 rec)) (nth 4 rec) dist))
              )
              (progn
                (setq cV (ram:calc-end-area-vol (nth 3 prevRec) (nth 3 rec) dist))
                (setq fV (ram:calc-end-area-vol (nth 4 prevRec) (nth 4 rec) dist))
              )
            )
            (setq adjC (* cV cutFac))
            (setq adjF (* fV fillFac))
            (setq massOrd (+ massOrd (- adjC adjF)))
            (setq vols (cons (list (nth 0 prevRec) sta dist cV fV adjC adjF massOrd) vols))
          )
        )
        (setq prevRec rec)
      )
    )
  )
  (ram:set 'xsec 'sections (reverse sections))
  (ram:set 'xsec 'volumes (reverse vols))
  (ram:clear-dirty 'xsec)
  (princ (strcat "\n[RAM] Computed " (itoa (length sections)) " cross-sections (" method
                 ") | Final Mass Ordinate=" (rtos massOrd 2 1) " m3."))
  (reverse sections)
)

;; Add LT-safe AutoCAD HATCH inside a closed LWPolyline boundary (ignores errors cleanly)
(defun ram:hatch-closed-poly (ent patName scale / doc msp hatch outerArr )
  (if (and ent (fboundp 'vlax-get-acad-object) (fboundp 'vlax-ename->vla-object))
    (progn
      (setq doc (vl-catch-all-apply 'vla-get-ActiveDocument (list (vlax-get-acad-object))))
      (if (and doc (not (vl-catch-all-error-p doc)))
        (progn
          (setq msp (vla-get-ModelSpace doc))
          (setq hatch (vl-catch-all-apply 'vla-AddHatch (list msp 0 patName :vlax-true)))
          (if (and hatch (not (vl-catch-all-error-p hatch)))
            (progn
              (setq outerArr (vlax-make-safearray vlax-vbObject '(0 . 0)))
              (vlax-safearray-put-element outerArr 0 (vlax-ename->vla-object ent))
              (vl-catch-all-apply 'vla-AppendOuterLoop (list hatch outerArr))
              (vl-catch-all-apply 'vla-put-PatternScale (list hatch scale))
              (vl-catch-all-apply 'vla-put-Layer (list hatch "RAM-XSEC-DRAIN"))
              (vl-catch-all-apply 'vla-Evaluate (list hatch))
            )
          )
        )
      )
    )
  )
)

;; Draw full railway cross-sections (auto-ranged Y-axis, ticks, cut/fill envelope + hatch,
;; ballast prism, drains, interpolated daylight catch slopes, and cant tilt)
(defun ram:draw-xsec-grid ( / origin sections cols idx row col x0 y0 dx dy halfW fw halfF
                              balT balTop drainW drainD gl dl gPts lC rC lCZ rCZ
                              cantMm tiltHalf propPts balPts dPts offTick zTick zMin zMax tickStep tickHt envPts envEnt gp )
  (setq origin (getpoint "\nPick insertion point for Cross-Section grid: "))
  (if (not origin)
    nil
    (progn
      (ram:create-project-layers)
      (ram:clear-layer "RAM-XSEC-GL")
      (ram:clear-layer "RAM-XSEC-PROP")
      (ram:clear-layer "RAM-XSEC-BALLAST")
      (ram:clear-layer "RAM-XSEC-DRAIN")
      (ram:clear-layer "RAM-XSEC-GRID")

      (setq sections (ram:get 'xsec 'sections))
      (if (= (length sections) 0) (setq sections (ram:xsec-compute-all)))

      (setq halfW  (ram:get 'xsec 'halfWidth))
      (setq fw     (ram:get 'project 'formationWidth))
      (setq halfF  (/ fw 2.0))
      (setq balT   (max 0.15 (ram:get 'project 'ballastThickness)))
      (setq balTop (max 2.0 (ram:get 'project 'ballastTopWidth)))
      (setq drainW (max 0.0 (ram:get 'project 'drainWidth)))
      (setq drainD (max 0.0 (ram:get 'project 'drainDepth)))
      (setq tickHt (ram:text-ht 0.9))
      (setq cols (max 1 (if (ram:get 'layouts 'xsecCols) (ram:get 'layouts 'xsecCols) 2)))
      (setq dx (* (+ halfW 12.0) 2.2) dy 38.0 idx 0)

      ;; Persist grid origin & spacing so Paper-Space RAMXSHEET viewports align accurately
      (ram:set 'xsec 'gridOrigin origin)
      (ram:set 'xsec 'gridCols cols)
      (ram:set 'xsec 'gridDx dx)
      (ram:set 'xsec 'gridDy dy)

      (foreach sec sections
        (setq col (rem idx cols) row (/ idx cols))
        (setq x0 (+ (car origin) (* col dx)))
        (setq y0 (- (cadr origin) (* row dy)))
        (setq gl (nth 1 sec) dl (nth 2 sec) lC (nth 5 sec) rC (nth 6 sec))
        (setq lCZ (if (>= (length sec) 10) (- (nth 8 sec) gl) 0.0))
        (setq rCZ (if (>= (length sec) 10) (- (nth 9 sec) gl) 0.0))
        (setq gPts (mapcar '(lambda (gp) (list (+ x0 (car gp)) (+ y0 (cadr gp)))) (nth 7 sec)))

        ;; Compute auto-ranged relative Y bounds covering ground, formation, catch & ballast
        (setq zMin (min (- dl gl drainD) lCZ rCZ -2.0))
        (setq zMax (max (+ (- dl gl) balT 1.0) lCZ rCZ 4.0))
        (foreach gp (nth 7 sec)
          (if (< (cadr gp) zMin) (setq zMin (cadr gp)))
          (if (> (cadr gp) zMax) (setq zMax (cadr gp)))
        )
        (setq zMin (* 2.0 (ram:floor (/ (- zMin 0.5) 2.0))))
        (setq zMax (* 2.0 (1+ (ram:floor (/ (+ zMax 0.5) 2.0)))))
        (setq tickStep (if (> (- zMax zMin) 16.0) 4.0 2.0))

        ;; Datum baseline + centerline axis + auto-ranged left Y-axis elevation ticks
        (ram:draw-line (list (- x0 halfW) y0) (list (+ x0 halfW) y0) "RAM-XSEC-GRID")
        (ram:draw-line (list x0 (+ y0 zMin)) (list x0 (+ y0 zMax)) "RAM-XSEC-GRID")
        (ram:draw-line (list (- x0 halfW) (+ y0 zMin)) (list (- x0 halfW) (+ y0 zMax)) "RAM-XSEC-GRID")
        (setq zTick zMin)
        (while (<= zTick (+ zMax 1e-6))
          (ram:draw-line (list (- x0 halfW 0.6) (+ y0 zTick)) (list (- x0 halfW) (+ y0 zTick)) "RAM-XSEC-GRID")
          (ram:draw-text (list (- x0 halfW 0.9) (+ y0 zTick) 0.0)
                         (rtos (+ gl zTick) 2 1) tickHt "RAM-XSEC-GRID" 0.0 2 2)
          (setq zTick (+ zTick tickStep))
        )
        ;; Horizontal offset labels (-20, -10, CL, +10, +20 inside halfW)
        (foreach offTick '(-20.0 -10.0 0.0 10.0 20.0)
          (if (<= (abs offTick) (+ halfW 0.1))
            (progn
              (ram:draw-line (list (+ x0 offTick) (- y0 0.4)) (list (+ x0 offTick) (+ y0 0.4)) "RAM-XSEC-GRID")
              (ram:draw-text (list (+ x0 offTick) (+ y0 zMin -1.2) 0.0)
                             (if (= offTick 0.0) "CL"
                               (if (> offTick 0.0) (strcat "+" (rtos offTick 2 0)) (rtos offTick 2 0)))
                             tickHt "RAM-XSEC-GRID" 0.0 1 0)
            )
          )
        )

        (if (>= (length gPts) 2) (ram:draw-lwpoly gPts "RAM-XSEC-GL" nil))

        ;; Formation + true daylight catch slopes hitting ground at (lC, lCZ) & (rC, rCZ)
        (setq propPts
          (list
            (list (+ x0 lC) (+ y0 lCZ))
            (list (- x0 halfF) (+ y0 (- dl gl)))
            (list (+ x0 halfF) (+ y0 (- dl gl)))
            (list (+ x0 rC) (+ y0 rCZ))
          )
        )
        (ram:draw-lwpoly propPts "RAM-XSEC-PROP" nil)

        ;; Closed cut/fill envelope outline + LT-safe AutoCAD HATCH shading
        (setq envPts propPts)
        (foreach gp (reverse (nth 7 sec))
          (if (and (>= (car gp) (- lC 0.01)) (<= (car gp) (+ rC 0.01)))
            (setq envPts (append envPts (list (list (+ x0 (car gp)) (+ y0 (cadr gp))))))
          )
        )
        (if (>= (length envPts) 4)
          (progn
            (setq envEnt (ram:draw-lwpoly envPts "RAM-XSEC-DRAIN" T))
            (ram:hatch-closed-poly envEnt (if (> dl gl) "ANSI31" "ANSI32") 0.8)
          )
        )

        ;; Side drains for cut sections
        (if (and (< dl gl) (> drainW 0.1) (> drainD 0.1))
          (progn
            (setq dPts (list (list (- x0 halfF) (+ y0 (- dl gl)))
                             (list (- x0 halfF (* 0.3 drainW)) (+ y0 (- dl gl drainD)))
                             (list (- x0 halfF drainW) (+ y0 (- dl gl drainD)))))
            (ram:draw-lwpoly dPts "RAM-XSEC-DRAIN" nil)
            (setq dPts (list (list (+ x0 halfF) (+ y0 (- dl gl)))
                             (list (+ x0 halfF (* 0.3 drainW)) (+ y0 (- dl gl drainD)))
                             (list (+ x0 halfF drainW) (+ y0 (- dl gl drainD)))))
            (ram:draw-lwpoly dPts "RAM-XSEC-DRAIN" nil)
          )
        )

        ;; Ballast prism with superelevation cant tilt applied
        (setq cantMm (ram:xsec-cant-at-sta (nth 0 sec)))
        (setq tiltHalf (/ cantMm 2000.0))
        (setq balPts
          (list
            (list (- x0 (+ (/ balTop 2.0) (* 1.5 balT))) (+ y0 (- dl gl)))
            (list (- x0 (/ balTop 2.0)) (+ y0 (- dl gl) balT (- tiltHalf)))
            (list (+ x0 (/ balTop 2.0)) (+ y0 (- dl gl) balT tiltHalf))
            (list (+ x0 (+ (/ balTop 2.0) (* 1.5 balT))) (+ y0 (- dl gl)))
          )
        )
        (ram:draw-lwpoly balPts "RAM-XSEC-BALLAST" nil)

        (ram:draw-text
          (list x0 (+ y0 zMin -3.6) 0.0)
          (strcat "STA " (ram:fmt-chainage-eq (nth 0 sec) 2)
                  "  Cut:" (rtos (nth 3 sec) 2 1) "m2  Fill:" (rtos (nth 4 sec) 2 1)
                  "m2  Ca:" (rtos cantMm 2 0) "mm")
          (ram:text-ht 1.3) "RAM-XSEC-GRID" 0.0 1 0
        )
        (setq idx (1+ idx))
      )
      (princ (strcat "\n[RAM] Drawn " (itoa (length sections)) " cross-sections (auto-ranged axes, hatch, ballast, drains, cant tilt)."))
    )
  )
)

;; Draw Cumulative Mass-Haul Diagram with Free-Haul / Overhaul Balance Summary
(defun ram:draw-mass-haul-diagram ( / pt x0 y0 vols startSta endSta maxAbs yScale pts ht
                                      freeHaul totCut totFill netBal overhaulM3 boxX boxY )
  (setq pt (getpoint "\nPick insertion point for Mass-Haul Diagram: "))
  (if (not pt)
    nil
    (progn
      (setq vols (ram:get 'xsec 'volumes))
      (if (= (length vols) 0) (progn (ram:xsec-compute-all) (setq vols (ram:get 'xsec 'volumes))))
      (if (= (length vols) 0)
        (princ "\n[RAM] No earthwork volume data available.")
        (progn
          (setq freeHaul (getreal "\nFree-haul distance (m) <300>: "))
          (if (or (not freeHaul) (<= freeHaul 0.0)) (setq freeHaul 300.0))
          (ram:create-project-layers)
          (ram:clear-layer "RAM-MASS-HAUL")
          (setq x0 (car pt) y0 (cadr pt) ht (ram:text-ht 1.6))
          (setq startSta (ram:get 'halign 'startChainage))
          (setq endSta   (ram:get 'project 'endStation))
          (setq maxAbs   (apply 'max (cons 1.0 (mapcar '(lambda (v) (abs (nth 7 v))) vols))))
          (setq yScale   (/ 45.0 maxAbs))
          (ram:draw-line (list x0 y0) (list (+ x0 (- endSta startSta)) y0) "RAM-MASS-HAUL")
          (ram:draw-text (list (- x0 36.0) y0 0.0) "Mass-Haul (m3)" ht "RAM-MASS-HAUL" 0.0 0 0)
          (ram:draw-text (list (+ x0 4.0) (+ y0 2.0) 0.0) "Balance Line (0 m3)" (* ht 0.85) "RAM-MASS-HAUL" 0.0 0 0)
          (setq pts (list (list x0 y0)) totCut 0.0 totFill 0.0 overhaulM3 0.0)
          (foreach v vols
            (setq totCut  (+ totCut (nth 5 v)))
            (setq totFill (+ totFill (nth 6 v)))
            (if (> (nth 2 v) freeHaul)
              (setq overhaulM3 (+ overhaulM3 (* (abs (nth 7 v)) (/ (- (nth 2 v) freeHaul) 100.0))))
            )
            (setq pts (cons (list (+ x0 (- (nth 1 v) startSta)) (+ y0 (* (nth 7 v) yScale))) pts))
          )
          (ram:draw-lwpoly (reverse pts) "RAM-MASS-HAUL" nil)
          ;; Draw Free-Haul / Overhaul & Balance Summary Box
          (setq netBal (- totCut totFill))
          (setq boxX (+ x0 (- endSta startSta) 15.0) boxY (- y0 20.0))
          (ram:draw-lwpoly
            (list (list boxX boxY) (list (+ boxX 72.0) boxY)
                  (list (+ boxX 72.0) (+ boxY 40.0)) (list boxX (+ boxY 40.0)))
            "RAM-MASS-HAUL" T)
          (ram:draw-text (list (+ boxX 3.0) (+ boxY 32.0) 0.0) "MASS-HAUL BALANCE SUMMARY" ht "RAM-MASS-HAUL" 0.0 0 0)
          (ram:draw-text (list (+ boxX 3.0) (+ boxY 25.0) 0.0) (strcat "Adj. Cut   : " (rtos totCut 2 1) " m3") (* ht 0.85) "RAM-MASS-HAUL" 0.0 0 0)
          (ram:draw-text (list (+ boxX 3.0) (+ boxY 19.0) 0.0) (strcat "Adj. Fill  : " (rtos totFill 2 1) " m3") (* ht 0.85) "RAM-MASS-HAUL" 0.0 0 0)
          (ram:draw-text (list (+ boxX 3.0) (+ boxY 13.0) 0.0)
                         (strcat (if (>= netBal 0.0) "Net Spoil  : " "Net Borrow : ") (rtos (abs netBal) 2 1) " m3")
                         (* ht 0.85) "RAM-MASS-HAUL" 0.0 0 0)
          (ram:draw-text (list (+ boxX 3.0) (+ boxY 7.0) 0.0)
                         (strcat "Free-Haul  : " (rtos freeHaul 2 0) " m | OH: " (rtos overhaulM3 2 1) " sta-m3")
                         (* ht 0.8) "RAM-MASS-HAUL" 0.0 0 0)
          (princ "\n[RAM] Mass-Haul Diagram & Balance Summary drawn on RAM-MASS-HAUL.")
        )
      )
    )
  )
)

;; Configure a Paper-Space viewport target, scale, twist angle & lock (LT-safe)
(defun ram:configure-viewport (vp tx ty scale twistRad / )
  (vl-catch-all-apply 'vla-Display (list vp :vlax-true))
  (vl-catch-all-apply 'vla-put-ViewportOn (list vp :vlax-true))
  (vl-catch-all-apply 'vla-put-Target (list vp (vlax-3d-point (list tx ty 0.0))))
  (vl-catch-all-apply 'vla-put-TwistAngle (list vp twistRad))
  (if (> scale 0.0)
    (vl-catch-all-apply 'vla-put-CustomScale (list vp scale))
  )
  (vl-catch-all-apply 'vla-put-DisplayLocked (list vp :vlax-true))
)

;; Draw A1/A3 Title Block, North Arrow & Graphic Scale Bar in Paper Space
(defun ram:draw-sheet-titleblock (wMm hMm sheetLabel sheetIdx totalSheets plotScale / bx by bw bh nx ny sx sy )
  (setq bw 155.0 bh 32.0 bx (- wMm 12.0 bw) by 12.0)
  (ram:draw-lwpoly
    (list (list bx by) (list (+ bx bw) by) (list (+ bx bw) (+ by bh)) (list bx (+ by bh)))
    "RAM-SHEET-FRM" T)
  (ram:draw-line (list bx (+ by 16.0)) (list (+ bx bw) (+ by 16.0)) "RAM-SHEET-FRM")
  (ram:draw-line (list bx (+ by 8.0))  (list (+ bx bw) (+ by 8.0))  "RAM-SHEET-FRM")
  (ram:draw-line (list (+ bx 55.0) by) (list (+ bx 55.0) (+ by 16.0)) "RAM-SHEET-FRM")
  (ram:draw-line (list (+ bx 110.0) by) (list (+ bx 110.0) (+ by 16.0)) "RAM-SHEET-FRM")
  (ram:draw-text (list (+ bx 3.0) (+ by 24.5) 0.0)
                 (ram:safe-str (ram:get 'project 'name)) 3.2 "RAM-SHEET-FRM" 0.0 0 0)
  (ram:draw-text (list (+ bx 3.0) (+ by 18.5) 0.0)
                 (strcat (ram:safe-str (ram:get 'project 'sectionName)) "  |  " sheetLabel)
                 2.2 "RAM-SHEET-FRM" 0.0 0 0)
  (ram:draw-text (list (+ bx 3.0) (+ by 10.5) 0.0)
                 (strcat "Drawn: " (ram:safe-str (ram:get 'project 'drawnBy)))
                 2.0 "RAM-SHEET-FRM" 0.0 0 0)
  (ram:draw-text (list (+ bx 58.0) (+ by 10.5) 0.0)
                 (strcat "Chk: " (ram:safe-str (ram:get 'project 'checkedBy)))
                 2.0 "RAM-SHEET-FRM" 0.0 0 0)
  (ram:draw-text (list (+ bx 113.0) (+ by 10.5) 0.0)
                 (strcat "Scale 1:" (rtos plotScale 2 0))
                 2.0 "RAM-SHEET-FRM" 0.0 0 0)
  (ram:draw-text (list (+ bx 3.0) (+ by 2.8) 0.0)
                 (strcat "Date: " (ram:safe-str (ram:get 'project 'approvedDate)))
                 2.0 "RAM-SHEET-FRM" 0.0 0 0)
  (ram:draw-text (list (+ bx 58.0) (+ by 2.8) 0.0)
                 "RAM v1.0 | Mosaddaq" 2.0 "RAM-SHEET-FRM" 0.0 0 0)
  (ram:draw-text (list (+ bx 113.0) (+ by 2.8) 0.0)
                 (strcat "Sheet " (itoa sheetIdx) " of " (itoa totalSheets))
                 2.2 "RAM-SHEET-FRM" 0.0 0 0)

  ;; Simple North Arrow (top-right inside frame)
  (setq nx (- wMm 28.0) ny (- hMm 36.0))
  (ram:draw-line (list nx (- ny 9.0)) (list nx (+ ny 9.0)) "RAM-SHEET-FRM")
  (ram:draw-lwpoly
    (list (list (- nx 3.0) (+ ny 2.0)) (list nx (+ ny 9.0)) (list (+ nx 3.0) (+ ny 2.0)))
    "RAM-SHEET-FRM" nil)
  (ram:draw-text (list nx (+ ny 11.0) 0.0) "N" 3.5 "RAM-SHEET-FRM" 0.0 1 0)

  ;; Graphic Scale Bar (bottom-left inside frame: 0, 20, 40 mm segments)
  (setq sx 22.0 sy 20.0)
  (ram:draw-lwpoly
    (list (list sx sy) (list (+ sx 40.0) sy) (list (+ sx 40.0) (+ sy 3.0)) (list sx (+ sy 3.0)))
    "RAM-SHEET-FRM" T)
  (ram:draw-line (list (+ sx 20.0) sy) (list (+ sx 20.0) (+ sy 3.0)) "RAM-SHEET-FRM")
  (ram:draw-text (list sx (+ sy 4.5) 0.0) "0" 1.8 "RAM-SHEET-FRM" 0.0 1 0)
  (ram:draw-text (list (+ sx 20.0) (+ sy 4.5) 0.0)
                 (strcat (rtos (* 0.02 plotScale) 2 0) "m") 1.8 "RAM-SHEET-FRM" 0.0 1 0)
  (ram:draw-text (list (+ sx 40.0) (+ sy 4.5) 0.0)
                 (strcat (rtos (* 0.04 plotScale) 2 0) "m") 1.8 "RAM-SHEET-FRM" 0.0 1 0)
)

;; Create True Paper-Space Layout Tabs (A1 / A3) with Framed, Rotated, Locked Plan & Profile Viewports
(defun ram:create-paper-space-layouts ( / sz span startSta endSta plotScale vpScale totalSheets
                                          doc lays layName lay pSpace wMm hMm s sEnd midSta
                                          idx vpPlan vpProf ptMid azRad profOrigin px py pStart pEnd totCut totFill )
  (setq sz (ram:get 'layouts 'sheetSize))
  (setq span (max 100.0 (ram:get 'layouts 'spanLength)))
  (setq startSta (ram:get 'halign 'startChainage))
  (setq endSta   (ram:get 'project 'endStation))
  (setq plotScale (max 100.0 (ram:get 'project 'plotScale)))
  (setq vpScale (/ 1000.0 plotScale))
  (setq wMm (if (= sz "A3") 420.0 841.0))
  (setq hMm (if (= sz "A3") 297.0 594.0))
  (setq totalSheets (max 1 (if (> endSta startSta) (1+ (fix (/ (- endSta startSta 1e-6) span))) 1)))
  (setq profOrigin (ram:get 'profile 'insertPt))
  (setq px (if profOrigin (car profOrigin) 0.0))
  (setq py (if profOrigin (cadr profOrigin) 0.0))

  (setq doc (if (fboundp 'vlax-get-acad-object)
              (vl-catch-all-apply 'vla-get-ActiveDocument (list (vlax-get-acad-object)))
              nil))
  (if (or (not doc) (vl-catch-all-error-p doc))
    (progn (princ "\n[RAM] Paper-Space Layout API unavailable; drawing Model Space sheet frames instead.")
           (ram:draw-sheet-frames-modelspace))
    (progn
      (setq lays (vla-get-Layouts doc))
      (setq s startSta idx 1)
      (while (< s endSta)
        (setq sEnd (min endSta (+ s span)))
        (setq midSta (* 0.5 (+ s sEnd)))
        (setq ptMid (ram:ha-point-at-sta midSta))
        (setq azRad (if ptMid (ram:deg->rad (nth 2 ptMid)) 0.0))

        ;; Draw match lines at sheet boundaries in Model Space
        (setq pStart (ram:ha-point-at-sta s))
        (setq pEnd   (ram:ha-point-at-sta sEnd))
        (if pStart (ram:draw-match-line (list (nth 0 pStart) (nth 1 pStart) 0.0) (ram:deg->rad (nth 2 pStart)) 22.0
                                        (strcat "MATCH " (ram:fmt-chainage-eq s 0)) "RAM-SHEET-FRM"))
        (if pEnd   (ram:draw-match-line (list (nth 0 pEnd) (nth 1 pEnd) 0.0) (ram:deg->rad (nth 2 pEnd)) 22.0
                                        (strcat "MATCH " (ram:fmt-chainage-eq sEnd 0)) "RAM-SHEET-FRM"))

        (setq layName (strcat "RAM-" sz "-" (itoa idx)))
        (if (not (vl-catch-all-error-p (setq lay (vl-catch-all-apply 'vla-Add (list lays layName)))))
          (progn
            (setq pSpace (vla-get-Block lay))
            (vl-catch-all-apply 'vla-put-ActiveLayout (list doc lay))
            (ram:draw-lwpoly
              (list (list 12.0 12.0) (list (- wMm 12.0) 12.0)
                    (list (- wMm 12.0) (- hMm 12.0)) (list 12.0 (- hMm 12.0)))
              "RAM-SHEET-FRM" T)
            (ram:draw-text
              (list 20.0 (- hMm 22.0) 0.0)
              (strcat (ram:get 'project 'name) "  |  PLAN & PROFILE (" sz ")  |  "
                      (ram:fmt-chainage-eq s 1) " - " (ram:fmt-chainage-eq sEnd 1))
              4.0 "RAM-SHEET-FRM" 0.0 0 0)
            (ram:draw-sheet-titleblock wMm hMm
              (strcat (ram:fmt-chainage-eq s 0) " - " (ram:fmt-chainage-eq sEnd 0))
              idx totalSheets plotScale)
            ;; Earthwork & Mass-Haul Summary Box on Sheet 1
            (if (and (= idx 1) (ram:get 'xsec 'volumes))
              (progn
                (setq totCut (apply '+ (mapcar '(lambda (v) (nth 5 v)) (ram:get 'xsec 'volumes))))
                (setq totFill (apply '+ (mapcar '(lambda (v) (nth 6 v)) (ram:get 'xsec 'volumes))))
                (ram:draw-lwpoly
                  (list (list 22.0 30.0) (list 124.0 30.0) (list 124.0 46.0) (list 22.0 46.0))
                  "RAM-SHEET-FRM" T)
                (ram:draw-text (list 25.0 41.5 0.0)
                               (strcat "EARTHWORK SUMMARY (" (ram:safe-str (ram:get 'project 'volMethod)) ")")
                               2.2 "RAM-SHEET-FRM" 0.0 0 0)
                (ram:draw-text (list 25.0 36.8 0.0)
                               (strcat "Adj Cut: " (rtos totCut 2 0) " m3  |  Adj Fill: " (rtos totFill 2 0) " m3")
                               2.0 "RAM-SHEET-FRM" 0.0 0 0)
                (ram:draw-text (list 25.0 32.3 0.0)
                               (strcat "Net Mass Balance: " (rtos (- totCut totFill) 2 0) " m3")
                               2.0 "RAM-SHEET-FRM" 0.0 0 0)
              )
            )
            ;; Upper viewport: Framed & rotated Plan centered on station slice
            (setq vpPlan (vl-catch-all-apply 'vla-AddPViewport
                           (list pSpace (vlax-3d-point (list (/ wMm 2.0) (* hMm 0.68) 0.0))
                                 (- wMm 36.0) (* hMm 0.40))))
            (if (and vpPlan (not (vl-catch-all-error-p vpPlan)) ptMid)
              (ram:configure-viewport vpPlan (nth 0 ptMid) (nth 1 ptMid) vpScale (- azRad))
            )
            ;; Lower viewport: Framed Profile + Data Bands
            (setq vpProf (vl-catch-all-apply 'vla-AddPViewport
                           (list pSpace (vlax-3d-point (list (/ wMm 2.0) (* hMm 0.28) 0.0))
                                 (- wMm 36.0) (* hMm 0.30))))
            (if (and vpProf (not (vl-catch-all-error-p vpProf)))
              (ram:configure-viewport vpProf (+ px (- midSta startSta)) (+ py 15.0) vpScale 0.0)
            )
          )
        )
        (setq s (+ s span) idx (1+ idx))
      )
      (princ (strcat "\n[RAM] Created " (itoa (1- idx)) " framed & locked Paper-Space " sz " Layout tab(s) with Title Block, North Arrow & Scale Bar."))
    )
  )
)

;; Automated A1/A3 Cross-Section Sheet Layout Generator (synced to drawn grid coordinates)
(defun ram:create-xsec-layouts ( / sz doc lays wMm hMm cols rows perSheet count numSheets sIdx lay layName pSpace vp
                                   gOrig gDx gDy rowStart tx ty )
  (setq sz (ram:get 'layouts 'sheetSize))
  (setq cols (max 1 (ram:get 'layouts 'xsecCols)))
  (setq rows (max 1 (ram:get 'layouts 'xsecRows)))
  (setq perSheet (* cols rows))
  (setq count (length (ram:get 'xsec 'sections)))
  (if (= count 0) (progn (ram:xsec-compute-all) (setq count (length (ram:get 'xsec 'sections)))))
  (setq gOrig (ram:get 'xsec 'gridOrigin))
  (if (not gOrig) (setq gOrig '(0.0 0.0 0.0)))
  (setq gDx (if (ram:get 'xsec 'gridDx) (ram:get 'xsec 'gridDx) 70.4))
  (setq gDy (if (ram:get 'xsec 'gridDy) (ram:get 'xsec 'gridDy) 38.0))
  (setq doc (if (fboundp 'vlax-get-acad-object)
              (vl-catch-all-apply 'vla-get-ActiveDocument (list (vlax-get-acad-object)))
              nil))
  (if (or (= count 0) (not doc) (vl-catch-all-error-p doc))
    (princ "\n[RAM] Cross-section layouts require computed sections and Layout API access.")
    (progn
      (setq wMm (if (= sz "A3") 420.0 841.0))
      (setq hMm (if (= sz "A3") 297.0 594.0))
      (setq numSheets (1+ (fix (/ (1- count) perSheet))))
      (setq lays (vla-get-Layouts doc) sIdx 1)
      (while (<= sIdx numSheets)
        (setq layName (strcat "RAM-XS-" sz "-" (itoa sIdx)))
        (if (not (vl-catch-all-error-p (setq lay (vl-catch-all-apply 'vla-Add (list lays layName)))))
          (progn
            (setq pSpace (vla-get-Block lay))
            (vl-catch-all-apply 'vla-put-ActiveLayout (list doc lay))
            (ram:draw-lwpoly
              (list (list 12.0 12.0) (list (- wMm 12.0) 12.0)
                    (list (- wMm 12.0) (- hMm 12.0)) (list 12.0 (- hMm 12.0)))
              "RAM-SHEET-FRM" T)
            (ram:draw-text
              (list 20.0 (- hMm 22.0) 0.0)
              (strcat (ram:get 'project 'name) "  |  CROSS-SECTION SHEET " (itoa sIdx) " / " (itoa numSheets) " (" sz ")")
              4.0 "RAM-SHEET-FRM" 0.0 0 0)
            (ram:draw-sheet-titleblock wMm hMm "Cross-Sections" sIdx numSheets 500.0)
            (setq rowStart (* (1- sIdx) rows))
            (setq tx (+ (car gOrig) (* 0.5 (1- cols) gDx)))
            (setq ty (- (cadr gOrig) (* (+ rowStart (* 0.5 (1- rows))) gDy)))
            (setq vp (vl-catch-all-apply 'vla-AddPViewport
                       (list pSpace (vlax-3d-point (list (/ wMm 2.0) (* hMm 0.52) 0.0))
                             (- wMm 36.0) (* hMm 0.68))))
            (if (and vp (not (vl-catch-all-error-p vp)))
              (ram:configure-viewport vp tx ty 2.0 0.0)
            )
          )
        )
        (setq sIdx (1+ sIdx))
      )
      (princ (strcat "\n[RAM] Created " (itoa numSheets) " Cross-Section Layout tab(s) synced to grid origin."))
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

(defun ram:dlg-xsec-sheets ( / dclFile dclId act szList szIdx mList mIdx )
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
      (set_tile "ed_bal_t"    (rtos (ram:get 'project 'ballastThickness) 2 2))
      (set_tile "ed_drain_d"  (rtos (ram:get 'project 'drainDepth) 2 2))
      (set_tile "ed_span"     (rtos (ram:get 'layouts 'spanLength) 2 0))

      (setq szList '("A1" "A3"))
      (start_list "pop_sheet_sz")
      (mapcar 'add_list szList)
      (end_list)
      (setq szIdx (vl-position (ram:get 'layouts 'sheetSize) szList))
      (set_tile "pop_sheet_sz" (itoa (if szIdx szIdx 0)))

      (setq mList '("Prismoidal" "EndArea"))
      (start_list "pop_vol_method")
      (mapcar 'add_list mList)
      (end_list)
      (setq mIdx (vl-position (ram:get 'project 'volMethod) mList))
      (set_tile "pop_vol_method" (itoa (if mIdx mIdx 0)))

      (action_tile "btn_calc"   "(ram:xsec-save-tiles szList mList)(done_dialog 1)")
      (action_tile "btn_draw"   "(ram:xsec-save-tiles szList mList)(done_dialog 2)")
      (action_tile "btn_mass"   "(ram:xsec-save-tiles szList mList)(done_dialog 4)")
      (action_tile "btn_sheets" "(ram:xsec-save-tiles szList mList)(done_dialog 3)")
      (action_tile "btn_xsheet" "(ram:xsec-save-tiles szList mList)(done_dialog 5)")
      (action_tile "cancel"     "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (cond
        ((= act 1) (ram:rebuild-xsec))
        ((= act 2) (ram:with-undo 'ram:draw-xsec-grid))
        ((= act 3) (ram:with-undo 'ram:create-paper-space-layouts))
        ((= act 4) (ram:with-undo 'ram:draw-mass-haul-diagram))
        ((= act 5) (ram:with-undo 'ram:create-xsec-layouts))
      )
    )
  )
)

(defun ram:xsec-save-tiles (szList mList / )
  (ram:set 'xsec 'halfWidth         (ram:to-real (get_tile "ed_hw") 20.0))
  (ram:set 'xsec 'step              (ram:to-real (get_tile "ed_step") 2.0))
  (ram:set 'project 'formationWidth (ram:to-real (get_tile "ed_fw") 6.85))
  (ram:set 'project 'sideSlopeCut   (ram:to-real (get_tile "ed_cut_slp") 1.5))
  (ram:set 'project 'sideSlopeFill  (ram:to-real (get_tile "ed_fill_slp") 2.0))
  (ram:set 'project 'cutFactor      (ram:to-real (get_tile "ed_cut_fac") 0.90))
  (ram:set 'project 'fillFactor     (ram:to-real (get_tile "ed_fill_fac") 1.10))
  (ram:set 'project 'rowOffset      (ram:to-real (get_tile "ed_row_off") 15.0))
  (ram:set 'project 'ballastThickness (ram:to-real (get_tile "ed_bal_t") 0.35))
  (ram:set 'project 'drainDepth     (ram:to-real (get_tile "ed_drain_d") 0.60))
  (ram:set 'layouts 'spanLength     (ram:to-real (get_tile "ed_span") 500.0))
  (ram:set 'layouts 'sheetSize      (nth (atoi (get_tile "pop_sheet_sz")) szList))
  (ram:set 'project 'volMethod      (nth (atoi (get_tile "pop_vol_method")) mList))
)

(princ)
