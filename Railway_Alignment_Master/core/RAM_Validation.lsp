;;; ===========================================================================
;;; RAM_Validation.lsp - Engineering Design Validation Engine v1.0
;;; Checks:
;;;   1. Survey point duplicates
;;;   2. TIN surface coverage
;;;   3. Horizontal curve overlaps, reverse-curve minimum straight & compound check
;;;   4. Cant limits, runoff gradient (1:N), and curve Vmax vs design speed
;;;   5. Ground profile missing TIN coverage
;;;   6. Vertical curve overlaps, zero length, ruling gradient (1:N) & min K
;;;   7. Structures: turnout-on-curve/transition conflicts & invert clearance
;;; ===========================================================================

(defun ram:run-validation ( / issues pts dupCount tris elems overlaps cRecs missing
                              pvis prevEvc prevCurveDir prevTanLen minRevStr
                              rulingDen maxGradPct minK designSpd gEff maxCd vMax
                              structs st sType sSta sInv el profPts formZ )
  (setq issues '())

  ;; 1. Survey points & duplicates
  (setq pts (ram:get 'points 'list))
  (if (= (length pts) 0)
    (setq issues (cons (list "WARN" "Survey Points" "No survey points imported yet.") issues))
    (progn
      (setq dupCount (ram:count-duplicate-pts pts))
      (if (> dupCount 0)
        (setq issues (cons (list "ERROR" "Survey Points"
                                 (strcat (itoa dupCount) " duplicate point number(s) detected.")) issues))
      )
    )
  )

  ;; 2. TIN surface
  (setq tris (ram:get 'surface 'triangles))
  (if (= (length tris) 0)
    (setq issues (cons (list "WARN" "TIN Surface" "Surface has no triangles. Build surface in Module 04.") issues))
  )

  ;; 3. Horizontal Alignment, Overlap, Reverse-Curve Straight & Compound Curves
  (setq elems (ram:get 'halign 'elements))
  (setq minRevStr (max 0.0 (if (ram:get 'project 'minReverseStraight) (ram:get 'project 'minReverseStraight) 50.0)))
  (if (= (length elems) 0)
    (setq issues (cons (list "WARN" "Horizontal Alignment" "No alignment geometry defined.") issues))
    (progn
      (setq prevCurveDir nil prevTanLen 0.0)
      (foreach el elems
        (cond
          ((= (cdr (assoc 'type el)) "Tangent")
           (setq prevTanLen (cdr (assoc 'length el)))
          )
          ((= (cdr (assoc 'type el)) "Circular")
           (if (< (cdr (assoc 'length el)) 0.0)
             (setq issues
               (cons (list "ERROR" "Horizontal Curve"
                           (strcat "Element " (cdr (assoc 'id el)) ": transition too long (negative circular arc). Fix: reduce Ls In/Out in RAMGEO or increase Radius."))
                     issues))
           )
           (if (and prevCurveDir (/= prevCurveDir (cdr (assoc 'dir el))) (< prevTanLen minRevStr))
             (setq issues
               (cons (list "WARN" "Reverse Curve"
                           (strcat "Straight before " (cdr (assoc 'id el)) " is " (rtos prevTanLen 2 1)
                                   "m (< min " (rtos minRevStr 2 1) "m). Fix: add >="
                                   (rtos (- minRevStr prevTanLen) 2 1) "m straight or shorten Ls."))
                     issues))
           )
           (setq prevCurveDir (cdr (assoc 'dir el)))
           (setq prevTanLen 0.0)
          )
        )
      )
    )
  )
  (setq overlaps (ram:get 'halign 'overlapWarnings))
  (foreach ow overlaps
    (setq issues (cons (list "ERROR" "Curve Overlap" ow) issues))
  )

  ;; 4. Cant Limits, Runoff Gradient (1 in N) & Curve Vmax Check
  (setq cRecs (ram:get 'cant 'records))
  (setq designSpd (ram:get 'halign 'designSpeed))
  (foreach rec cRecs
    (if (and (cdr (assoc 'status rec)) (wcmatch (cdr (assoc 'status rec)) "FAIL*"))
      (setq issues
        (cons (list "ERROR" "Cant Design"
                    (strcat (cdr (assoc 'gauge rec)) " @ " (ram:fmt-chainage-eq (cdr (assoc 'chainage rec)) 3)
                            " -> " (cdr (assoc 'status rec))))
              issues))
    )
    (setq gEff  (if (= (cdr (assoc 'gauge rec)) "MG") (ram:get 'cant 'mgEffGauge) (ram:get 'cant 'bgEffGauge)))
    (setq maxCd (if (= (cdr (assoc 'gauge rec)) "MG") (ram:get 'cant 'mgMaxCd) (ram:get 'cant 'bgMaxCd)))
    (setq vMax  (ram:calc-vmax-kmh gEff (cdr (assoc 'radius rec)) (cdr (assoc 'Ca rec)) maxCd))
    (if (and (> vMax 0.0) (< vMax designSpd))
      (setq issues
        (cons (list "WARN" "Speed Limit"
                    (strcat (cdr (assoc 'gauge rec)) " @ " (ram:fmt-chainage-eq (cdr (assoc 'chainage rec)) 2)
                            " Vmax=" (rtos vMax 2 1) " km/h < Design Speed " (rtos designSpd 2 1)
                            " km/h. Fix: increase Radius/Cant in RAMCANT or post speed restriction."))
              issues))
    )
  )

  ;; 5. Surface Coverage
  (setq missing (ram:get 'profile 'missingStations))
  (if (and missing (> (length missing) 0))
    (setq issues
      (cons (list "WARN" "Ground Profile"
                  (strcat (itoa (length missing)) " station(s) outside TIN surface coverage."))
            issues))
  )

  ;; 6. Vertical Curve Overlap, Zero-Length, Ruling Gradient, Grade Compensation & Minimum K
  (setq rulingDen (max 20.0 (if (ram:get 'project 'rulingGradDen) (ram:get 'project 'rulingGradDen) 150.0)))
  (setq maxGradPct (/ 100.0 rulingDen))
  (setq minK (max 10.0 (if (ram:get 'project 'minVerticalK) (ram:get 'project 'minVerticalK) 120.0)))
  (setq pvis (ram:get 'valign 'curves))
  (setq structs (ram:get 'structures 'list))
  (setq profPts (ram:get 'profile 'samples))
  (if (and pvis (> (length pvis) 0))
    (progn
      (setq prevEvc -1e12)
      (foreach vc pvis
        (if (< (cdr (assoc 'bvc vc)) prevEvc)
          (setq issues
            (cons (list "ERROR" "Vertical Alignment"
                        (strcat "Overlap detected at " (cdr (assoc 'id vc))))
                  issues))
        )
        (if (<= (cdr (assoc 'L vc)) 0.0)
          (setq issues
            (cons (list "WARN" "Vertical Alignment"
                        (strcat (cdr (assoc 'id vc)) " has zero vertical curve length."))
                  issues))
          (if (and (cdr (assoc 'K vc)) (> (cdr (assoc 'K vc)) 0.0) (< (cdr (assoc 'K vc)) minK))
            (setq issues
              (cons (list "WARN" "Vertical K-Value"
                          (strcat (cdr (assoc 'id vc)) " K=" (rtos (cdr (assoc 'K vc)) 2 1)
                                  " < min " (rtos minK 2 1) ". Fix: increase L in RAMVA to >= "
                                  (rtos (* minK (abs (- (* 100.0 (cdr (assoc 'g2 vc))) (* 100.0 (cdr (assoc 'g1 vc)))))) 2 1) "m."))
                    issues))
          )
        )
        (if (or (> (abs (* 100.0 (cdr (assoc 'g1 vc)))) maxGradPct)
                (> (abs (* 100.0 (cdr (assoc 'g2 vc)))) maxGradPct))
          (setq issues
            (cons (list "WARN" "Ruling Gradient"
                        (strcat (cdr (assoc 'id vc)) " exceeds max ruling gradient 1:" (rtos rulingDen 2 0)
                                " (" (rtos maxGradPct 2 2) "%). Fix: flatten grade or adjust PVI elev in RAMVA."))
                  issues))
        )
        ;; Warn if vertical curve overlaps a horizontal curve or transition (TS-ST)
        (foreach el elems
          (if (and (/= (cdr (assoc 'type el)) "Tangent")
                   (cdr (assoc 'startSta el))
                   (cdr (assoc 'endSta el))
                   (<= (cdr (assoc 'bvc vc)) (cdr (assoc 'endSta el)))
                   (>= (cdr (assoc 'evc vc)) (cdr (assoc 'startSta el))))
            (setq issues
              (cons (list "WARN" "Curve Coordination"
                          (strcat (cdr (assoc 'id vc)) " vertical curve overlaps horizontal "
                                  (cdr (assoc 'type el)) " (" (cdr (assoc 'id el)) ")."))
                    issues))
          )
        )
        ;; Warn if vertical curve overlaps a Bridge or Turnout
        (foreach st structs
          (if (and (or (= (nth 1 st) "Bridge") (= (nth 1 st) "Turnout"))
                   (>= (nth 2 st) (cdr (assoc 'bvc vc)))
                   (<= (nth 2 st) (cdr (assoc 'evc vc))))
            (setq issues
              (cons (list "WARN" "Structure Overlap"
                          (strcat (nth 0 st) " (" (nth 1 st) ") @ " (ram:fmt-chainage-eq (nth 2 st) 1)
                                  " lies inside vertical curve " (cdr (assoc 'id vc)) "."))
                    issues))
          )
        )
        (setq prevEvc (cdr (assoc 'evc vc)))
      )
    )
  )

  ;; 6b. Grade Compensation Check on Horizontal Curves (BG 0.04%/deg, MG 0.03%/deg)
  (foreach ps profPts
    (if (and (>= (length ps) 7) (nth 6 ps) (> (nth 6 ps) 0.0))
      (progn
        (setq compPct (ram:calc-grade-comp-pct (nth 6 ps) (ram:get 'project 'gaugeMode)))
        (setq effMax  (max 0.0 (- maxGradPct compPct)))
        (if (> (abs (nth 5 ps)) effMax)
          (setq issues
            (cons (list "WARN" "Grade Compensation"
                        (strcat "STA " (ram:fmt-chainage-eq (nth 0 ps) 1)
                                " |g|=" (rtos (abs (nth 5 ps)) 2 2) "% > compensated limit "
                                (rtos effMax 2 2) "% (R=" (rtos (nth 6 ps) 2 0) "m, comp="
                                (rtos compPct 2 2) "%)."))
                  issues))
        )
      )
    )
  )

  ;; 7. Structures: Turnout-on-Curve/Transition Conflict & Invert Clearance
  (foreach st structs
    (setq sType (nth 1 st) sSta (nth 2 st) sInv (nth 4 st))
    (if (= sType "Turnout")
      (progn
        (setq el (ram:ha-element-at sSta))
        (if (and el (/= (cdr (assoc 'type el)) "Tangent"))
          (setq issues
            (cons (list "ERROR" "Turnout Conflict"
                        (strcat (nth 0 st) " @ " (ram:fmt-chainage-eq sSta 2)
                                " falls inside " (cdr (assoc 'type el)) " (" (cdr (assoc 'id el))
                                "). Fix: relocate turnout to a tangent in RAMSTR."))
                  issues))
        )
      )
    )
    (if (and (or (= sType "Bridge") (= sType "Culvert")) (> sInv 0.0) (> (length profPts) 0))
      (progn
        (setq formZ nil)
        (foreach ps profPts
          (if (and (not formZ) (< (abs (- (nth 0 ps) sSta)) 15.0))
            (setq formZ (nth 2 ps))
          )
        )
        (if (and formZ (< (- formZ sInv) 1.0))
          (setq issues
            (cons (list "WARN" "Structure Clearance"
                        (strcat (nth 0 st) " @ " (ram:fmt-chainage-eq sSta 2)
                                " clearance " (rtos (- formZ sInv) 2 2)
                                "m < 1.00m. Fix: raise Rail Level by >="
                                (rtos (- 1.0 (- formZ sInv)) 2 2) "m in RAMVA."))
                  issues))
        )
      )
    )
  )

  (if (= (length issues) 0)
    (setq issues (list (list "OK" "System" "All engineering validations passed.")))
  )
  (reverse issues)
)

(defun ram:count-duplicate-pts (pts / seen dup id )
  (setq seen '() dup 0)
  (foreach p pts
    (setq id (ram:safe-str (car p)))
    (if (member id seen)
      (setq dup (1+ dup))
      (setq seen (cons id seen))
    )
  )
  dup
)

(defun ram:print-validation-report ( / issues )
  (setq issues (ram:run-validation))
  (princ "\n---------------- RAM v1.0 VALIDATION REPORT ----------------")
  (foreach row issues
    (princ (strcat "\n[" (nth 0 row) "] " (nth 1 row) ": " (nth 2 row)))
  )
  (princ "\n------------------------------------------------------------\n")
  issues
)

(princ)
