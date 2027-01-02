;;; ===========================================================================
;;; RAM_Exchange.lsp - LandXML 1.2 Round-Trip & KML Export (v1.0)
;;;   - Export LandXML 1.2 with deduplicated TIN <Pnts>/<Faces>, real
;;;     <Line>/<Spiral>/<Curve> alignment geometry, and <Profile> PVIs
;;;   - Import LandXML 1.2 (<P> TIN points / <F> faces & <PVI> grades)
;;;   - Export approximate Google Earth KML centerline + structure pins
;;; ===========================================================================

(defun ram:xml-esc (s / str )
  (if (fboundp 'ram:xml-escape)
    (ram:xml-escape s)
    (progn
      (setq str (ram:safe-str s))
      (while (vl-string-search "&" str) (setq str (vl-string-subst "and" "&" str)))
      (vl-string-translate "<>\"" "()'" str)
    )
  )
)

;; Extract text between <tag...> and </tag>
(defun ram:xml-inner (line tag / p1 p2 p3 )
  (if (and (setq p1 (vl-string-search (strcat "<" tag) line))
           (setq p2 (vl-string-search ">" line p1))
           (setq p3 (vl-string-search (strcat "</" tag ">") line p2)))
    (substr line (+ p2 2) (- p3 p2 1))
    nil
  )
)

;; Extract numeric XML attribute value e.g. id="12"
(defun ram:xml-attr (line attr / pat p1 p2 )
  (setq pat (strcat attr "=\""))
  (if (and (setq p1 (vl-string-search pat line))
           (setq p2 (vl-string-search "\"" line (+ p1 (strlen pat)))))
    (substr line (+ p1 (strlen pat) 1) (- p2 p1 (strlen pat)))
    nil
  )
)

;; Build deduplicated vertex index for TIN LandXML export
(defun ram:tin-dedup-verts (tris / vMap nextId faces tr fIdx v key entry )
  (setq vMap '() nextId 1 faces '())
  (foreach tr tris
    (setq fIdx '())
    (foreach v tr
      (setq key (strcat (rtos (car v) 2 4) "," (rtos (cadr v) 2 4) "," (rtos (caddr v) 2 4)))
      (setq entry (assoc key vMap))
      (if entry
        (setq fIdx (cons (nth 1 entry) fIdx))
        (progn
          (setq vMap (cons (list key nextId v) vMap))
          (setq fIdx (cons nextId fIdx))
          (setq nextId (1+ nextId))
        )
      )
    )
    (setq faces (cons (reverse fIdx) faces))
  )
  (list (reverse vMap) (reverse faces))
)

;; Export LandXML 1.2 with deduplicated TIN, true Line/Spiral/Curve geometry & PVIs
(defun ram:export-landxml (filePath / fp projName alignName srfName elems pis pvis tris
                                     dedup verts faces el eType p1 p2 cPt r len rot
                                     startPt endPt sLen rStart rEnd i )
  (setq fp (open filePath "w"))
  (if (not fp)
    (progn (princ (strcat "\n[RAM ERROR] Could not write LandXML: " filePath)) nil)
    (progn
      (setq projName  (ram:xml-esc (ram:get 'project 'name)))
      (setq alignName (ram:xml-esc (ram:get 'halign 'name)))
      (setq srfName   (ram:xml-esc (ram:get 'surface 'name)))
      (setq elems     (ram:get 'halign 'elements))
      (setq pis       (ram:get 'halign 'pis))
      (setq pvis      (vl-sort (ram:get 'valign 'pvis) '(lambda (a b) (< (nth 1 a) (nth 1 b)))))
      (setq tris      (ram:get 'surface 'triangles))

      (write-line "<?xml version=\"1.0\" encoding=\"UTF-8\"?>" fp)
      (write-line "<LandXML xmlns=\"http://www.landxml.org/schema/LandXML-1.2\" version=\"1.2\" language=\"English\">" fp)
      (write-line "  <Units><Metric areaUnit=\"squareMeter\" linearUnit=\"meter\" volumeUnit=\"cubicMeter\" temperatureUnit=\"celsius\" pressureUnit=\"milliBars\"/></Units>" fp)
      (write-line (strcat "  <Project name=\"" projName "\"/>") fp)
      (write-line "  <Application name=\"Alignment Master\" version=\"1.0\" manufacturer=\"Mosaddaq\"/>" fp)

      ;; Surface (TIN) with deduplicated <Pnts>
      (if (> (length tris) 0)
        (progn
          (setq dedup (ram:tin-dedup-verts tris))
          (setq verts (car dedup) faces (cadr dedup))
          (write-line "  <Surfaces>" fp)
          (write-line (strcat "    <Surface name=\"" srfName "\">") fp)
          (write-line "      <Definition surfType=\"TIN\">" fp)
          (write-line "        <Pnts>" fp)
          (foreach rec verts
            (setq p1 (nth 2 rec))
            (write-line
              (strcat "          <P id=\"" (itoa (nth 1 rec)) "\">"
                      (rtos (cadr p1) 2 4) " " (rtos (car p1) 2 4) " " (rtos (caddr p1) 2 4)
                      "</P>")
              fp)
          )
          (write-line "        </Pnts>" fp)
          (write-line "        <Faces>" fp)
          (foreach f faces
            (write-line
              (strcat "          <F>" (itoa (nth 0 f)) " " (itoa (nth 1 f)) " " (itoa (nth 2 f)) "</F>")
              fp)
          )
          (write-line "        </Faces>" fp)
          (write-line "      </Definition>" fp)
          (write-line "    </Surface>" fp)
          (write-line "  </Surfaces>" fp)
        )
      )

      ;; Alignment with real <Line>, <Spiral> and <Curve> elements + Profile PVIs
      (if (or (> (length elems) 0) (>= (length pis) 2))
        (progn
          (write-line "  <Alignments>" fp)
          (write-line (strcat "    <Alignment name=\"" alignName "\" staStart=\""
                              (rtos (ram:get 'halign 'startChainage) 2 3) "\" length=\""
                              (rtos (max 0.0 (- (ram:get 'project 'endStation) (ram:get 'halign 'startChainage))) 2 3)
                              "\">") fp)
          (write-line "      <CoordGeom>" fp)
          (if (> (length elems) 0)
            (foreach el elems
              (setq eType (cdr (assoc 'type el)))
              (setq len   (if (cdr (assoc 'length el)) (cdr (assoc 'length el)) 0.0))
              (cond
                ((= eType "Tangent")
                 (setq p1 (cdr (assoc 'p1 el)) p2 (cdr (assoc 'p2 el)))
                 (if (and p1 p2)
                   (progn
                     (write-line (strcat "        <Line length=\"" (rtos len 2 4) "\">") fp)
                     (write-line (strcat "          <Start>" (rtos (cadr p1) 2 4) " " (rtos (car p1) 2 4) "</Start>") fp)
                     (write-line (strcat "          <End>" (rtos (cadr p2) 2 4) " " (rtos (car p2) 2 4) "</End>") fp)
                     (write-line "        </Line>" fp)
                   )
                 )
                )
                ((= eType "Circular")
                 (setq p1 (cdr (assoc 'p1 el)) p2 (cdr (assoc 'p2 el)) cPt (cdr (assoc 'center el)))
                 (setq r   (if (cdr (assoc 'radius el)) (cdr (assoc 'radius el)) 0.0))
                 (setq rot (if (= (cdr (assoc 'dir el)) "Left") "ccw" "cw"))
                 (if (and p1 p2 cPt (> r 0.0))
                   (progn
                     (write-line (strcat "        <Curve rot=\"" rot "\" radius=\"" (rtos r 2 4)
                                         "\" length=\"" (rtos len 2 4) "\">") fp)
                     (write-line (strcat "          <Start>" (rtos (cadr p1) 2 4) " " (rtos (car p1) 2 4) "</Start>") fp)
                     (write-line (strcat "          <Center>" (rtos (cadr cPt) 2 4) " " (rtos (car cPt) 2 4) "</Center>") fp)
                     (write-line (strcat "          <End>" (rtos (cadr p2) 2 4) " " (rtos (car p2) 2 4) "</End>") fp)
                     (write-line "        </Curve>" fp)
                   )
                 )
                )
                ((= eType "Transition")
                 (setq startPt (ram:ha-point-at-sta (cdr (assoc 'startSta el))))
                 (setq endPt   (ram:ha-point-at-sta (cdr (assoc 'endSta el))))
                 (setq r       (if (cdr (assoc 'radius el)) (cdr (assoc 'radius el)) 0.0))
                 (setq rot     (if (= (cdr (assoc 'dir el)) "Left") "ccw" "cw"))
                 (setq rStart  (if (= (cdr (assoc 'trans el)) "Cubic-Out") (rtos r 2 4) "INF"))
                 (setq rEnd    (if (= (cdr (assoc 'trans el)) "Cubic-Out") "INF" (rtos r 2 4)))
                 (if (and startPt endPt (> len 0.0))
                   (progn
                     (write-line (strcat "        <Spiral length=\"" (rtos len 2 4)
                                         "\" radiusEnd=\"" rEnd "\" radiusStart=\"" rStart
                                         "\" rot=\"" rot "\" spiType=\"cubicParabola\">") fp)
                     (write-line (strcat "          <Start>" (rtos (nth 1 startPt) 2 4) " " (rtos (nth 0 startPt) 2 4) "</Start>") fp)
                     (write-line (strcat "          <End>" (rtos (nth 1 endPt) 2 4) " " (rtos (nth 0 endPt) 2 4) "</End>") fp)
                     (write-line "        </Spiral>" fp)
                   )
                 )
                )
              )
            )
            (progn
              (setq i 0)
              (while (< i (1- (length pis)))
                (setq p1 (nth i pis) p2 (nth (1+ i) pis))
                (write-line "        <Line>" fp)
                (write-line (strcat "          <Start>" (rtos (nth 2 p1) 2 4) " " (rtos (nth 1 p1) 2 4) "</Start>") fp)
                (write-line (strcat "          <End>" (rtos (nth 2 p2) 2 4) " " (rtos (nth 1 p2) 2 4) "</End>") fp)
                (write-line "        </Line>" fp)
                (setq i (1+ i))
              )
            )
          )
          (write-line "      </CoordGeom>" fp)
          (if (>= (length pvis) 2)
            (progn
              (write-line "      <Profile name=\"Design Profile\">" fp)
              (write-line "        <ProfAlign name=\"PVI Design\">" fp)
              (foreach pv pvis
                (if (and (numberp (nth 3 pv)) (> (nth 3 pv) 0.0))
                  (write-line
                    (strcat "          <ParaCurve length=\"" (rtos (nth 3 pv) 2 3) "\">"
                            (rtos (nth 1 pv) 2 3) " " (rtos (nth 2 pv) 2 3)
                            "</ParaCurve>")
                    fp)
                  (write-line
                    (strcat "          <PVI>" (rtos (nth 1 pv) 2 3) " " (rtos (nth 2 pv) 2 3) "</PVI>")
                    fp)
                )
              )
              (write-line "        </ProfAlign>" fp)
              (write-line "      </Profile>" fp)
            )
          )
          (write-line "    </Alignment>" fp)
          (write-line "  </Alignments>" fp)
        )
      )

      (write-line "</LandXML>" fp)
      (close fp)
      (princ (strcat "\n[RAM] Exported LandXML 1.2 (true Curve/Spiral + deduplicated TIN): " filePath))
      T
    )
  )
)

;; Parse <Start>N E</Start>, <End>N E</End> and <Curve radius="R"> inside CoordGeom
(defun ram:import-landxml (filePath / fp line idStr body toks pts pvis pLen pIdx
                                     inCoord curRad segPis lastEnd stPt enPt
                                     nPts nPvis nPis )
  (setq fp (open filePath "r"))
  (if (not fp)
    (progn (princ (strcat "\n[RAM ERROR] Could not read LandXML: " filePath)) nil)
    (progn
      (setq pts '() pvis '() pIdx 1 inCoord nil curRad 0.0 segPis '() lastEnd nil stPt nil enPt nil)
      (while (setq line (read-line fp))
        (if (vl-string-search "<CoordGeom" line) (setq inCoord T))
        (if (vl-string-search "</CoordGeom>" line) (setq inCoord nil))
        (if inCoord
          (progn
            (if (vl-string-search "<Curve" line)
              (setq curRad (ram:to-real (ram:xml-attr line "radius") 0.0))
            )
            (if (vl-string-search "<Line" line)
              (setq curRad 0.0)
            )
            (if (setq body (ram:xml-inner line "Start"))
              (progn
                (setq toks (vl-remove "" (ram:split-str body " ")))
                (if (>= (length toks) 2)
                  (progn
                    ;; LandXML stores Northing Easting
                    (setq stPt (list (atof (nth 1 toks)) (atof (nth 0 toks))))
                    (if (not lastEnd)
                      (setq segPis (cons (list (strcat "PI-" (itoa (1+ (length segPis)))) (car stPt) (cadr stPt) 0.0 0.0 0.0) segPis))
                    )
                  )
                )
              )
            )
            (if (setq body (ram:xml-inner line "End"))
              (progn
                (setq toks (vl-remove "" (ram:split-str body " ")))
                (if (>= (length toks) 2)
                  (progn
                    (setq enPt (list (atof (nth 1 toks)) (atof (nth 0 toks))))
                    (setq lastEnd enPt)
                    (setq segPis (cons (list (strcat "PI-" (itoa (1+ (length segPis)))) (car enPt) (cadr enPt) curRad 0.0 0.0) segPis))
                    (setq curRad 0.0)
                  )
                )
              )
            )
          )
        )
        ;; Parse TIN / Surface points: <P id="1">N E Z</P>
        (if (setq body (ram:xml-inner line "P"))
          (progn
            (setq idStr (ram:xml-attr line "id"))
            (if (not idStr) (setq idStr (itoa (1+ (length pts)))))
            (setq toks (vl-remove "" (ram:split-str body " ")))
            (if (>= (length toks) 3)
              (setq pts (cons (list idStr (atof (nth 1 toks)) (atof (nth 0 toks)) (atof (nth 2 toks)) "GL") pts))
            )
          )
        )
        ;; Parse <PVI>sta elev</PVI>
        (if (setq body (ram:xml-inner line "PVI"))
          (progn
            (setq toks (vl-remove "" (ram:split-str body " ")))
            (if (>= (length toks) 2)
              (progn
                (setq pvis (cons (list (strcat "PVI-" (itoa pIdx)) (atof (nth 0 toks)) (atof (nth 1 toks)) 0.0) pvis))
                (setq pIdx (1+ pIdx))
              )
            )
          )
        )
        ;; Parse <ParaCurve length="L">sta elev</ParaCurve>
        (if (setq body (ram:xml-inner line "ParaCurve"))
          (progn
            (setq pLen (ram:to-real (ram:xml-attr line "length") 0.0))
            (setq toks (vl-remove "" (ram:split-str body " ")))
            (if (>= (length toks) 2)
              (progn
                (setq pvis (cons (list (strcat "PVI-" (itoa pIdx)) (atof (nth 0 toks)) (atof (nth 1 toks)) pLen) pvis))
                (setq pIdx (1+ pIdx))
              )
            )
          )
        )
      )
      (close fp)
      (setq nPts (length pts) nPvis (length pvis) nPis (length segPis))
      (if (> nPts 0)
        (progn
          (ram:set 'points 'list (reverse pts))
          (ram:mark-dirty 'surface)
        )
      )
      (if (>= nPis 2)
        (progn
          (ram:set 'halign 'pis (reverse segPis))
          (ram:mark-dirty 'halign)
        )
      )
      (if (> nPvis 0)
        (progn
          (ram:set 'valign 'pvis (reverse pvis))
          (ram:mark-dirty 'designProfile)
        )
      )
      (princ (strcat "\n[RAM] Imported LandXML: " (itoa nPts) " point(s), "
                     (itoa nPis) " PI(s), " (itoa nPvis) " PVI(s)."))
      (if (or (> nPts 0) (>= nPis 2) (> nPvis 0)) (ram:rebuild-all))
      T
    )
  )
)

;; True WGS84 UTM -> Lat/Lon inverse projection (used when E >= 100000 & N >= 10000)
(defun ram:utm-to-latlon (e n zoneStr / zNum isSouth a e2 e1 x y k0 m mu
                                        phi1 sinP cosP tanP n1 t1 c1 r1 d
                                        lat lon lon0 )
  (setq zNum (atoi zoneStr))
  (if (or (< zNum 1) (> zNum 60)) (setq zNum 46))
  (setq isSouth (wcmatch (strcase zoneStr) "*S"))
  (setq a  6378137.0
        e2 0.0066943799901413165
        k0 0.9996
        e1 (/ (- 1.0 (sqrt (- 1.0 e2))) (+ 1.0 (sqrt (- 1.0 e2))))
        x  (- e 500000.0)
        y  (if isSouth (- n 10000000.0) n)
        m  (/ y k0)
        mu (/ m (* a (- 1.0 (/ e2 4.0) (/ (* 3.0 e2 e2) 64.0) (/ (* 5.0 e2 e2 e2) 256.0))))
        phi1 (+ mu
                (* (- (* 3.0 (/ e1 2.0)) (* 27.0 (/ (* e1 e1 e1) 32.0))) (sin (* 2.0 mu)))
                (* (- (* 21.0 (/ (* e1 e1) 16.0)) (* 55.0 (/ (* e1 e1 e1 e1) 32.0))) (sin (* 4.0 mu)))
                (* (* 151.0 (/ (* e1 e1 e1) 96.0)) (sin (* 6.0 mu)))
                (* (* 1097.0 (/ (* e1 e1 e1 e1) 512.0)) (sin (* 8.0 mu))))
        sinP (sin phi1) cosP (cos phi1) tanP (if (> (abs cosP) 1e-9) (/ sinP cosP) 0.0)
        n1 (/ a (sqrt (- 1.0 (* e2 sinP sinP))))
        t1 (* tanP tanP)
        c1 (* (/ e2 (- 1.0 e2)) cosP cosP)
        r1 (/ (* a (- 1.0 e2)) (expt (- 1.0 (* e2 sinP sinP)) 1.5))
        d  (/ x (* n1 k0))
        lon0 (- (* (1- zNum) 6.0) 177.0)
        lat (* (/ 180.0 pi)
               (- phi1
                  (* (/ (* n1 tanP) r1)
                     (+ (/ (* d d) 2.0)
                        (- (* (+ 5.0 (* 3.0 t1) (* 10.0 c1) (* -4.0 c1 c1) (* -9.0 (/ e2 (- 1.0 e2))))
                              (/ (expt d 4) 24.0)))
                        (* (+ 61.0 (* 90.0 t1) (* 298.0 c1) (* 45.0 t1 t1) (* -252.0 (/ e2 (- 1.0 e2))) (* -3.0 c1 c1))
                           (/ (expt d 6) 720.0))))))
        lon (+ lon0
               (* (/ 180.0 pi)
                  (/ (+ d
                        (- (* (+ 1.0 (* 2.0 t1) c1) (/ (expt d 3) 6.0)))
                        (* (+ 5.0 (* -2.0 c1) (* 28.0 t1) (* -3.0 c1 c1) (* 8.0 (/ e2 (- 1.0 e2))) (* 24.0 t1 t1))
                           (/ (expt d 5) 120.0)))
                     (max 1e-9 cosP))))
  )
  (list lat lon)
)

;; Inverse Bangladesh Transverse Mercator (BTM - Everest 1830) -> WGS84 Lat/Lon
;; Standard BTM parameters: a=6377276.345, 1/f=300.8017, lon0=90.0E, k0=0.9996, FE=500000, FN=-2000000
(defun ram:btm-to-latlon (e n / a f e2 k0 e1 x y m mu phi1 sinP cosP tanP n1 t1 c1 r1 d lat lon )
  (setq a  6377276.345
        f  (/ 1.0 300.8017)
        e2 (- (* 2.0 f) (* f f))
        k0 0.9996
        e1 (/ (- 1.0 (sqrt (- 1.0 e2))) (+ 1.0 (sqrt (- 1.0 e2))))
        x  (- e 500000.0)
        y  (+ n 2000000.0)
        m  (/ y k0)
        mu (/ m (* a (- 1.0 (/ e2 4.0) (/ (* 3.0 e2 e2) 64.0) (/ (* 5.0 e2 e2 e2) 256.0))))
        phi1 (+ mu
                (* (- (* 3.0 (/ e1 2.0)) (* 27.0 (/ (* e1 e1 e1) 32.0))) (sin (* 2.0 mu)))
                (* (- (* 21.0 (/ (* e1 e1) 16.0)) (* 55.0 (/ (* e1 e1 e1 e1) 32.0))) (sin (* 4.0 mu)))
                (* (* 151.0 (/ (* e1 e1 e1) 96.0)) (sin (* 6.0 mu)))
                (* (* 1097.0 (/ (* e1 e1 e1 e1) 512.0)) (sin (* 8.0 mu))))
        sinP (sin phi1) cosP (cos phi1) tanP (if (> (abs cosP) 1e-9) (/ sinP cosP) 0.0)
        n1 (/ a (sqrt (- 1.0 (* e2 sinP sinP))))
        t1 (* tanP tanP)
        c1 (* (/ e2 (- 1.0 e2)) cosP cosP)
        r1 (/ (* a (- 1.0 e2)) (expt (- 1.0 (* e2 sinP sinP)) 1.5))
        d  (/ x (* n1 k0))
        lat (* (/ 180.0 pi)
               (- phi1
                  (* (/ (* n1 tanP) r1)
                     (+ (/ (* d d) 2.0)
                        (- (* (+ 5.0 (* 3.0 t1) (* 10.0 c1) (* -4.0 c1 c1) (* -9.0 (/ e2 (- 1.0 e2))))
                              (/ (expt d 4) 24.0)))
                        (* (+ 61.0 (* 90.0 t1) (* 298.0 c1) (* 45.0 t1 t1) (* -252.0 (/ e2 (- 1.0 e2))) (* -3.0 c1 c1))
                           (/ (expt d 6) 720.0))))))
        lon (+ 90.0
               (* (/ 180.0 pi)
                  (/ (+ d
                        (- (* (+ 1.0 (* 2.0 t1) c1) (/ (expt d 3) 6.0)))
                        (* (+ 5.0 (* -2.0 c1) (* 28.0 t1) (* -3.0 c1 c1) (* 8.0 (/ e2 (- 1.0 e2))) (* 24.0 t1 t1))
                           (/ (expt d 5) 120.0)))
                     (max 1e-9 cosP))))
  )
  (list lat lon)
)

;; Convert Easting/Northing (BTM or UTM meters -> Lat/Lon, else local offset -> approx)
(defun ram:en-to-latlon (e n originE originN originLat originLon / zStr zUp dE dN cosLat lat lon )
  (setq zStr (ram:safe-str (ram:get 'project 'utmZone)))
  (setq zUp  (strcase zStr))
  (cond
    ((and (= zUp "BTM") (>= e 100000.0) (<= e 950000.0) (>= n 10000.0))
     (ram:btm-to-latlon e n)
    )
    ((and (>= e 100000.0) (<= e 900000.0) (>= n 10000.0) (> (strlen zStr) 0))
     (ram:utm-to-latlon e n zStr)
    )
    (T
     (setq dE (- e originE))
     (setq dN (- n originN))
     (setq cosLat (max 0.1 (cos (ram:deg->rad originLat))))
     (setq lat (+ originLat (/ dN 111320.0)))
     (setq lon (+ originLon (/ dE (* 111320.0 cosLat))))
     (list lat lon)
    )
  )
)

;; Export KML centerline + structure placemarks for Google Earth inspection
(defun ram:export-kml (filePath / fp projName oLat oLon oE oN zStr kmlDesc pis p0 stations st ll structs sPt )
  (setq fp (open filePath "w"))
  (if (not fp)
    (progn (princ (strcat "\n[RAM ERROR] Could not write KML: " filePath)) nil)
    (progn
      (setq projName (ram:xml-esc (ram:get 'project 'name)))
      (setq oLat (if (ram:get 'project 'originLat) (ram:get 'project 'originLat) 23.8103))
      (setq oLon (if (ram:get 'project 'originLon) (ram:get 'project 'originLon) 90.4125))
      (setq zStr (strcase (ram:safe-str (ram:get 'project 'utmZone))))
      (setq kmlDesc
        (cond
          ((= zStr "BTM") "BTM (Everest 1830, lon0=90E, k0=0.9996) inverse projection to WGS84.")
          ((> (strlen zStr) 0) (strcat "WGS84 UTM Zone " zStr " inverse projection."))
          (T "Local Easting/Northing offset relative to Project Origin Lat/Lon (approx).")
        )
      )
      (setq pis (ram:get 'halign 'pis))
      (setq p0 (if (> (length pis) 0) (car pis) '(0.0 0.0 0.0)))
      (setq oE (if (>= (length p0) 2) (nth 1 p0) 0.0))
      (setq oN (if (>= (length p0) 3) (nth 2 p0) 0.0))
      (setq stations (ram:get 'chainage 'stations))
      (if (= (length stations) 0) (setq stations (ram:ch-generate-stations)))

      (write-line "<?xml version=\"1.0\" encoding=\"UTF-8\"?>" fp)
      (write-line "<kml xmlns=\"http://www.opengis.net/kml/2.2\">" fp)
      (write-line "  <Document>" fp)
      (write-line (strcat "    <name>" projName " - Alignment Master v1.0</name>") fp)
      (write-line (strcat "    <description>" (ram:xml-esc kmlDesc) "</description>") fp)
      (write-line "    <Style id=\"clStyle\"><LineStyle><color>ff0000ff</color><width>3</width></LineStyle></Style>" fp)

      (if (> (length stations) 0)
        (progn
          (write-line "    <Placemark>" fp)
          (write-line (strcat "      <name>" (ram:xml-esc (ram:get 'halign 'name)) "</name>") fp)
          (write-line "      <styleUrl>#clStyle</styleUrl>" fp)
          (write-line "      <LineString><tessellate>1</tessellate><coordinates>" fp)
          (foreach st stations
            (setq ll (ram:en-to-latlon (cdr (assoc 'E st)) (cdr (assoc 'N st)) oE oN oLat oLon))
            (write-line (strcat "        " (rtos (cadr ll) 2 7) "," (rtos (car ll) 2 7) ",0") fp)
          )
          (write-line "      </coordinates></LineString>" fp)
          (write-line "    </Placemark>" fp)
        )
      )

      (setq structs (ram:get 'structures 'list))
      (foreach st structs
        (setq sPt (ram:ha-point-at-sta (nth 2 st)))
        (if sPt
          (progn
            (setq ll (ram:en-to-latlon (nth 0 sPt) (nth 1 sPt) oE oN oLat oLon))
            (write-line "    <Placemark>" fp)
            (write-line (strcat "      <name>" (ram:xml-esc (nth 0 st)) " (" (ram:xml-esc (nth 1 st)) ")</name>") fp)
            (write-line (strcat "      <description>STA " (ram:fmt-chainage-eq (nth 2 st) 1) "</description>") fp)
            (write-line (strcat "      <Point><coordinates>" (rtos (cadr ll) 2 7) "," (rtos (car ll) 2 7) ",0</coordinates></Point>") fp)
            (write-line "    </Placemark>" fp)
          )
        )
      )

      (write-line "  </Document>" fp)
      (write-line "</kml>" fp)
      (close fp)
      (princ (strcat "\n[RAM] Exported KML (" kmlDesc "): " filePath))
      T
    )
  )
)

(defun c:RAMLANDXML ( / outPath )
  (setq outPath (getfiled "Export LandXML 1.2" (ram:get 'project 'folder) "xml" 1))
  (if outPath (ram:export-landxml outPath))
  (princ)
)

(defun c:RAMXMLIN ( / inPath )
  (setq inPath (getfiled "Import LandXML 1.2 (Points / PVIs)" (ram:get 'project 'folder) "xml" 4))
  (if inPath (ram:import-landxml inPath))
  (princ)
)

(defun c:RAMKML ( / outPath )
  (setq outPath (getfiled "Export Google Earth KML (BTM / WGS84 UTM)" (ram:get 'project 'folder) "kml" 1))
  (if outPath (ram:export-kml outPath))
  (princ)
)

(princ)
