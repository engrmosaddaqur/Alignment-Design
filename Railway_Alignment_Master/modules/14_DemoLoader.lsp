;;; ===========================================================================
;;; 14_DemoLoader.lsp - One-Click Sample Project Loader (RAMDEMO) v1.0
;;; Loads a realistic ~1.5 km Dual Gauge corridor with 25 survey points,
;;; TIN surface, 4 PIs with asymmetric cubic parabola transitions, 3 PVIs,
;;; and 3 sample structures (Bridge, Culvert, Turnout), then rebuilds all.
;;; ===========================================================================

(defun ram:load-demo-project ( / demoPts demoPis demoPvis demoStructs )
  (setq *RAM:DATA* (ram:default-state))
  (ram:set 'project 'name "RAM Demo Corridor (BG / MG Dual Gauge)")
  (ram:set 'project 'sectionName "Demo Section 0+000 - 1+400")
  (ram:set 'project 'startStation 0.0)
  (ram:set 'project 'endStation 1400.0)
  (ram:set 'project 'gaugeMode "Dual Gauge")
  (ram:set 'project 'designSpeed 120.0)
  (ram:set 'project 'plotScale 1000.0)
  (ram:set 'project 'originLat 23.8103)
  (ram:set 'project 'originLon 90.4125)
  (ram:set 'halign 'name "Demo Main Line")
  (ram:set 'halign 'startChainage 0.0)
  (ram:set 'halign 'designSpeed 120.0)
  (ram:set 'profile 'insertPt '(0.0 -180.0 0.0))

  ;; 25 corridor survey points (P E N Z D) covering ~1.5 km x 160m swath
  (setq demoPts
    '(
      ("1"  1000.0  2000.0 10.20 "GL")
      ("2"  1000.0  2080.0 10.60 "GL")
      ("3"  1000.0  2160.0 10.40 "GL")
      ("4"  1250.0  2000.0 11.00 "GL")
      ("5"  1250.0  2080.0 11.40 "GL")
      ("6"  1250.0  2160.0 11.10 "GL")
      ("7"  1450.0  2020.0 12.10 "GL")
      ("8"  1450.0  2100.0 12.50 "GL")
      ("9"  1450.0  2180.0 12.20 "GL")
      ("10" 1650.0  2080.0 12.80 "BR1")
      ("11" 1650.0  2160.0 13.00 "GL")
      ("12" 1650.0  2240.0 12.60 "GL")
      ("13" 1850.0  2120.0 11.90 "GL")
      ("14" 1850.0  2200.0 12.10 "GL")
      ("15" 1850.0  2280.0 11.70 "GL")
      ("16" 2050.0  2140.0 11.20 "CULV1")
      ("17" 2050.0  2220.0 11.50 "GL")
      ("18" 2050.0  2300.0 11.10 "GL")
      ("19" 2250.0  2140.0 10.90 "GL")
      ("20" 2250.0  2220.0 11.20 "GL")
      ("21" 2250.0  2300.0 10.80 "GL")
      ("22" 2450.0  2140.0 10.50 "GL")
      ("23" 2450.0  2220.0 10.80 "GL")
      ("24" 2450.0  2300.0 10.40 "GL")
      ("25" 1420.0  2100.0 12.45 "TO1")
    )
  )
  (ram:set 'points 'list demoPts)

  ;; 4 Horizontal Alignment PIs with asymmetric Cubic Parabola transitions
  ;; (id E N R LsIn LsOut transType)
  (setq demoPis
    '(
      ("PI-1" 1000.0 2080.0 0.0   0.0  0.0  "Cubic Parabola")
      ("PI-2" 1480.0 2080.0 900.0 80.0 100.0 "Cubic Parabola")
      ("PI-3" 1960.0 2220.0 850.0 90.0 80.0  "Cubic Parabola")
      ("PI-4" 2450.0 2220.0 0.0   0.0  0.0  "Cubic Parabola")
    )
  )
  (ram:set 'halign 'pis demoPis)

  ;; 3 Vertical Alignment PVIs (id sta elev L)
  (setq demoPvis
    '(
      ("PVI-1"    0.0 11.20   0.0)
      ("PVI-2"  650.0 14.20 180.0)
      ("PVI-3" 1400.0 11.40   0.0)
    )
  )
  (ram:set 'valign 'pvis demoPvis)

  ;; 3 Sample Structures (id type sta span invertElev skewDeg remarks)
  (setq demoStructs
    '(
      ("BR-01"   "Bridge"  660.0 24.0 10.80 0.0 "Demo Major Bridge")
      ("CULV-01" "Culvert" 1050.0 3.0  9.90 5.0 "Demo Box Culvert")
      ("TO-01"   "Turnout" 120.0  0.0  0.00 0.0 "Demo 1-in-12 Turnout")
    )
  )
  (ram:set 'structures 'list demoStructs)

  (ram:create-project-layers)
  (ram:rebuild-all)
  (if (fboundp 'ram:str-draw-on-plan) (ram:with-undo 'ram:str-draw-on-plan))
  (ram:print-validation-report)
  (princ "\n[RAM] Demo project loaded & built! Try RAM, RAMXSEC, RAMMASS, RAMTBL, RAMLANDXML, or RAMKML.\n")
  T
)

(defun c:RAMDEMO ( / )
  (ram:load-demo-project)
  (princ)
)

(princ)
