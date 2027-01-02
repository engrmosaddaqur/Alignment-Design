;;; ===========================================================================
;;; 18_BRTrackTools.lsp - Module 18: BR Track Construction, LWR/SEJ, Signs,
;;; Versine, GIBR Handover Pack, 3D Corridor, Drainage Check, Notes & Smoke Test
;;; Part of Alignment Master v1.0 (AutoCAD LT-safe pure entmake, 1-step Undo)
;;; Note: Typical values from BRWWM/BRLWRM 2013 & track construction guide.
;;;       Project contract documents & latest BR circulars always govern.
;;; ===========================================================================

;; Helper: draw true 3D POLYLINE via pure entmake (AutoCAD LT-safe)
(defun ram:draw-3dpoly (pts3d lay / )
  (if (>= (length pts3d) 2)
    (progn
      (entmake
        (list
          (cons 0 "POLYLINE")
          (cons 100 "AcDbEntity")
          (cons 8 lay)
          (cons 100 "AcDb3dPolyline")
          (cons 66 1)
          (cons 10 '(0.0 0.0 0.0))
          (cons 70 8)
        )
      )
      (foreach p pts3d
        (entmake
          (list
            (cons 0 "VERTEX")
            (cons 100 "AcDbEntity")
            (cons 8 lay)
            (cons 100 "AcDbVertex")
            (cons 100 "AcDb3dPolylineVertex")
            (cons 10 (list (float (nth 0 p)) (float (nth 1 p)) (float (nth 2 p))))
            (cons 70 32)
          )
        )
      )
      (entmake (list (cons 0 "SEQEND") (cons 8 lay)))
      T
    )
    nil
  )
)

;; Helper: theoretical versine (mm) on chord C (m) at radius R (m)
;; v = (C^2 / (8 * R)) * 1000
(defun ram:br-versine-mm (chordM radiusM / )
  (if (or (<= radiusM 1e-3) (<= chordM 0.0))
    0.0
    (/ (* chordM chordM 1000.0) (* 8.0 radiusM))
  )
)

;; Helper: element radius at station (returns positive R or 0.0 on tangent)
(defun ram:br-radius-at-sta (sta / elems rFound s0 s1 elType rMax lsIn lsOut tLoc )
  (setq elems (ram:get 'halign 'elements))
  (setq rFound 0.0)
  (foreach el elems
    (setq s0 (float (cdr (assoc 'startSta el))))
    (setq s1 (float (cdr (assoc 'endSta el))))
    (if (and (>= sta (- s0 1e-6)) (<= sta (+ s1 1e-6)))
      (progn
        (setq elType (cdr (assoc 'type el)))
        (cond
          ((= elType "Circular")
           (setq rFound (float (cdr (assoc 'radius el))))
          )
          ((= elType "TransitionIn")
           (setq rMax (float (cdr (assoc 'radius el))))
           (setq lsIn (max 1e-3 (- s1 s0)))
           (setq tLoc (/ (- sta s0) lsIn))
           (if (> tLoc 1e-3) (setq rFound (/ rMax tLoc)))
          )
          ((= elType "TransitionOut")
           (setq rMax (float (cdr (assoc 'radius el))))
           (setq lsOut (max 1e-3 (- s1 s0)))
           (setq tLoc (/ (- s1 sta) lsOut))
           (if (> tLoc 1e-3) (setq rFound (/ rMax tLoc)))
          )
        )
      )
    )
  )
  rFound
)

;; Helper: safe alignment total length from chainage or elements
(defun ram:br-align-bounds ( / elems sMin sMax )
  (setq elems (ram:get 'halign 'elements))
  (if (> (length elems) 0)
    (progn
      (setq sMin (float (cdr (assoc 'startSta (car elems)))))
      (setq sMax (float (cdr (assoc 'endSta (last elems)))))
      (list sMin sMax)
    )
    nil
  )
)

;; Helper: ensure output folder path with trailing slash
(defun ram:br-out-file (fname / dir )
  (setq dir (ram:safe-str (ram:get 'project 'folder)))
  (if (= dir "") (setq dir *RAM:DEFAULT-INSTALL-DIR*))
  (if (and (> (strlen dir) 0)
           (not (member (substr dir (strlen dir) 1) '("/" "\\"))))
    (setq dir (strcat dir "/"))
  )
  (strcat dir fname)
)

;; Helper: draw a simple flag/sign post offset perpendicular to alignment
;; Safe vertical design elevation lookup (returns 0.0 when no PVIs exist)
(defun ram:br-design-elev (sta / pvis curves )
  (setq pvis (ram:get 'valign 'pvis))
  (setq curves (ram:get 'valign 'curves))
  (if (and pvis (> (length pvis) 0))
    (float (ram:va-eval-elev sta pvis (if curves curves '())))
    0.0
  )
)

(defun ram:br-draw-post (sta offSide offDist labelStr lay / pt azRad nx ny pBase pTop )
  (setq pt (ram:ha-point-at-sta sta))
  (if pt
    (progn
      (setq azRad (ram:deg->rad (nth 2 pt)))
      (setq nx (- (sin azRad)) ny (cos azRad))
      (setq pBase (list (nth 0 pt) (nth 1 pt) 0.0))
      (setq pTop  (list (+ (nth 0 pt) (* nx offSide offDist))
                        (+ (nth 1 pt) (* ny offSide offDist)) 0.0))
      (ram:draw-line pBase pTop lay)
      (ram:draw-circle pTop (ram:text-ht 0.45) lay)
      (ram:draw-text (list (+ (car pTop) (* nx offSide (ram:text-ht 0.8)))
                           (+ (cadr pTop) (* ny offSide (ram:text-ht 0.8))) 0.0)
                     labelStr (ram:text-ht 1.1) lay (+ azRad (/ pi 2.0)) 1 0)
      T
    )
    nil
  )
)

;; ===========================================================================
;; 1. RAMLWR - LWR & SEJ Layout Plan + Destressing Schedule CSV
;; ===========================================================================
(defun ram:br-draw-lwr-plan ( / bounds sMin sMax gMode isDg area dT thermalKn
                                ballastR breathLen tdMin tdMax hotPatrol
                                elems circs exclCount structs sejSta sPt azRad
                                csvPath fp tp t0 ancPerC extMm lwrLen )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-LWR-PLAN")
  (setq bounds (ram:br-align-bounds))
  (if (not bounds)
    (princ "\n[RAM] No alignment found. Run RAMHA or RAMDEMO first.")
    (progn
      (setq sMin (car bounds) sMax (cadr bounds))
      (setq gMode (ram:safe-str (ram:get 'project 'gaugeMode)))
      (setq isDg (ram:is-dual-gauge-p gMode))
      (setq area (ram:br-std 'rail60E1AreaMm2 7670.0))
      (setq dT 25.0)
      (setq thermalKn (ram:br-lwr-thermal-kn dT area))
      (setq ballastR 10.0) ;; typical longitudinal ballast resistance (kN/m per rail)
      (setq breathLen (/ thermalKn ballastR))
      (setq tdMin (ram:br-std 'tdMinC 34.5))
      (setq tdMax (ram:br-std 'tdMaxC 39.5))
      (setq hotPatrol (+ tdMax (if isDg (ram:br-std 'dgHotPatrolOffC 15.0) (ram:br-std 'sgHotPatrolOffC 20.0))))

      ;; Mark LWR Start/End boards & Breathing Length markers
      (ram:br-draw-post sMin 1.0 4.0 (strcat "LWR START " (ram:fmt-chainage-eq sMin 1)) "RAM-LWR-PLAN")
      (ram:br-draw-post sMax 1.0 4.0 (strcat "LWR END " (ram:fmt-chainage-eq sMax 1)) "RAM-LWR-PLAN")
      (if (> (- sMax sMin) (* 2.0 breathLen))
        (progn
          (ram:br-draw-post (+ sMin breathLen) -1.0 3.5 (strcat "BL=" (rtos breathLen 2 1) "m") "RAM-LWR-PLAN")
          (ram:br-draw-post (- sMax breathLen) -1.0 3.5 (strcat "BL=" (rtos breathLen 2 1) "m") "RAM-LWR-PLAN")
        )
      )

      ;; Check curves sharper than 880 m (LWR prohibited)
      (setq elems (ram:get 'halign 'elements))
      (setq circs (vl-remove-if-not '(lambda (e) (= (cdr (assoc 'type e)) "Circular")) elems))
      (setq exclCount 0)
      (foreach el circs
        (if (< (float (cdr (assoc 'radius el))) (ram:br-std 'lwrMinR 880.0))
          (progn
            (setq exclCount (1+ exclCount))
            (ram:br-draw-post (float (cdr (assoc 'startSta el))) -1.0 5.0
                              (strcat "NO LWR (R=" (rtos (cdr (assoc 'radius el)) 2 0) "m)")
                              "RAM-LWR-PLAN")
          )
        )
      )

      ;; Mark GIRJ & SEJ exclusion warnings at Turnouts, Bridges & Level Crossings
      (setq structs (ram:get 'structures 'list))
      (foreach st structs
        (cond
          ((= (nth 1 st) "Turnout")
           (ram:br-draw-post (- (nth 2 st) 38.4) 1.0 4.5 (strcat "SEJ/Buffer " (nth 0 st)) "RAM-LWR-PLAN")
          )
          ((= (nth 1 st) "Level Crossing")
           (if (or (< (- (nth 2 st) sMin) breathLen) (< (- sMax (nth 2 st)) breathLen))
             (princ (strcat "\n[BR WARN] Level Crossing " (nth 0 st) " lies inside LWR breathing length (" (rtos breathLen 2 1) "m)!"))
           )
           (ram:br-draw-post (nth 2 st) -1.0 4.5 (strcat "LC ±6m NO JOINT (" (nth 0 st) ")") "RAM-LWR-PLAN")
          )
          ((= (nth 1 st) "Station")
           (ram:br-draw-post (nth 2 st) 1.0 4.5 (strcat "GIRJ G3L (" (nth 0 st) ")") "RAM-LWR-PLAN")
          )
        )
      )

      ;; Suggest midpoint SEJ marker only if R >= 3500 m (or tangent)
      (setq sejSta (* 0.5 (+ sMin sMax)))
      (setq sPt (ram:ha-point-at-sta sejSta))
      (if sPt
        (progn
          (setq azRad (ram:br-radius-at-sta sejSta))
          (if (or (<= azRad 1e-3) (>= azRad (ram:br-std 'sejMinR 3500.0)))
            (ram:br-draw-post sejSta 1.0 3.0 "SEJ REF PILLAR" "RAM-LWR-PLAN")
            (princ (strcat "\n[BR WARN] Midpoint R=" (rtos azRad 2 0) "m < 3500m: SEJ NOT permitted here."))
          )
        )
      )

      ;; Export LWR Destressing Schedule CSV
      (setq csvPath (ram:br-out-file "LWR_Destressing_Schedule.csv"))
      (setq fp (open csvPath "w"))
      (if fp
        (progn
          (write-line "Parameter,Value,Unit,Basis / Reference" fp)
          (write-line (strcat (ram:csv-quote "Gauge Mode") "," (ram:csv-quote gMode) ",-,BRWWM / BRLWRM") fp)
          (write-line (strcat "Corridor Start," (ram:csv-quote (ram:fmt-chainage-eq sMin 3)) ",m,Alignment Start") fp)
          (write-line (strcat "Corridor End," (ram:csv-quote (ram:fmt-chainage-eq sMax 3)) ",m,Alignment End") fp)
          (setq lwrLen (- sMax sMin))
          (write-line (strcat "LWR Section Length," (rtos lwrLen 2 2) ",m,Total Length") fp)
          (write-line (strcat "Rail Section Area (60E1)," (rtos area 2 1) ",mm2,EN 13674-1") fp)
          (write-line (strcat "Thermal Force (dT=25C)," (rtos thermalKn 2 1) ",kN,Eq. 6.1 (E*A*alpha*dT)") fp)
          (write-line (strcat "Estimated Breathing Length," (rtos breathLen 2 1) ",m,BRLWRM (R=10 kN/m)") fp)
          (write-line (strcat "Destressing Temp Min (td_min)," (rtos tdMin 2 1) ",degC,tm + 5C (60 kg/m)") fp)
          (write-line (strcat "Destressing Temp Max (td_max)," (rtos tdMax 2 1) ",degC,tm + 10C (60 kg/m)") fp)
          (write-line (strcat "Hot Weather Patrolling Starts," (rtos hotPatrol 2 1) ",degC," (if isDg "DG: td+15C" "SG: td+20C")) fp)
          (setq tp 30.0 t0 36.0)
          (setq ancPerC (if (or (= (strcase gMode) "MG")) (ram:br-std 'anchorMgMperC 4.5) (ram:br-std 'anchorBgMperC 2.5)))
          (setq extMm (ram:br-lwr-destress-ext 500.0 t0 tp))
          (write-line (strcat "Sample Anchor Length (t0=36C tp=30C)," (rtos (* ancPerC (- t0 tp)) 2 1) ",m,Eq. 6.3 (" (rtos ancPerC 2 1) " m/degC)") fp)
          (write-line (strcat "Sample Tensor Extension (500m dT=6C)," (rtos extMm 2 1) ",mm,Eq. 6.4 (L*alpha*dT)") fp)
          (write-line (strcat "Curves Excluded from LWR (R<880m)," (itoa exclCount) ",nos,BRLWRM Sec 203") fp)
          (close fp)
          (princ (strcat "\n[RAM] LWR/SEJ plan drawn & schedule exported: " csvPath))
        )
        (princ "\n[RAM] LWR/SEJ plan drawn (could not write CSV to project folder).")
      )
      T
    )
  )
)

;; ===========================================================================
;; 2. RAMSIGNS - Track Signs, Furniture & Special Location Detailing
;; ===========================================================================
(defun ram:br-draw-track-signs ( / bounds sMin sMax sta kmIdx pvis p1 p2 gPct gLbl
                                   elems circs el R lc ls1 ls2 caMm vMax s0 s1
                                   structs st span stSta refSta dLoc )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-TRACK-SIGNS")
  (ram:clear-layer "RAM-DETAIL-BR")
  (setq bounds (ram:br-align-bounds))
  (if (not bounds)
    (princ "\n[RAM] No alignment found. Run RAMHA or RAMDEMO first.")
    (progn
      (setq sMin (car bounds) sMax (cadr bounds))

      ;; Kilometre & Hectometre posts (left side in direction of traffic)
      (setq sta (* 100.0 (float (ram:floor (/ sMin 100.0)))))
      (if (< sta sMin) (setq sta (+ sta 100.0)))
      (while (<= sta sMax)
        (setq kmIdx (ram:floor (/ sta 1000.0)))
        (if (< (abs (- sta (* 1000.0 kmIdx))) 0.01)
          (ram:br-draw-post sta 1.0 3.2 (strcat "KM " (itoa kmIdx)) "RAM-TRACK-SIGNS")
          (ram:br-draw-post sta 1.0 2.4 (strcat "HM " (itoa (ram:floor (/ (rem sta 1000.0) 100.0)))) "RAM-TRACK-SIGNS")
        )
        (setq sta (+ sta 100.0))
      )

      ;; Gradient posts at each PVI slope change
      (setq pvis (ram:get 'valign 'pvis))
      (if (>= (length pvis) 2)
        (progn
          (setq kmIdx 0)
          (while (< kmIdx (1- (length pvis)))
            (setq p1 (nth kmIdx pvis) p2 (nth (1+ kmIdx) pvis))
            (if (> (abs (- (nth 0 p2) (nth 0 p1))) 0.1)
              (progn
                (setq gPct (* 100.0 (/ (- (nth 1 p2) (nth 1 p1)) (- (nth 0 p2) (nth 0 p1)))))
                (setq gLbl
                  (cond
                    ((< (abs gPct) 0.005) "GRAD LEVEL")
                    ((> gPct 0.0) (strcat "1 in " (rtos (/ 100.0 gPct) 2 0) " UP"))
                    (T (strcat "1 in " (rtos (/ 100.0 (abs gPct)) 2 0) " DN"))
                  )
                )
                (ram:br-draw-post (nth 0 p1) -1.0 3.4 gLbl "RAM-TRACK-SIGNS")
              )
            )
            (setq kmIdx (1+ kmIdx))
          )
        )
      )

      ;; Curve Boards, 10 m Reference Posts & Sharp-Curve Special Detailing
      (setq elems (ram:get 'halign 'elements))
      (setq circs (vl-remove-if-not '(lambda (e) (= (cdr (assoc 'type e)) "Circular")) elems))
      (setq kmIdx 1)
      (foreach el circs
        (setq R (float (cdr (assoc 'radius el))))
        (setq lc (float (cdr (assoc 'length el))))
        (setq ls1 (if (cdr (assoc 'lsIn el)) (float (cdr (assoc 'lsIn el))) 0.0))
        (setq ls2 (if (cdr (assoc 'lsOut el)) (float (cdr (assoc 'lsOut el))) 0.0))
        (setq caMm (if (ram:get 'cant 'bgActual) (float (ram:get 'cant 'bgActual)) 145.0))
        (if (and (ram:is-dual-gauge-p (ram:safe-str (ram:get 'project 'gaugeMode))) (> caMm 145.0))
          (setq caMm 145.0)
        )
        (setq vMax (ram:br-safe-speed R caMm 75.0 "BG"))
        (setq s0 (max sMin (- (float (cdr (assoc 'startSta el))) ls1)))
        (setq s1 (min sMax (+ (float (cdr (assoc 'endSta el))) ls2)))

        ;; Curve Board outside curve at TS
        (ram:br-draw-post s0 -1.0 5.5
                          (strcat "C-" (itoa kmIdx) " R=" (rtos R 2 0) "m Lc=" (rtos lc 2 0)
                                  " Ls=" (rtos ls1 2 0) " Ca=" (rtos caMm 2 0) "mm V=" (rtos vMax 2 0))
                          "RAM-TRACK-SIGNS")

        ;; 10 m Curve Reference Posts (50 m before TS to 50 m after ST)
        (setq refSta (max sMin (- s0 50.0)))
        (while (<= refSta (min sMax (+ s1 50.0)))
          (ram:br-draw-post refSta -1.0 1.676 "" "RAM-DETAIL-BR")
          (setq refSta (+ refSta 10.0))
        )

        ;; Wide-Gauge PSC sleeper zone (R < 438 m)
        (if (< R (ram:br-std 'wideGaugeR 438.0))
          (ram:br-draw-post (* 0.5 (+ s0 s1)) 1.0 4.8
                            (strcat "WIDE-GAUGE PSC + 6/8/10mm LINER (R=" (rtos R 2 0) "m)")
                            "RAM-DETAIL-BR")
        )

        ;; Check Rail required (R < 218 m)
        (if (< R (ram:br-std 'checkRailR 218.0))
          (ram:br-draw-post (* 0.5 (+ s0 s1)) -1.0 6.5
                            (strcat "CHECK RAIL 45E1/BS90A REQ (R=" (rtos R 2 0) "m)")
                            "RAM-DETAIL-BR")
        )
        (setq kmIdx (1+ kmIdx))
      )

      ;; Structure Signs: Whistle Boards (W) at LC & Bridge Guard Rail / Retaining Wall Detailing
      (setq structs (ram:get 'structures 'list))
      (foreach st structs
        (setq stSta (float (nth 2 st)))
        (setq span (float (nth 3 st)))
        (cond
          ((= (nth 1 st) "Level Crossing")
           (if (>= (- stSta 300.0) sMin) (ram:br-draw-post (- stSta 300.0) 1.0 3.6 "W" "RAM-TRACK-SIGNS"))
           (if (<= (+ stSta 300.0) sMax) (ram:br-draw-post (+ stSta 300.0) -1.0 3.6 "W" "RAM-TRACK-SIGNS"))
          )
          ((= (nth 1 st) "Bridge")
           (if (>= span (ram:br-std 'bridgeGuardLen 12.2))
             (progn
               (ram:br-draw-post stSta 1.0 5.2
                                 (strcat "GUARD RAIL REQ (L=" (rtos span 2 1) "m, clr 215/250mm) + CUSHION 300mm")
                                 "RAM-DETAIL-BR")
               (ram:br-draw-post (- stSta (* 0.5 span)) -1.0 4.6
                                 "RET WALL 13m (MAJOR) / 250->300mm TRANS"
                                 "RAM-DETAIL-BR")
             )
             (ram:br-draw-post (- stSta (* 0.5 span)) -1.0 4.2
                               "RET WALL 6.5m (MINOR)"
                               "RAM-DETAIL-BR")
           )
          )
        )
      )
      (princ "\n[RAM] Track signs, curve boards, 10m ref posts & bridge/curve detailing drawn.")
      T
    )
  )
)

;; ===========================================================================
;; 3. RAMVERSINE - Theoretical Versine Table & Field Setting-Out CSV
;; ===========================================================================
(defun ram:br-export-versine-stakeout ( / bounds sMin sMax sta step R v10 v20
                                          pt gl rl cantMm elName vCsv sCsv fpV fpS rowCnt )
  (setq bounds (ram:br-align-bounds))
  (if (not bounds)
    (princ "\n[RAM] No alignment found. Run RAMHA or RAMDEMO first.")
    (progn
      (setq sMin (car bounds) sMax (cadr bounds))
      (setq vCsv (ram:br-out-file "Versine_Table.csv"))
      (setq sCsv (ram:br-out-file "Setting_Out_Field_Stakes.csv"))
      (setq fpV (open vCsv "w"))
      (setq fpS (open sCsv "w"))
      (if fpV (write-line "Station,Raw_m,Radius_m,Versine_10m_mm,Versine_20m_mm,Note" fpV))
      (if fpS (write-line "Station,Easting,Northing,Azimuth_deg,Ground_Z,Design_Z,Cant_mm,Radius_m,Stake_Type,Versine_10m_mm" fpS))
      (setq sta sMin rowCnt 0)
      (while (<= sta (+ sMax 1e-4))
        (setq R (ram:br-radius-at-sta sta))
        (setq v10 (if (> R 1e-3) (ram:br-versine-mm 10.0 R) 0.0))
        (setq v20 (if (> R 1e-3) (ram:br-versine-mm 20.0 R) 0.0))
        (setq pt (ram:ha-point-at-sta sta))
        (setq gl (if pt (ram:srf-get-elev (nth 0 pt) (nth 1 pt)) 0.0))
        (setq rl (ram:br-design-elev sta))
        (setq cantMm (if (> R 1e-3) (min 145.0 (/ (* 1750.0 100.0 100.0) (* 127.0 R))) 0.0))
        (setq elName (if (> R 1e-3) "Curve/Trans (10m)" "Straight (50m)"))
        (if fpS
          (write-line
            (strcat (ram:csv-quote (ram:fmt-chainage-eq sta 3)) ","
                    (if pt (rtos (nth 0 pt) 2 3) "0") ","
                    (if pt (rtos (nth 1 pt) 2 3) "0") ","
                    (if pt (rtos (nth 2 pt) 2 4) "0") ","
                    (rtos (if gl gl 0.0) 2 3) ","
                    (rtos (if rl rl 0.0) 2 3) ","
                    (rtos cantMm 2 1) ","
                    (if (> R 1e-3) (rtos R 2 2) "INF") ","
                    (ram:csv-quote elName) ","
                    (rtos v10 2 2))
            fpS
          )
        )
        (if (and fpV (> R 1e-3))
          (write-line
            (strcat (ram:csv-quote (ram:fmt-chainage-eq sta 3)) ","
                    (rtos sta 2 3) ","
                    (rtos R 2 2) ","
                    (rtos v10 2 2) ","
                    (rtos v20 2 2) ","
                    (if (< R 500.0) "Tol ±5/±10mm" "Tol ±3/±5mm"))
            fpV
          )
        )
        ;; BR Ch. 10.1.3 staking interval: 10 m on curves/transitions, 50 m on straights
        (setq step (if (> R 1e-3) (ram:br-std 'stakeCurveM 10.0) (ram:br-std 'stakeStraightM 50.0)))
        (setq sta (+ sta step))
        (setq rowCnt (1+ rowCnt))
      )
      (if fpV (close fpV))
      (if fpS (close fpS))
      (princ (strcat "\n[RAM] Exported " (itoa rowCnt) " stakeout rows -> " sCsv " & " vCsv))
      T
    )
  )
)

;; ===========================================================================
;; 4. RAMGIBR - Form E-1606 Handover Summary & Table 11.1 Track Geometry Reg.
;; ===========================================================================
(defun ram:br-export-gibr-pack ( / bounds sMin sMax gPath rPath fpG fpR elems circs
                                   cNum el R ls1 ls2 lc caMm vSafe joinType pvis i p1 p2 gPct
                                   structs st sta step )
  (setq bounds (ram:br-align-bounds))
  (if (not bounds)
    (princ "\n[RAM] No alignment found. Run RAMHA or RAMDEMO first.")
    (progn
      (setq sMin (car bounds) sMax (cadr bounds))
      (setq gPath (ram:br-out-file "GIBR_Form_E1606_Summary.csv"))
      (setq rPath (ram:br-out-file "Track_Geometry_Register_T11_1.csv"))

      (setq fpG (open gPath "w"))
      (if fpG
        (progn
          (write-line "Section,Item,Value,Notes" fpG)
          (write-line (strcat "HEADER,Project," (ram:csv-quote (ram:safe-str (ram:get 'project 'name))) ",Form E-1606 Technical Summary") fpG)
          (write-line (strcat "HEADER,Gauge Mode," (ram:csv-quote (ram:safe-str (ram:get 'project 'gaugeMode))) ",BRWWM / BRLWRM 2013") fpG)
          (write-line (strcat "HEADER,Start Station," (ram:csv-quote (ram:fmt-chainage-eq sMin 3)) ",m") fpG)
          (write-line (strcat "HEADER,End Station," (ram:csv-quote (ram:fmt-chainage-eq sMax 3)) ",m") fpG)
          (write-line (strcat "HEADER,Total Length," (rtos (- sMax sMin) 2 2) ",m") fpG)
          (write-line (strcat "HEADER,Design Speed," (rtos (ram:get 'project 'designSpeed) 2 1) ",km/h") fpG)
          (write-line (strcat "HEADER,Thermal Force (60E1 dT=25C)," (rtos (ram:br-lwr-thermal-kn 25.0 7670.0) 2 1) ",kN (Eq. 6.1)") fpG)

          (setq elems (ram:get 'halign 'elements))
          (setq circs (vl-remove-if-not '(lambda (e) (= (cdr (assoc 'type e)) "Circular")) elems))
          (setq cNum 1)
          (foreach el circs
            (setq R (float (cdr (assoc 'radius el))))
            (setq ls1 (if (cdr (assoc 'lsIn el)) (float (cdr (assoc 'lsIn el))) 0.0))
            (setq ls2 (if (cdr (assoc 'lsOut el)) (float (cdr (assoc 'lsOut el))) 0.0))
            (setq lc (float (cdr (assoc 'length el))))
            (setq caMm (if (ram:is-dual-gauge-p (ram:safe-str (ram:get 'project 'gaugeMode))) 145.0 165.0))
            (setq vSafe (ram:br-safe-speed R caMm 75.0 "BG"))
            (setq joinType (ram:br-rail-join-type R))
            (write-line
              (strcat "CURVE,C-" (itoa cNum) ","
                      (ram:csv-quote (strcat "R=" (rtos R 2 1) "m Lc=" (rtos lc 2 1) " Ls=" (rtos ls1 2 0) "/" (rtos ls2 2 0) "m")) ","
                      (ram:csv-quote (strcat joinType " | SafeV=" (rtos vSafe 2 0) " km/h")))
              fpG
            )
            (setq cNum (1+ cNum))
          )

          (setq pvis (ram:get 'valign 'pvis))
          (if (>= (length pvis) 2)
            (progn
              (setq i 0)
              (while (< i (1- (length pvis)))
                (setq p1 (nth i pvis) p2 (nth (1+ i) pvis))
                (if (> (abs (- (nth 0 p2) (nth 0 p1))) 0.1)
                  (progn
                    (setq gPct (* 100.0 (/ (- (nth 1 p2) (nth 1 p1)) (- (nth 0 p2) (nth 0 p1)))))
                    (write-line
                      (strcat "GRADIENT,G-" (itoa (1+ i)) ","
                              (ram:csv-quote (strcat (ram:fmt-chainage-eq (nth 0 p1) 1) " to " (ram:fmt-chainage-eq (nth 0 p2) 1))) ","
                              (ram:csv-quote (strcat (rtos gPct 2 3) "%")))
                      fpG
                    )
                  )
                )
                (setq i (1+ i))
              )
            )
          )

          (setq structs (ram:get 'structures 'list))
          (foreach st structs
            (write-line
              (strcat "STRUCTURE," (ram:csv-quote (nth 0 st)) ","
                      (ram:csv-quote (strcat (nth 1 st) " @ " (ram:fmt-chainage-eq (nth 2 st) 1))) ","
                      (ram:csv-quote (strcat "Span=" (rtos (nth 3 st) 2 1) "m Inv=" (rtos (nth 4 st) 2 2) "m")))
              fpG
            )
          )
          (close fpG)
        )
      )

      ;; Table 11.1 Track Geometry Register template
      (setq fpR (open rPath "w"))
      (if fpR
        (progn
          (write-line "Station,Design_R_m,Design_Cant_mm,Constr_Align_Tol,Op_Align_Tol,Constr_Gauge_Tol,Op_Gauge_Tol,Constr_Cant_Tol,Op_Cant_Tol,Constr_Twist3m,Op_Twist3m,Meas_Gauge,Meas_Cant,Meas_Twist,Status,Remarks" fpR)
          (setq sta sMin step 100.0)
          (while (<= sta (+ sMax 1e-4))
            (setq R (ram:br-radius-at-sta sta))
            (setq caMm (if (> R 1e-3) (min 145.0 (/ (* 1750.0 100.0 100.0) (* 127.0 R))) 0.0))
            (write-line
              (strcat (ram:csv-quote (ram:fmt-chainage-eq sta 1)) ","
                      (if (> R 1e-3) (rtos R 2 1) "INF") ","
                      (rtos caMm 2 0) ","
                      "±5 mm,±8 mm,+2/-1 mm,+3/-2 mm,±2 mm,±4 mm,±1 mm/m,±2 mm/m,,,,,")
              fpR
            )
            (setq sta (+ sta step))
          )
          (close fpR)
        )
      )
      (princ (strcat "\n[RAM] Exported GIBR Form E-1606 & Table 11.1 register:\n  - " gPath "\n  - " rPath))
      T
    )
  )
)

;; ===========================================================================
;; 5. RAMCORR3D - True 3D Corridor Polylines (Left/Right Rail + Formation Edges)
;; ===========================================================================
(defun ram:br-draw-3d-corridor ( / bounds sMin sMax sta step gMode halfGauge formW
                                   pt azRad nx ny dlZ cantM ptsLR ptsRR ptsLF ptsRF R )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-CORR-3D")
  (setq bounds (ram:br-align-bounds))
  (if (not bounds)
    (princ "\n[RAM] No alignment found. Run RAMHA or RAMDEMO first.")
    (progn
      (setq sMin (car bounds) sMax (cadr bounds))
      (setq gMode (ram:safe-str (ram:get 'project 'gaugeMode)))
      (setq halfGauge (if (= (strcase gMode) "MG") 0.500 0.838))
      (setq formW (if (ram:get 'project 'formationWidth) (float (ram:get 'project 'formationWidth)) 6.85))
      (setq ptsLR '() ptsRR '() ptsLF '() ptsRF '())
      (setq sta sMin step 10.0)
      (while (<= sta (+ sMax 1e-4))
        (setq pt (ram:ha-point-at-sta sta))
        (if pt
          (progn
            (setq azRad (ram:deg->rad (nth 2 pt)))
            (setq nx (- (sin azRad)) ny (cos azRad))
            (setq dlZ (ram:br-design-elev sta))
            (setq R (ram:br-radius-at-sta sta))
            (setq cantM (if (> R 1e-3) (/ (min 145.0 (/ (* 1750.0 100.0 100.0) (* 127.0 R))) 1000.0) 0.0))
            (setq ptsLF (cons (list (+ (nth 0 pt) (* nx (* 0.5 formW))) (+ (nth 1 pt) (* ny (* 0.5 formW))) dlZ) ptsLF))
            (setq ptsRF (cons (list (- (nth 0 pt) (* nx (* 0.5 formW))) (- (nth 1 pt) (* ny (* 0.5 formW))) dlZ) ptsRF))
            (setq ptsLR (cons (list (+ (nth 0 pt) (* nx halfGauge)) (+ (nth 1 pt) (* ny halfGauge)) (+ dlZ 0.65 cantM)) ptsLR))
            (setq ptsRR (cons (list (- (nth 0 pt) (* nx halfGauge)) (- (nth 1 pt) (* ny halfGauge)) (+ dlZ 0.65)) ptsRR))
          )
        )
        (setq sta (+ sta step))
      )
      (ram:draw-3dpoly (reverse ptsLR) "RAM-CORR-3D")
      (ram:draw-3dpoly (reverse ptsRR) "RAM-CORR-3D")
      (ram:draw-3dpoly (reverse ptsLF) "RAM-CORR-3D")
      (ram:draw-3dpoly (reverse ptsRF) "RAM-CORR-3D")
      (princ (strcat "\n[RAM] Generated 4 true 3D Corridor polylines (L/R Rail & Formation) with " (itoa (length ptsLR)) " vertices each."))
      T
    )
  )
)

;; ===========================================================================
;; 6. RAMDRAIN - Side-Drain 1:500 Slope & Sub-Ballast / Blanket Check
;; ===========================================================================
(defun ram:br-drainage-check ( / pvis i p1 p2 dS dZ slopePct flatCnt bounds sMin sMax
                                 totLen formW subBalVol blanketVol structs st dlZ )
  (setq bounds (ram:br-align-bounds))
  (setq pvis (ram:get 'valign 'pvis))
  (setq flatCnt 0)
  (princ "\n=== BR DRAINAGE & SUB-GRADE CHECK (1:500 TARGET) ===")
  (if (>= (length pvis) 2)
    (progn
      (setq i 0)
      (while (< i (1- (length pvis)))
        (setq p1 (nth i pvis) p2 (nth (1+ i) pvis))
        (setq dS (- (nth 0 p2) (nth 0 p1)))
        (setq dZ (- (nth 1 p2) (nth 1 p1)))
        (if (> (abs dS) 0.1)
          (progn
            (setq slopePct (* 100.0 (abs (/ dZ dS))))
            (if (< slopePct 0.20)
              (progn
                (setq flatCnt (1+ flatCnt))
                (princ (strcat "\n[WARN] Flat Grade " (ram:fmt-chainage-eq (nth 0 p1) 0) " - "
                               (ram:fmt-chainage-eq (nth 0 p2) 0) ": " (rtos slopePct 2 3)
                               "% < 0.20% (1:500 side-drain target). Provide ditch fall / cross-drain."))
              )
              (princ (strcat "\n[OK] Grade " (ram:fmt-chainage-eq (nth 0 p1) 0) " - "
                             (ram:fmt-chainage-eq (nth 0 p2) 0) ": " (rtos slopePct 2 3) "% >= 0.20%."))
            )
          )
        )
        (setq i (1+ i))
      )
    )
    (princ "\n[INFO] Add >= 2 vertical PVIs (RAMVA) for longitudinal drainage slope check.")
  )
  ;; Culvert invert clearance check
  (setq structs (ram:get 'structures 'list))
  (foreach st structs
    (if (= (nth 1 st) "Culvert")
      (progn
        (setq dlZ (ram:br-design-elev (nth 2 st)))
        (if (and (> (nth 4 st) 0.0) (> (- dlZ (nth 4 st)) -999.0))
          (if (< (- dlZ (nth 4 st)) 1.5)
            (princ (strcat "\n[WARN] Culvert " (nth 0 st) " clearance " (rtos (- dlZ (nth 4 st)) 2 2) "m < 1.5m cover below formation."))
            (princ (strcat "\n[OK] Culvert " (nth 0 st) " cover " (rtos (- dlZ (nth 4 st)) 2 2) "m >= 1.5m."))
          )
        )
      )
    )
  )
  (if bounds
    (progn
      (setq totLen (- (cadr bounds) (car bounds)))
      (setq formW (if (ram:get 'project 'formationWidth) (float (ram:get 'project 'formationWidth)) 6.85))
      (setq subBalVol (* totLen formW 0.45)) ;; Ch. 10.3.4 example sub-ballast thickness 450 mm
      (setq blanketVol (* totLen (+ formW 1.2) 0.30))
      (princ (strcat "\n[BOQ EST] Sub-Ballast (450mm): " (rtos subBalVol 2 1) " m3 | Blanket/Sand (300mm): " (rtos blanketVol 2 1) " m3"))
    )
  )
  (princ (strcat "\n=== DRAINAGE CHECK COMPLETE (" (itoa flatCnt) " flat zone(s)) ==="))
  T
)

;; ===========================================================================
;; 7. RAMNOTES - Bilingual English / Bengali Standard Drawing Notes Box
;; ===========================================================================
(defun ram:br-draw-notes ( / pt x0 y0 ht rowH lines i )
  (setq pt (getpoint "\nPick top-left corner for Standard Railway Notes / Legend Box: "))
  (if pt
    (progn
      (ram:ensure-layer "RAM-TBL-TEXT" 2 "CONTINUOUS" 13)
      (ram:ensure-layer "RAM-TBL-GRID" 7 "CONTINUOUS" 18)
      (setq x0 (car pt) y0 (cadr pt) ht (ram:text-ht 1.7) rowH (* ht 1.9))
      (setq lines
        '(
          "STANDARD RAILWAY ALIGNMENT NOTES (BRWWM / BRLWRM 2013)"
          "1. All dimensions in metres; elevations in m PWD / project datum; cant in mm."
          "2. Standard rail: 60E1 (EN 13674-1), 7670 mm2, 60.21 kg/m; PSC sleepers 600mm c/c."
          "3. Dual-Gauge BG max cant capped at 145 mm (equiv MG ~89 mm <= 90 mm)."
          "4. LWR prohibited where R < 880 m; SWR: 440-880 m; Fish-plated < 440 m."
          "5. No rail joint within level crossing or 6 m on either side."
          "6. Guard rail required on bridges >= 12.2 m span; ballast cushion >= 300 mm."
          "7. Note: Typical book values — project contract & latest BR circulars govern."
          "8. Caution (BN): সাবধান! রেল লাইনের কাছাকাছি কাজ করার সময় অনুমোদন ও নিরাপত্তা বিধি মানুন।"
        )
      )
      (ram:draw-lwpoly
        (list (list x0 y0 0.0)
              (list (+ x0 (* ht 62.0)) y0 0.0)
              (list (+ x0 (* ht 62.0)) (- y0 (* rowH (+ 1 (length lines)))) 0.0)
              (list x0 (- y0 (* rowH (+ 1 (length lines)))) 0.0))
        "RAM-TBL-GRID" T
      )
      (setq i 0)
      (foreach ln lines
        (ram:draw-text (list (+ x0 (* ht 1.2)) (- y0 (* (+ i 1.0) rowH)) 0.0)
                       ln (if (= i 0) (* 1.1 ht) ht) "RAM-TBL-TEXT" 0.0 0 0)
        (setq i (1+ i))
      )
      (princ "\n[RAM] Placed bilingual Standard Railway Notes Box.")
      T
    )
    nil
  )
)

;; ===========================================================================
;; 8. RAMTEST - In-CAD Automated Smoke Test
;; ===========================================================================
(defun ram:br-run-smoke-test ( / passCnt failCnt check )
  (setq passCnt 0 failCnt 0)
  (setq check
    (lambda (name ok)
      (if ok
        (progn (setq passCnt (1+ passCnt)) (princ (strcat "\n  [PASS] " name)))
        (progn (setq failCnt (1+ failCnt)) (princ (strcat "\n  [FAIL] " name)))
      )
    )
  )
  (princ "\n=== ALIGNMENT MASTER v1.0 IN-CAD SMOKE TEST ===")
  (apply check (list "State *RAM:DATA* initialized" (not (null *RAM:DATA*))))
  (apply check (list "Layer creation helper" (ram:create-project-layers)))
  (apply check (list "BR Eq.4.4 Ls(145,75,118) == 140m" (= (ram:br-recommended-ls 145.0 75.0 118.0) 140.0)))
  (apply check (list "BR Eq.4.2 SafeSpeed BG(880,145,75) > 117" (> (ram:br-safe-speed 880.0 145.0 75.0 "BG") 117.0)))
  (apply check (list "BR Eq.6.1 Thermal 60E1 dT=25 ~ 464kN" (and (> (ram:br-lwr-thermal-kn 25.0 7670.0) 460.0) (< (ram:br-lwr-thermal-kn 25.0 7670.0) 470.0))))
  (apply check (list "BR Eq.6.4 Destress 500m dT=6 ~ 34.6mm" (and (> (ram:br-lwr-destress-ext 500.0 36.0 30.0) 34.0) (< (ram:br-lwr-destress-ext 500.0 36.0 30.0) 35.5))))
  (apply check (list "BR DG MG Cant (145 -> ~89mm)" (and (> (ram:br-dg-mg-cant 145.0) 88.0) (< (ram:br-dg-mg-cant 145.0) 90.0))))
  (apply check (list "BR Versine 10m R=500m == 25mm" (< (abs (- (ram:br-versine-mm 10.0 500.0) 25.0)) 0.01)))
  (apply check (list "BR Rail Join Types" (and (= (ram:br-rail-join-type 1000.0) "LWR")
                                              (= (ram:br-rail-join-type 600.0) "SWR")
                                              (= (ram:br-rail-join-type 300.0) "Fish-Plated"))))
  (princ (strcat "\n=== RESULT: " (itoa passCnt) " PASS / " (itoa failCnt) " FAIL ==="))
  (= failCnt 0)
)

;; Direct AutoCAD Commands
(defun c:RAMLWR     () (ram:with-undo 'ram:br-draw-lwr-plan) (princ))
(defun c:RAMSIGNS   () (ram:with-undo 'ram:br-draw-track-signs) (princ))
(defun c:RAMVERSINE () (ram:br-export-versine-stakeout) (princ))
(defun c:RAMGIBR    () (ram:br-export-gibr-pack) (princ))
(defun c:RAMCORR3D  () (ram:with-undo 'ram:br-draw-3d-corridor) (princ))
(defun c:RAMDRAIN   () (ram:br-drainage-check) (princ))
(defun c:RAMNOTES   () (ram:with-undo 'ram:br-draw-notes) (princ))
(defun c:RAMTEST    () (ram:br-run-smoke-test) (princ))

(princ)
