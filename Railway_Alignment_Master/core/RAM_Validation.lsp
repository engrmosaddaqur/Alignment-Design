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
                              structs st sType sSta sInv el profPts formZ
                              gMode isDG minAllowedR rVal lsInVal lsOutVal recLs
                              joinType caVal mgEqCa dGradPct compPct effMax )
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
  (setq gMode (ram:safe-str (ram:get 'project 'gaugeMode)))
  (setq isDG  (ram:is-dual-gauge-p gMode))
  (setq minAllowedR (if (= (strcase gMode) "MG") (ram:br-std 'mgMinR 110.0) (ram:br-std 'bgMinR 175.0)))
  (setq designSpd (ram:get 'halign 'designSpeed))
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
           (setq rVal (if (cdr (assoc 'radius el)) (float (cdr (assoc 'radius el))) 0.0))
           (setq lsInVal  (if (cdr (assoc 'lsIn el)) (float (cdr (assoc 'lsIn el))) 0.0))
           (setq lsOutVal (if (cdr (assoc 'lsOut el)) (float (cdr (assoc 'lsOut el))) lsInVal))
           (if (< (cdr (assoc 'length el)) 0.0)
             (setq issues
               (cons (list "ERROR" "Horizontal Curve"
                           (strcat "Element " (cdr (assoc 'id el)) ": transition too long (negative circular arc). Fix: reduce Ls In/Out in RAMGEO or increase Radius."))
                     issues))
           )
           ;; BRWWM Ch. 4.3.1: sharpest allowed curve radius
           (if (and (> rVal 0.0) (< rVal minAllowedR))
             (setq issues
               (cons (list "ERROR" "BR Min Radius"
                           (strcat (cdr (assoc 'id el)) " R=" (rtos rVal 2 1) "m < BR min "
                                   (rtos minAllowedR 2 0) "m (" gMode "). Fix: increase Radius in RAMGEO."))
                     issues))
           )
           ;; BRLWRM Ch. 6.1 & Ch. 11.7.3: rail joining system & sharp curve requirements
           (if (> rVal 0.0)
             (progn
               (setq joinType (ram:br-rail-join-type rVal))
               (if (/= joinType "LWR")
                 (setq issues
                   (cons (list "INFO" "BR Rail Joining"
                               (strcat (cdr (assoc 'id el)) " R=" (rtos rVal 2 0) "m -> Use " joinType
                                       (if (< rVal (ram:br-std 'checkRailR 218.0))
                                         " + Check Rail (45E1/BS 90A) + Wide-Gauge PSC sleepers."
                                         (if (< rVal (ram:br-std 'wideGaugeR 438.0))
                                           " + Wide-Gauge PSC sleepers & 6/8/10 mm liners."
                                           " (LWR not permitted below R=880 m)."))))
                         issues))
               )
             )
           )
           ;; BRWWM Eq. 4.4: recommended transition length check
           (setq caVal (if (= (strcase gMode) "MG") (ram:get 'cant 'mgActualCant) (ram:get 'cant 'bgActualCant)))
           (setq recLs (ram:br-recommended-ls
                         (if caVal caVal 0.0)
                         (if (= (strcase gMode) "MG") 50.0 75.0)
                         (if designSpd designSpd 100.0)))
           (if (and (> rVal 0.0) (> recLs 0.0) (< (min lsInVal lsOutVal) recLs))
             (setq issues
               (cons (list "WARN" "BR Transition Eq.4.4"
                           (strcat (cdr (assoc 'id el)) " Ls=" (rtos (min lsInVal lsOutVal) 2 1)
                                   "m < Eq.4.4 desirable " (rtos recLs 2 0)
                                   "m. Fix: increase Ls In/Out in RAMGEO."))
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
    (if (and isDG (= (cdr (assoc 'gauge rec)) "BG") (> (cdr (assoc 'Ca rec)) (ram:br-std 'dgBgMaxCant 145.0)))
      (progn
        (setq mgEqCa (ram:br-dg-mg-cant (cdr (assoc 'Ca rec))))
        (setq issues
          (cons (list "ERROR" "BR Dual-Gauge Cant"
                      (strcat "BG Ca=" (rtos (cdr (assoc 'Ca rec)) 2 0)
                              "mm > DG cap 145mm (equiv MG Ca=" (rtos mgEqCa 2 1)
                              "mm > 90mm). Fix: lower BG Ca in RAMCANT."))
                issues))
      )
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
          (progn
            (setq issues
              (cons (list "WARN" "Vertical Alignment"
                          (strcat (cdr (assoc 'id vc)) " has zero vertical curve length."))
                    issues))
            (setq dGradPct (abs (- (* 100.0 (cdr (assoc 'g2 vc))) (* 100.0 (cdr (assoc 'g1 vc))))))
            (if (>= dGradPct (ram:br-std 'lwrVcurveDeltaG 0.4))
              (setq issues
                (cons (list "WARN" "BR LWR Vert Curve"
                            (strcat (cdr (assoc 'id vc)) " dG=" (rtos dGradPct 2 2)
                                    "% >= 0.40%: BRLWRM requires a vertical curve. Fix: set L > 0 in RAMVA."))
                      issues))
            )
          )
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
    (if (and (= sType "Bridge") (>= (nth 3 st) (ram:br-std 'bridgeGuardLen 12.2)))
      (setq issues
        (cons (list "INFO" "BR Bridge Guard Rail"
                    (strcat (nth 0 st) " span=" (rtos (nth 3 st) 2 1)
                            "m >= 12.2m (40ft): Guard rails & >=300mm ballast cushion required (Ch. 11.7.2)."))
              issues))
    )
    (if (or (= sType "LC") (= sType "Level Crossing"))
      (setq issues
        (cons (list "INFO" "BR Level Crossing"
                    (strcat (nth 0 st) " @ " (ram:fmt-chainage-eq sSta 1)
                            ": No rail joint within LC or +/-6.0m; keep outside LWR breathing length (Ch. 11.7.1)."))
              issues))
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

;; Concise Bangladesh Railway Track Construction Compliance Summary (RAMBRCHECK)
(defun ram:print-br-compliance-report ( / gMode isDG spd elems caBg caMg rVal lsMin vSafe joinT flag th25 )
  (setq gMode (ram:safe-str (ram:get 'project 'gaugeMode)))
  (setq isDG  (ram:is-dual-gauge-p gMode))
  (setq spd   (if (ram:get 'halign 'designSpeed) (ram:get 'halign 'designSpeed) 100.0))
  (setq caBg  (if (ram:get 'cant 'bgActualCant) (ram:get 'cant 'bgActualCant) 85.0))
  (setq caMg  (if (ram:get 'cant 'mgActualCant) (ram:get 'cant 'mgActualCant) 55.0))
  (setq th25  (ram:br-lwr-thermal-kn 25.0 (ram:br-std 'rail60E1AreaMm2 7670.0)))
  (setq elems (ram:get 'halign 'elements))
  (princ "\n============= BR TRACK COMPLIANCE SUMMARY (Typical) =============")
  (princ (strcat "\nGauge Mode : " gMode " | Design Speed: " (rtos spd 2 0) " km/h"))
  (princ (strcat "\nLWR 60E1   : P(dT=25C) = " (rtos th25 2 1) " kN (18.6 kN/C) | tm=29.5C, td=34.5-39.5C"))
  (princ (strcat "\nHot Patrol : Starts at td + " (if isDG "15C (Dual Gauge)" "20C (Single Gauge)")))
  (if isDG
    (princ (strcat "\nDG Cant    : BG Ca=" (rtos caBg 2 0) "mm (Cap 145mm) -> Equiv MG Ca="
                   (rtos (ram:br-dg-mg-cant caBg) 2 1) "mm (Cap 90mm)"))
  )
  (foreach el elems
    (if (and (= (cdr (assoc 'type el)) "Circular") (cdr (assoc 'radius el)))
      (progn
        (setq rVal  (float (cdr (assoc 'radius el))))
        (setq joinT (ram:br-rail-join-type rVal))
        (setq lsMin (ram:br-recommended-ls
                      (if (= (strcase gMode) "MG") caMg caBg)
                      (if (= (strcase gMode) "MG") 50.0 75.0) spd))
        (setq vSafe (ram:br-safe-speed rVal
                      (if (= (strcase gMode) "MG") caMg caBg)
                      (if (= (strcase gMode) "MG") 50.0 75.0)
                      (if (= (strcase gMode) "MG") "MG" "BG")))
        (setq flag  (cond
                      ((< rVal (ram:br-std 'checkRailR 218.0)) "CHECK RAIL + WIDE-GAUGE")
                      ((< rVal (ram:br-std 'wideGaugeR 438.0)) "WIDE-GAUGE + 6/8/10mm LINERS")
                      (T "STANDARD")
                    ))
        (princ (strcat "\n  " (cdr (assoc 'id el)) " R=" (rtos rVal 2 0) "m (D="
                       (rtos (ram:calc-degree-of-curve rVal) 2 2) "d) | " joinT
                       " | Vsafe=" (rtos vSafe 2 1) " km/h | Ls_min=" (rtos lsMin 2 0)
                       "m | " flag))
      )
    )
  )
  (princ "\nNote: Values are typical (BRWWM/BRLWRM 2013); project contract & BR circulars govern.")
  (princ "\n=================================================================\n")
  (princ)
)

(defun c:RAMBRCHECK () (ram:print-br-compliance-report))

(princ)
