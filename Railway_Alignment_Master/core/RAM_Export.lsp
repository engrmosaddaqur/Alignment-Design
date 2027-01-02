;;; ===========================================================================
;;; RAM_Export.lsp - CSV & Native 21-Sheet Excel SpreadsheetML Exporter (v1.0)
;;; Sheets 01-16: Core Alignment, Survey, Cant, Profile, Cut/Fill, XSec, Volumes
;;; Sheets 17-21: Structures, Mass-Haul, Curve Data Table, Materials BOQ, Assemblies
;;; Includes Left/Right formation & ROW pegging offsets inside 07_Setting_Out.
;;; ===========================================================================

(defun ram:replace-all (oldSub newSub s / pos out olen )
  (setq out (ram:safe-str s) olen (strlen oldSub))
  (if (= olen 0)
    out
    (progn
      (setq pos 0)
      (while (setq pos (vl-string-search oldSub out pos))
        (setq out (strcat (substr out 1 pos) newSub (substr out (+ pos olen 1))))
        (setq pos (+ pos (strlen newSub)))
      )
      out
    )
  )
)

(defun ram:xml-escape (s / out )
  (setq out (ram:safe-str s))
  (setq out (ram:replace-all "&"  "&amp;"  out))
  (setq out (ram:replace-all "<"  "&lt;"   out))
  (setq out (ram:replace-all ">"  "&gt;"   out))
  (setq out (ram:replace-all "\"" "&quot;" out))
  out
)

(defun ram:xml-write-sheet (fp sheetName headers rows / )
  (write-line (strcat " <Worksheet ss:Name=\"" (ram:xml-escape sheetName) "\">") fp)
  (write-line "  <Table>" fp)
  (write-line "   <Row>" fp)
  (foreach h headers
    (write-line (strcat "    <Cell><Data ss:Type=\"String\">" (ram:xml-escape h) "</Data></Cell>") fp)
  )
  (write-line "   </Row>" fp)
  (foreach row rows
    (write-line "   <Row>" fp)
    (foreach cell row
      (if (numberp cell)
        (write-line (strcat "    <Cell><Data ss:Type=\"Number\">" (rtos cell 2 6) "</Data></Cell>") fp)
        (write-line (strcat "    <Cell><Data ss:Type=\"String\">" (ram:xml-escape cell) "</Data></Cell>") fp)
      )
    )
    (write-line "   </Row>" fp)
  )
  (write-line "  </Table>" fp)
  (write-line " </Worksheet>" fp)
)

(defun ram:export-excel-18sheets (outPath / fp pts grps elems cantRecs samples vcurves validRows xsecs vols structs
                                            halfF rowOff bgOff mgOff circs keys cNum cRows kMatch kRow kCode
                                            piId R degC ls1 lc ls2 mats asms )
  (setq fp (open outPath "w"))
  (if (not fp)
    (progn (alert (strcat "Cannot write Excel file:\n" outPath)) nil)
    (progn
      (setq halfF  (/ (ram:get 'project 'formationWidth) 2.0))
      (setq rowOff (ram:get 'project 'rowOffset))
      (setq bgOff  (ram:get 'project 'bgRailOffset))
      (setq mgOff  (ram:get 'project 'mgRailOffset))

      (write-line "<?xml version=\"1.0\"?>" fp)
      (write-line "<?mso-application progid=\"Excel.Sheet\"?>" fp)
      (write-line "<Workbook xmlns=\"urn:schemas-microsoft-com:office:spreadsheet\"" fp)
      (write-line " xmlns:ss=\"urn:schemas-microsoft-com:office:spreadsheet\">" fp)

      ;; 01 Project Info
      (ram:xml-write-sheet fp "01_Project_Info" '("Parameter" "Value")
        (list
          (list "Project Name"     (ram:get 'project 'name))
          (list "Section Name"     (ram:get 'project 'sectionName))
          (list "Alignment Name"   (ram:get 'project 'alignName))
          (list "Version"          *RAM:VERSION*)
          (list "Plot Scale"       (strcat "1:" (rtos (ram:get 'project 'plotScale) 2 0)))
          (list "Station Format"   (ram:get 'project 'stationFormat))
          (list "Gauge Mode"       (ram:get 'project 'gaugeMode))
          (list "Design Speed"     (ram:get 'project 'designSpeed))
          (list "Formation Width"  (ram:get 'project 'formationWidth))
          (list "BG Rail Offset"   bgOff)
          (list "MG Rail Offset"   mgOff)
          (list "ROW Offset (m)"   rowOff)
          (list "Cut Factor"       (ram:get 'project 'cutFactor))
          (list "Fill Factor"      (ram:get 'project 'fillFactor))
          (list "Ruling Grad 1:N"  (ram:get 'project 'rulingGradDen))
          (list "Min Vertical K"   (ram:get 'project 'minVerticalK))
          (list "Min Rev Str (m)"  (ram:get 'project 'minReverseStraight))
          (list "Track-2 Space (m)" (ram:get 'project 'doubleTrackSpacing))
          (list "Vol Method"       (ram:get 'project 'volMethod))
          (list "Drawn By"         (ram:get 'project 'drawnBy))
          (list "Checked By"       (ram:get 'project 'checkedBy))
          (list "Approved Date"    (ram:get 'project 'approvedDate))
          (list "Origin Lat"       (ram:get 'project 'originLat))
          (list "Origin Lon"       (ram:get 'project 'originLon))
          (list "UTM Zone"         (ram:get 'project 'utmZone))
          (list "Developer"        *RAM:DEVELOPER*)
        )
      )

      ;; 02 Survey Points
      (setq pts (ram:get 'points 'list))
      (ram:xml-write-sheet fp "02_Survey_Points" '("P" "E" "N" "Z" "D") pts)

      ;; 03 Point Groups
      (setq grps (ram:get 'groups 'list))
      (ram:xml-write-sheet fp "03_Point_Groups" '("Group Name" "Desc Filter" "Pt Filter" "Min Elev" "Max Elev")
        (mapcar '(lambda (g) (list (nth 0 g) (nth 1 g) (nth 2 g) (ram:safe-str (nth 3 g)) (ram:safe-str (nth 4 g)))) grps)
      )

      ;; 04 Surface Stats
      (ram:xml-write-sheet fp "04_Surface_Stats" '("Metric" "Value")
        (list
          (list "Surface Name" (ram:get 'surface 'name))
          (list "Triangle Count" (length (ram:get 'surface 'triangles)))
          (list "Breaklines" (length (ram:get 'surface 'breaklines)))
          (list "Major Interval (m)" (ram:get 'surface 'majorInt))
          (list "Minor Interval (m)" (ram:get 'surface 'minorInt))
          (list "Max Triangle Length (m)" (ram:get 'surface 'maxTriLen))
        )
      )

      ;; 05 Horizontal Alignment
      (setq elems (ram:get 'halign 'elements))
      (ram:xml-write-sheet fp "05_Horiz_Alignment"
        '("ID" "Element" "Start Sta" "End Sta" "Length (m)" "Radius (m)" "Direction" "Transition")
        (mapcar '(lambda (e)
          (list (cdr (assoc 'id e)) (cdr (assoc 'type e))
                (ram:fmt-chainage-eq (cdr (assoc 'startSta e)) 3)
                (ram:fmt-chainage-eq (cdr (assoc 'endSta e)) 3)
                (cdr (assoc 'length e))
                (if (cdr (assoc 'radius e)) (cdr (assoc 'radius e)) 0.0)
                (ram:safe-str (cdr (assoc 'dir e))) (ram:safe-str (cdr (assoc 'trans e))))
        ) elems)
      )

      ;; 06 Curve Geometry
      (ram:xml-write-sheet fp "06_Curve_Geometry"
        '("PI ID" "Station Type" "Chainage" "Easting" "Northing")
        (mapcar '(lambda (k)
          (list (cdr (assoc 'piId k)) (cdr (assoc 'code k))
                (ram:fmt-chainage-eq (cdr (assoc 'sta k)) 3)
                (cdr (assoc 'E k)) (cdr (assoc 'N k)))
        ) (ram:get 'halign 'keyStations))
      )

      ;; 07 Setting-out & Left/Right Offset Pegging Schedule (with full ROW E/N)
      (ram:xml-write-sheet fp "07_Setting_Out"
        '("Chainage" "CL Easting" "CL Northing" "Azimuth (deg)" "L-Form E" "L-Form N" "R-Form E" "R-Form N" "L-ROW E" "L-ROW N" "R-ROW E" "R-ROW N")
        (mapcar '(lambda (s / a nx ny e n )
          (setq a (ram:deg->rad (cdr (assoc 'az s))))
          (setq nx (- (sin a)) ny (cos a))
          (setq e (cdr (assoc 'E s)) n (cdr (assoc 'N s)))
          (list (ram:fmt-chainage-eq (cdr (assoc 'sta s)) 3)
                e n (cdr (assoc 'az s))
                (+ e (* nx halfF)) (+ n (* ny halfF))
                (- e (* nx halfF)) (- n (* ny halfF))
                (+ e (* nx rowOff)) (+ n (* ny rowOff))
                (- e (* nx rowOff)) (- n (* ny rowOff)))
        ) (ram:get 'chainage 'stations))
      )

      ;; 08 Chainage
      (ram:xml-write-sheet fp "08_Chainage"
        '("Chainage" "Station (m)" "Element Type" "Note")
        (mapcar '(lambda (s)
          (list (ram:fmt-chainage-eq (cdr (assoc 'sta s)) 3)
                (cdr (assoc 'sta s)) (ram:safe-str (cdr (assoc 'elType s))) (ram:safe-str (cdr (assoc 'note s))))
        ) (ram:get 'chainage 'stations))
      )

      ;; 09 Cant Calculation (+ Gauge Widening & Vmax)
      (setq cantRecs (ram:get 'cant 'records))
      (ram:xml-write-sheet fp "09_Cant_Calc"
        '("Chainage" "Gauge" "Radius (m)" "Speed (km/h)" "Vmax (km/h)" "Ce (mm)" "Ca (mm)" "Cd (mm)" "Cx (mm)" "Widening (mm)" "Grad (1:N)" "Status")
        (mapcar '(lambda (c / gEff maxCd vMax )
          (setq gEff  (if (= (cdr (assoc 'gauge c)) "MG") (ram:get 'cant 'mgEffGauge) (ram:get 'cant 'bgEffGauge)))
          (setq maxCd (if (= (cdr (assoc 'gauge c)) "MG") (ram:get 'cant 'mgMaxCd) (ram:get 'cant 'bgMaxCd)))
          (setq vMax  (ram:calc-vmax-kmh gEff (cdr (assoc 'radius c)) (cdr (assoc 'Ca c)) maxCd))
          (list (ram:fmt-chainage-eq (cdr (assoc 'chainage c)) 3) (cdr (assoc 'gauge c))
                (cdr (assoc 'radius c)) (cdr (assoc 'speed c)) vMax
                (cdr (assoc 'Ce c)) (cdr (assoc 'Ca c)) (cdr (assoc 'Cd c)) (cdr (assoc 'Cx c))
                (if (cdr (assoc 'widening c)) (cdr (assoc 'widening c)) 0.0)
                (ram:fmt-slope-ratio (cdr (assoc 'gradDen c))) (cdr (assoc 'status c)))
        ) cantRecs)
      )

      ;; 10 Ground Profile
      (setq samples (ram:get 'profile 'samples))
      (ram:xml-write-sheet fp "10_Ground_Profile"
        '("Chainage" "Ground Level (m)")
        (mapcar '(lambda (s) (list (ram:fmt-chainage-eq (nth 0 s) 3) (nth 1 s))) samples)
      )

      ;; 11 Design Profile (+ BG/MG Rail Levels)
      (ram:xml-write-sheet fp "11_Design_Profile"
        '("Chainage" "Ground Z" "Formation Z" "BG Rail Z" "MG Rail Z" "Grad (%)" "VCurve" "Structure")
        (mapcar '(lambda (s)
          (list (ram:fmt-chainage-eq (nth 0 s) 3) (nth 1 s) (nth 2 s)
                (+ (nth 2 s) bgOff) (+ (nth 2 s) mgOff)
                (nth 5 s) (ram:safe-str (nth 9 s)) (ram:safe-str (nth 10 s)))
        ) samples)
      )

      ;; 12 Vertical Alignment
      (setq vcurves (ram:get 'valign 'curves))
      (ram:xml-write-sheet fp "12_Vertical_Align"
        '("PVI ID" "Chainage" "Elevation" "Curve Len (m)" "g1 (%)" "g2 (%)" "A (%)" "K Value" "Type" "BVC" "EVC")
        (mapcar '(lambda (v)
          (list (cdr (assoc 'id v)) (ram:fmt-chainage-eq (cdr (assoc 'sta v)) 3)
                (cdr (assoc 'elev v)) (cdr (assoc 'L v))
                (* 100.0 (cdr (assoc 'g1 v))) (* 100.0 (cdr (assoc 'g2 v)))
                (* 100.0 (cdr (assoc 'A v))) (cdr (assoc 'K v)) (cdr (assoc 'type v))
                (ram:fmt-chainage-eq (cdr (assoc 'bvc v)) 3) (ram:fmt-chainage-eq (cdr (assoc 'evc v)) 3))
        ) vcurves)
      )

      ;; 13 Cut & Fill Centerline
      (ram:xml-write-sheet fp "13_Cut_and_Fill"
        '("Chainage" "Ground Z" "Formation Z" "Cut Depth (m)" "Fill Height (m)")
        (mapcar '(lambda (s) (list (ram:fmt-chainage-eq (nth 0 s) 3) (nth 1 s) (nth 2 s) (nth 3 s) (nth 4 s))) samples)
      )

      ;; 14 Validation
      (setq validRows (ram:run-validation))
      (ram:xml-write-sheet fp "14_Validation" '("Severity" "Module" "Message") validRows)

      ;; 15 Cross-Section Areas + Interpolated Daylight Catch Points
      (setq xsecs (ram:get 'xsec 'sections))
      (ram:xml-write-sheet fp "15_Cross_Sections"
        '("Chainage" "Ground Z" "Formation Z" "Cut Area (m2)" "Fill Area (m2)" "L-Catch (m)" "L-Catch Z" "R-Catch (m)" "R-Catch Z")
        (mapcar '(lambda (x)
          (list (ram:fmt-chainage-eq (nth 0 x) 3) (nth 1 x) (nth 2 x) (nth 3 x) (nth 4 x)
                (nth 5 x) (if (>= (length x) 10) (nth 8 x) (nth 1 x))
                (nth 6 x) (if (>= (length x) 10) (nth 9 x) (nth 1 x)))
        ) xsecs)
      )

      ;; 16 Earthwork Volumes
      (setq vols (ram:get 'xsec 'volumes))
      (ram:xml-write-sheet fp "16_Earthwork_Vol"
        '("From Sta" "To Sta" "Interval (m)" "Raw Cut (m3)" "Raw Fill (m3)" "Adj Cut (m3)" "Adj Fill (m3)" "Method")
        (mapcar '(lambda (v)
          (list (ram:fmt-chainage-eq (nth 0 v) 3) (ram:fmt-chainage-eq (nth 1 v) 3)
                (nth 2 v) (nth 3 v) (nth 4 v) (nth 5 v) (nth 6 v)
                (ram:safe-str (ram:get 'project 'volMethod)))
        ) vols)
      )

      ;; 17 Structures & Turnouts Register
      (setq structs (ram:get 'structures 'list))
      (ram:xml-write-sheet fp "17_Structures"
        '("ID" "Type" "Chainage" "Span (m)" "Invert Z (m)" "Skew (deg)" "Remarks")
        (mapcar '(lambda (st)
          (list (nth 0 st) (nth 1 st) (ram:fmt-chainage-eq (nth 2 st) 3)
                (nth 3 st) (nth 4 st) (nth 5 st) (ram:safe-str (nth 6 st)))
        ) structs)
      )

      ;; 18 Cumulative Mass-Haul Schedule
      (ram:xml-write-sheet fp "18_Mass_Haul"
        '("From Sta" "To Sta" "Adj Cut (m3)" "Adj Fill (m3)" "Mass Ordinate (m3)")
        (mapcar '(lambda (v)
          (list (ram:fmt-chainage-eq (nth 0 v) 3) (ram:fmt-chainage-eq (nth 1 v) 3)
                (nth 5 v) (nth 6 v) (nth 7 v))
        ) vols)
      )

      ;; 19 Curve Data Table (LH/RH, R, Degree 1750/R, Ls1/Lc/Ls2, BR Rail System, Eq.4.4 Ls_min, Special Req, TS/SC/CS/ST coords)
      (setq circs (vl-remove-if-not '(lambda (e) (= (cdr (assoc 'type e)) "Circular")) elems))
      (setq keys  (ram:get 'halign 'keyStations))
      (setq cNum 1 cRows '())
      (foreach e circs
        (setq R    (if (cdr (assoc 'radius e)) (float (cdr (assoc 'radius e))) 0.0))
        (setq degC (ram:calc-degree-of-curve R))
        (setq ls1  (if (cdr (assoc 'lsIn e)) (float (cdr (assoc 'lsIn e))) 0.0))
        (setq lc   (if (cdr (assoc 'length e)) (float (cdr (assoc 'length e))) 0.0))
        (setq ls2  (if (cdr (assoc 'lsOut e)) (float (cdr (assoc 'lsOut e))) 0.0))
        (setq piId (strcat "PI-" (itoa (1+ cNum))))
        (setq kRow (list (strcat "C-" (itoa cNum))
                         (if (= (cdr (assoc 'dir e)) "Left") "LH" "RH")
                         R degC ls1 lc ls2 (+ ls1 lc ls2)
                         (ram:br-rail-join-type R)
                         (ram:br-recommended-ls
                           (if (= (strcase (ram:safe-str (ram:get 'project 'gaugeMode))) "MG")
                             (ram:get 'cant 'mgActualCant) (ram:get 'cant 'bgActualCant))
                           (if (= (strcase (ram:safe-str (ram:get 'project 'gaugeMode))) "MG") 50.0 75.0)
                           (ram:get 'halign 'designSpeed))
                         (cond
                           ((< R (ram:br-std 'checkRailR 218.0)) "Check Rail + Wide-Gauge")
                           ((< R (ram:br-std 'wideGaugeR 438.0)) "Wide-Gauge + 6/8/10mm Liners")
                           (T "Standard")
                         )))
        (foreach kCode '("TS" "SC" "CS" "ST")
          (setq kMatch nil)
          (foreach k keys
            (if (and (not kMatch) (= (cdr (assoc 'code k)) kCode)
                     (or (= (cdr (assoc 'piId k)) piId) (= (length circs) 1)))
              (setq kMatch k)
            )
          )
          (if kMatch
            (setq kRow (append kRow (list (ram:fmt-chainage-eq (cdr (assoc 'sta kMatch)) 3)
                                          (cdr (assoc 'E kMatch))
                                          (cdr (assoc 'N kMatch)))))
            (setq kRow (append kRow '("" 0.0 0.0)))
          )
        )
        (setq cRows (cons kRow cRows))
        (setq cNum (1+ cNum))
      )
      (ram:xml-write-sheet fp "19_Curve_Data_Table"
        '("Curve" "Dir" "Radius (m)" "Degree (30.5m)" "Ls1 (m)" "Lc (m)" "Ls2 (m)" "Total (m)"
          "Rail System" "Eq4.4 Ls_min (m)" "Special Req."
          "TS Sta" "TS E" "TS N" "SC Sta" "SC E" "SC N" "CS Sta" "CS E" "CS N" "ST Sta" "ST E" "ST N")
        (reverse cRows)
      )

      ;; 20 Materials & Superstructure BOQ
      (setq mats (ram:get 'xsec 'materials))
      (ram:xml-write-sheet fp "20_Materials_BOQ"
        '("Material / Item" "Quantity" "Unit")
        (if mats
          (list
            (list "Total Corridor Length"        (cdr (assoc 'length mats))                                                                   "m")
            (list "Earthwork Cut (Adjusted)"     (cdr (assoc 'cutAdj mats))                                                                   "m3")
            (list "Earthwork Fill (Adjusted)"    (cdr (assoc 'fillAdj mats))                                                                  "m3")
            (list "Track Ballast"                (cdr (assoc 'ballastM3 mats))                                                                "m3")
            (list "Sub-ballast Layer"            (cdr (assoc 'subBallastM3 mats))                                                             "m3")
            (list "Blanket Layer"                (cdr (assoc 'blanketM3 mats))                                                                "m3")
            (list "Side Drain Concrete (Cut)"    (cdr (assoc 'drainConcM3 mats))                                                              "m3")
            (list "PSC Sleepers (Estimated)"     (cdr (assoc 'sleepers mats))                                                                 "nos")
            (list (strcat "Rail Length (" (itoa (if (cdr (assoc 'railCount mats)) (cdr (assoc 'railCount mats)) 2)) " x CL)")
                  (cdr (assoc 'railLengthM mats)) "m")
            (list "60E1 Rail Mass (60.21 kg/m)"  (if (cdr (assoc 'railWeightT mats)) (cdr (assoc 'railWeightT mats)) 0.0)                     "t")
            (list "Elastic Rail Clips (ERC)"     (if (cdr (assoc 'elasticClips mats)) (cdr (assoc 'elasticClips mats)) 0)                     "nos")
            (list "Insulating Liners (6/8/10mm)" (if (cdr (assoc 'insulatingLiners mats)) (cdr (assoc 'insulatingLiners mats)) 0)             "nos")
            (list "Grooved Rubber Pads"          (if (cdr (assoc 'rubberPads mats)) (cdr (assoc 'rubberPads mats)) 0)                         "nos")
          )
          (list (list "No BOQ computed yet (run RAMXSEC)" 0.0 ""))
        )
      )

      ;; 21 Multi-Assembly Chainage Templates
      (setq asms (ram:get 'xsec 'assemblies))
      (ram:xml-write-sheet fp "21_Assemblies"
        '("Assembly Name" "From Sta" "To Sta" "Formation W (m)" "Cut Slope" "Fill Slope" "Ballast (m)" "Sub-ballast (m)" "Blanket (m)" "Drain Depth (m)")
        (if (and asms (> (length asms) 0))
          (mapcar '(lambda (a)
            (list (ram:safe-str (nth 0 a))
                  (ram:fmt-chainage-eq (nth 1 a) 3)
                  (ram:fmt-chainage-eq (nth 2 a) 3)
                  (nth 3 a) (nth 4 a) (nth 5 a) (nth 6 a) (nth 7 a) (nth 8 a) (nth 9 a))
          ) asms)
          (list
            (list "Default Template"
                  (ram:fmt-chainage-eq (ram:get 'halign 'startChainage) 3)
                  (ram:fmt-chainage-eq (ram:get 'project 'endStation) 3)
                  (ram:get 'project 'formationWidth)
                  (ram:get 'project 'sideSlopeCut)
                  (ram:get 'project 'sideSlopeFill)
                  (if (ram:get 'project 'ballastThickness) (ram:get 'project 'ballastThickness) 0.35)
                  (if (ram:get 'project 'subBallastThickness) (ram:get 'project 'subBallastThickness) 0.20)
                  (if (ram:get 'project 'blanketThickness) (ram:get 'project 'blanketThickness) 0.30)
                  (ram:get 'project 'drainDepth))
          )
        )
      )

      (write-line "</Workbook>" fp)
      (close fp)
      (princ (strcat "\n[RAM] Exported 21-sheet Excel workbook to: " outPath))
      T
    )
  )
)

(defun ram:export-excel-21sheets (outPath / ) (ram:export-excel-18sheets outPath))
(defun ram:export-excel-16sheets (outPath / ) (ram:export-excel-18sheets outPath))
(defun ram:export-excel-14sheets (outPath / ) (ram:export-excel-18sheets outPath))

(defun ram:write-xlsx-converter-vbs (xmlPath xlsxPath / vbsPath fp )
  (setq vbsPath (strcat xmlPath ".convert.vbs"))
  (setq fp (open vbsPath "w"))
  (if fp
    (progn
      (write-line "Dim xl, wb" fp)
      (write-line "Set xl = CreateObject(\"Excel.Application\")" fp)
      (write-line "xl.Visible = False" fp)
      (write-line "xl.DisplayAlerts = False" fp)
      (write-line (strcat "Set wb = xl.Workbooks.Open(\"" xmlPath "\")") fp)
      (write-line (strcat "wb.SaveAs \"" xlsxPath "\", 51") fp)
      (write-line "wb.Close False" fp)
      (write-line "xl.Quit" fp)
      (close fp)
      vbsPath
    )
    nil
  )
)

(defun ram:export-csv (outPath headers rows / fp )
  (setq fp (open outPath "w"))
  (if (not fp)
    nil
    (progn
      (write-line (ram:join-csv headers) fp)
      (foreach r rows
        (write-line (ram:join-csv (mapcar 'ram:safe-str r)) fp)
      )
      (close fp)
      T
    )
  )
)

(defun ram:csv-quote (val / s )
  (setq s (ram:safe-str val))
  (if (or (vl-string-search "," s)
          (vl-string-search "\"" s)
          (vl-string-search "\n" s)
          (vl-string-search "\r" s))
    (strcat "\"" (ram:replace-all "\"" "\"\"" s) "\"")
    s
  )
)

(defun ram:join-csv (lst / out first )
  (setq out "" first T)
  (foreach item lst
    (if first
      (progn (setq out (ram:csv-quote item)) (setq first nil))
      (setq out (strcat out "," (ram:csv-quote item)))
    )
  )
  out
)

(princ)
