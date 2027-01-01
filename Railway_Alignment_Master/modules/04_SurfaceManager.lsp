;;; ===========================================================================
;;; 04_SurfaceManager.lsp - Module 04: TIN Surface & Contours v1.0
;;;   - Fast canonical edge hashing for O(n) boundary extraction
;;;   - Breakline edge constraint enforcement (diagonal edge flipping)
;;;   - Spatial grid bucket index for fast 10,000+ point terrain lookups
;;;   - Outer & Hide Boundary polygon clipping + joined contours + labels
;;; ===========================================================================

(defun ram:in-circumcircle (p a b c / ax ay bx by cx cy d ux uy r2 dp2 )
  (setq ax (- (car a) (car p))  ay (- (cadr a) (cadr p))
        bx (- (car b) (car p))  by (- (cadr b) (cadr p))
        cx (- (car c) (car p))  cy (- (cadr c) (cadr p)))
  (setq d (* 2.0 (+ (* ax (- by cy)) (* bx (- cy ay)) (* cx (- ay by)))))
  (if (< (abs d) 1e-10)
    nil
    (progn
      (setq ux (/ (+ (* (+ (* ax ax) (* ay ay)) (- by cy))
                     (* (+ (* bx bx) (* by by)) (- cy ay))
                     (* (+ (* cx cx) (* cy cy)) (- ay by))) d))
      (setq uy (/ (+ (* (+ (* ax ax) (* ay ay)) (- cx bx))
                     (* (+ (* bx bx) (* by by)) (- ax cx))
                     (* (+ (* cx cx) (* cy cy)) (- bx ax))) d))
      (setq r2 (+ (* (- ax ux) (- ax ux)) (* (- ay uy) (- ay uy))))
      (setq dp2 (+ (* ux ux) (* uy uy)))
      (< dp2 r2)
    )
  )
)

(defun ram:edge-key (p1 p2 / k1 k2 )
  (setq k1 (strcat (rtos (car p1) 2 3) "," (rtos (cadr p1) 2 3)))
  (setq k2 (strcat (rtos (car p2) 2 3) "," (rtos (cadr p2) 2 3)))
  (if (< k1 k2) (strcat k1 "|" k2) (strcat k2 "|" k1))
)

(defun ram:unique-edges-fast (edges / tbl k entry out )
  (setq tbl '())
  (foreach ed edges
    (setq k (ram:edge-key (car ed) (cadr ed)))
    (setq entry (assoc k tbl))
    (if entry
      (setq tbl (subst (list k (nth 1 entry) (1+ (nth 2 entry))) entry tbl))
      (setq tbl (cons (list k ed 1) tbl))
    )
  )
  (setq out '())
  (foreach item tbl
    (if (= (nth 2 item) 1) (setq out (cons (nth 1 item) out)))
  )
  out
)

;; Segment intersection check (proper crossing, excluding shared endpoints)
(defun ram:orient2d (a b c / )
  (- (* (- (car b) (car a)) (- (cadr c) (cadr a)))
     (* (- (cadr b) (cadr a)) (- (car c) (car a))))
)

(defun ram:seg-cross-p (a b c d / o1 o2 o3 o4 )
  (if (or (equal a c 1e-4) (equal a d 1e-4) (equal b c 1e-4) (equal b d 1e-4))
    nil
    (progn
      (setq o1 (ram:orient2d a b c) o2 (ram:orient2d a b d))
      (setq o3 (ram:orient2d c d a) o4 (ram:orient2d c d b))
      (and (or (and (> o1 1e-6) (< o2 -1e-6)) (and (< o1 -1e-6) (> o2 1e-6)))
           (or (and (> o3 1e-6) (< o4 -1e-6)) (and (< o3 -1e-6) (> o4 1e-6))))
    )
  )
)

;; Enforce breakline segments by flipping crossing shared diagonals (multi-pass until converged)
(defun ram:srf-enforce-breaklines (tris brks / bl i b1 b2 eMap tr pairs k entry t1 t2 opp1 opp2 u1 u2 pass flipped )
  (foreach bl brks
    (setq i 0)
    (while (< i (1- (length bl)))
      (setq b1 (nth i bl) b2 (nth (1+ i) bl))
      (setq pass 0 flipped T)
      (while (and flipped (< pass 8))
        (setq flipped nil pass (1+ pass))
        (setq eMap '())
        (foreach tr tris
          (setq pairs (list (list (nth 0 tr) (nth 1 tr) (nth 2 tr))
                            (list (nth 1 tr) (nth 2 tr) (nth 0 tr))
                            (list (nth 2 tr) (nth 0 tr) (nth 1 tr))))
          (foreach pr pairs
            (setq k (ram:edge-key (nth 0 pr) (nth 1 pr)))
            (setq entry (assoc k eMap))
            (if entry
              (setq eMap (subst (append entry (list (list tr (nth 2 pr) (nth 0 pr) (nth 1 pr)))) entry eMap))
              (setq eMap (cons (list k (list tr (nth 2 pr) (nth 0 pr) (nth 1 pr))) eMap))
            )
          )
        )
        (foreach rec eMap
          (if (= (length (cdr rec)) 2)
            (progn
              (setq t1 (nth 0 (cdr rec)) t2 (nth 1 (cdr rec)))
              (setq u1 (nth 2 t1) u2 (nth 3 t1))
              (setq opp1 (nth 1 t1) opp2 (nth 1 t2))
              (if (and (ram:seg-cross-p b1 b2 u1 u2)
                       (not (ram:seg-cross-p opp1 opp2 u1 u2))
                       (not (equal opp1 opp2 1e-4)))
                (progn
                  (setq tris (vl-remove (car t1) (vl-remove (car t2) tris)))
                  (setq tris (cons (list opp1 opp2 u1) (cons (list opp1 u2 opp2) tris)))
                  (setq flipped T)
                )
              )
            )
          )
        )
      )
      (setq i (1+ i))
    )
  )
  tris
)

;; Spatial grid index builder for fast 10,000+ triangle terrain queries (negative-coord safe)
(defun ram:srf-build-grid (tris cellSize / grid tr xs ys x0 x1 y0 y1 gx gy k entry )
  (if (<= cellSize 1.0) (setq cellSize 50.0))
  (setq grid '())
  (foreach tr tris
    (setq xs (mapcar 'car tr) ys (mapcar 'cadr tr))
    (setq x0 (ram:floor (/ (apply 'min xs) cellSize)))
    (setq x1 (ram:floor (/ (apply 'max xs) cellSize)))
    (setq y0 (ram:floor (/ (apply 'min ys) cellSize)))
    (setq y1 (ram:floor (/ (apply 'max ys) cellSize)))
    (setq gx x0)
    (while (<= gx x1)
      (setq gy y0)
      (while (<= gy y1)
        (setq k (strcat (itoa gx) "," (itoa gy)))
        (setq entry (assoc k grid))
        (if entry
          (setq grid (subst (cons k (cons tr (cdr entry))) entry grid))
          (setq grid (cons (list k tr) grid))
        )
        (setq gy (1+ gy))
      )
      (setq gx (1+ gx))
    )
  )
  (list cellSize grid)
)

(defun ram:srf-collect-all-pts ( / grpName rawPts pts brks bl p )
  (setq grpName (ram:get 'surface 'pointGroup))
  (setq rawPts (ram:group-match-points grpName))
  (setq pts (mapcar '(lambda (q) (list (nth 1 q) (nth 2 q) (nth 3 q))) rawPts))
  (setq brks (ram:get 'surface 'breaklines))
  (foreach bl brks
    (foreach p bl
      (setq pts (cons p pts))
    )
  )
  pts
)

(defun ram:srf-build-tin ( / pts minX maxX minY maxY dx dy dmax midX midY
                              sp1 sp2 sp3 tris badTri edges poly newTris maxLen
                              outerBnd hideBnd p a b c cx cy ok brks pIdx )
  (setq pts (ram:srf-collect-all-pts))
  (if (< (length pts) 3)
    (progn
      (ram:set 'surface 'triangles '())
      (ram:set 'surface 'spatialGrid '())
      (princ "\n[RAM] Need at least 3 survey points to generate TIN surface.")
      nil
    )
    (progn
      (setq minX (apply 'min (mapcar 'car pts))
            maxX (apply 'max (mapcar 'car pts))
            minY (apply 'min (mapcar 'cadr pts))
            maxY (apply 'max (mapcar 'cadr pts)))
      (setq dx (- maxX minX) dy (- maxY minY) dmax (max dx dy 10.0))
      (setq midX (/ (+ minX maxX) 2.0) midY (/ (+ minY maxY) 2.0))

      (setq sp1 (list (- midX (* 20.0 dmax)) (- midY dmax) 0.0))
      (setq sp2 (list midX (+ midY (* 20.0 dmax)) 0.0))
      (setq sp3 (list (+ midX (* 20.0 dmax)) (- midY dmax) 0.0))
      (setq tris (list (list sp1 sp2 sp3)))

      (setq pIdx 0)
      (foreach p pts
        (setq pIdx (1+ pIdx))
        (if (= (rem pIdx 100) 0)
          (princ (strcat "\n[RAM] Triangulating point " (itoa pIdx) " / " (itoa (length pts)) "..."))
        )
        (setq badTri '() edges '())
        (foreach tr tris
          (if (ram:in-circumcircle p (nth 0 tr) (nth 1 tr) (nth 2 tr))
            (setq badTri (cons tr badTri))
          )
        )
        (foreach tr badTri
          (setq tris (vl-remove tr tris))
          (setq edges (cons (list (nth 0 tr) (nth 1 tr)) edges))
          (setq edges (cons (list (nth 1 tr) (nth 2 tr)) edges))
          (setq edges (cons (list (nth 2 tr) (nth 0 tr)) edges))
        )
        (setq poly (ram:unique-edges-fast edges))
        (foreach ed poly
          (setq tris (cons (list (car ed) (cadr ed) p) tris))
        )
      )

      (setq brks (ram:get 'surface 'breaklines))
      (if (> (length brks) 0)
        (setq tris (ram:srf-enforce-breaklines tris brks))
      )

      (setq maxLen   (ram:get 'surface 'maxTriLen))
      (setq outerBnd (ram:get 'surface 'outerBoundary))
      (setq hideBnd  (ram:get 'surface 'hideBoundary))
      (setq newTris '())
      (foreach tr tris
        (setq a (nth 0 tr) b (nth 1 tr) c (nth 2 tr))
        (setq cx (/ (+ (car a) (car b) (car c)) 3.0))
        (setq cy (/ (+ (cadr a) (cadr b) (cadr c)) 3.0))
        (setq ok
          (and (not (member sp1 tr)) (not (member sp2 tr)) (not (member sp3 tr))
               (<= (ram:dist2d a b) maxLen)
               (<= (ram:dist2d b c) maxLen)
               (<= (ram:dist2d c a) maxLen)
               (or (< (length outerBnd) 3) (ram:point-in-poly-p (list cx cy) outerBnd))
               (or (< (length hideBnd) 3)  (not (ram:point-in-poly-p (list cx cy) hideBnd))))
        )
        (if ok (setq newTris (cons tr newTris)))
      )
      (ram:set 'surface 'triangles newTris)
      (ram:set 'surface 'spatialGrid (ram:srf-build-grid newTris (max 25.0 (/ dmax 16.0))))
      (ram:clear-dirty 'surface)
      (princ (strcat "\n[RAM] TIN Surface built: " (itoa (length newTris)) " triangles (spatial grid indexed)."))
      newTris
    )
  )
)

;; Fast grid-indexed elevation lookup (uses ram:floor for negative coordinates)
(defun ram:srf-get-elev (x y / sg cs grid k bucket tris z found )
  (setq sg (ram:get 'surface 'spatialGrid) found nil)
  (if (and sg (= (length sg) 2))
    (progn
      (setq cs (car sg) grid (cadr sg))
      (setq k (strcat (itoa (ram:floor (/ x cs))) "," (itoa (ram:floor (/ y cs)))))
      (setq bucket (cdr (assoc k grid)))
      (setq tris (if bucket bucket (ram:get 'surface 'triangles)))
    )
    (setq tris (ram:get 'surface 'triangles))
  )
  (foreach tr tris
    (if (not found)
      (progn
        (setq z (ram:interp-triangle-z x y (nth 0 tr) (nth 1 tr) (nth 2 tr)))
        (if z (setq found z))
      )
    )
  )
  found
)

(defun ram:srf-contour-seg (tr zLvl / ePairs hit p1 p2 z1 z2 tVal ix iy )
  (setq ePairs (list (list (nth 0 tr) (nth 1 tr))
                     (list (nth 1 tr) (nth 2 tr))
                     (list (nth 2 tr) (nth 0 tr))))
  (setq hit '())
  (foreach ep ePairs
    (setq p1 (car ep) p2 (cadr ep) z1 (caddr p1) z2 (caddr p2))
    (if (or (and (<= z1 zLvl) (> z2 zLvl)) (and (<= z2 zLvl) (> z1 zLvl)))
      (progn
        (setq tVal (/ (- zLvl z1) (- z2 z1)))
        (setq ix (+ (car p1) (* tVal (- (car p2) (car p1)))))
        (setq iy (+ (cadr p1) (* tVal (- (cadr p2) (cadr p1)))))
        (setq hit (cons (list ix iy zLvl) hit))
      )
    )
  )
  (if (= (length hit) 2) hit nil)
)

(defun ram:chain-segments (segs / chains rem cur changed tail head matched seg p1 p2 )
  (setq rem segs chains '())
  (while rem
    (setq cur (car rem) rem (cdr rem))
    (setq changed T)
    (while changed
      (setq changed nil matched '())
      (foreach seg rem
        (setq head (car cur) tail (last cur) p1 (car seg) p2 (cadr seg))
        (cond
          ((<= (ram:dist2d tail p1) 0.05) (setq cur (append cur (list p2)) changed T))
          ((<= (ram:dist2d tail p2) 0.05) (setq cur (append cur (list p1)) changed T))
          ((<= (ram:dist2d head p1) 0.05) (setq cur (cons p2 cur) changed T))
          ((<= (ram:dist2d head p2) 0.05) (setq cur (cons p1 cur) changed T))
          (T (setq matched (cons seg matched)))
        )
      )
      (setq rem (reverse matched))
    )
    (setq chains (cons cur chains))
  )
  chains
)

(defun ram:srf-draw-surface ( / tris minZ maxZ majInt minInt lvl seg segs chains isMaj lay lblHt midIdx pMid pNext ang
                                srfStyle zFrac bandCol bandLay slopePct p0 p1 p2 dz1 dz2 dxy )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-SRF-TIN")
  (ram:clear-layer "RAM-SRF-MAJ")
  (ram:clear-layer "RAM-SRF-MIN")
  (ram:clear-layer "RAM-SRF-CLBL")
  (ram:clear-layer "RAM-SRF-BND")
  (ram:clear-layer "RAM-SRF-BAND-LOW")
  (ram:clear-layer "RAM-SRF-BAND-MID")
  (ram:clear-layer "RAM-SRF-BAND-HI")
  (ram:clear-layer "RAM-SRF-SLOPE")

  (setq srfStyle (ram:safe-str (ram:get 'surface 'style)))
  (if (= srfStyle "") (setq srfStyle "Standard 1m/5m (Topographic)"))

  (if (and (ram:get 'surface 'showBoundary) (>= (length (ram:get 'surface 'outerBoundary)) 3))
    (ram:draw-lwpoly (ram:get 'surface 'outerBoundary) "RAM-SRF-BND" T)
  )

  (setq tris (ram:get 'surface 'triangles))
  (if (= (length tris) 0)
    (princ "\n[RAM] No TIN triangles to draw.")
    (progn
      (setq minZ 1e12 maxZ -1e12)
      (foreach tr tris
        (foreach p tr
          (if (< (caddr p) minZ) (setq minZ (caddr p)))
          (if (> (caddr p) maxZ) (setq maxZ (caddr p)))
        )
      )

      (if (wcmatch (strcase srfStyle) "*SLOPE*")
        (progn
          (ram:ensure-layer "RAM-SRF-SLOPE" 1 "CONTINUOUS" 18)
          (foreach tr tris
            (setq p0 (nth 0 tr) p1 (nth 1 tr) p2 (nth 2 tr))
            (setq dz1 (abs (- (caddr p1) (caddr p0))))
            (setq dz2 (abs (- (caddr p2) (caddr p0))))
            (setq dxy (max 0.1 (max (ram:dist2d p0 p1) (ram:dist2d p0 p2))))
            (setq slopePct (* 100.0 (/ (max dz1 dz2) dxy)))
            (if (> slopePct 10.0)
              (ram:draw-3dface p0 p1 p2 "RAM-SRF-SLOPE")
              (if (ram:get 'surface 'showTin)
                (ram:draw-3dface p0 p1 p2 "RAM-SRF-TIN")
              )
            )
          )
        )
        (if (ram:get 'surface 'showTin)
          (foreach tr tris
            (ram:draw-3dface (nth 0 tr) (nth 1 tr) (nth 2 tr) "RAM-SRF-TIN")
          )
        )
      )

      (if (wcmatch (strcase srfStyle) "*ELEVATION*")
        (progn
          (ram:ensure-layer "RAM-SRF-BAND-LOW" 5 "CONTINUOUS" 18)
          (ram:ensure-layer "RAM-SRF-BAND-MID" 3 "CONTINUOUS" 18)
          (ram:ensure-layer "RAM-SRF-BAND-HI"  1 "CONTINUOUS" 18)
        )
      )

      (setq majInt (max 0.1 (ram:get 'surface 'majorInt)))
      (setq minInt (max 0.05 (ram:get 'surface 'minorInt)))
      (setq lblHt  (ram:text-ht 1.4))
      (setq lvl (* (fix (/ minZ minInt)) minInt))
      (while (<= lvl maxZ)
        (setq isMaj (< (abs (- lvl (* (fix (+ (/ lvl majInt) 0.5)) majInt))) 1e-4))
        (if (or (and isMaj (ram:get 'surface 'showMajor))
                (and (not isMaj) (ram:get 'surface 'showMinor)))
          (progn
            (if (wcmatch (strcase srfStyle) "*ELEVATION*")
              (progn
                (setq zFrac (/ (- lvl minZ) (max 0.01 (- maxZ minZ))))
                (setq bandLay
                  (cond
                    ((< zFrac 0.33) "RAM-SRF-BAND-LOW")
                    ((< zFrac 0.67) "RAM-SRF-BAND-MID")
                    (T              "RAM-SRF-BAND-HI")
                  )
                )
                (setq lay bandLay)
              )
              (setq lay (if isMaj "RAM-SRF-MAJ" "RAM-SRF-MIN"))
            )
            (setq segs '())
            (foreach tr tris
              (if (setq seg (ram:srf-contour-seg tr lvl))
                (setq segs (cons seg segs))
              )
            )
            (setq chains (ram:chain-segments segs))
            (foreach ch chains
              (ram:draw-lwpoly ch lay nil)
              (if (and isMaj (ram:get 'surface 'showLabels) (>= (length ch) 3))
                (progn
                  (setq midIdx (/ (length ch) 2))
                  (setq pMid (nth midIdx ch))
                  (setq pNext (nth (min (1- (length ch)) (1+ midIdx)) ch))
                  (setq ang (ram:angle2d pMid pNext))
                  (if (> (abs ang) (/ pi 2.0)) (setq ang (+ ang pi)))
                  (ram:draw-text pMid (rtos lvl 2 1) lblHt "RAM-SRF-CLBL" ang 1 2)
                )
              )
            )
          )
        )
        (setq lvl (+ lvl minInt))
      )
      (ram:clear-dirty 'contours)
      (princ (strcat "\n[RAM] Surface drawn (Style: " srfStyle ")."))
    )
  )
)

(defun ram:extract-poly-verts (ent / pts el )
  (setq pts '())
  (if ent
    (foreach el (entget ent)
      (if (= (car el) 10)
        (setq pts (cons (list (cadr el) (caddr el) 0.0) pts))
      )
    )
  )
  (reverse pts)
)

(defun ram:dlg-surface-manager ( / dclFile dclId grps gIdx styles sIdx act ent verts h pt z )
  (setq dclFile (ram:path "dcl/RAM_Surface.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_surface_manager" dclId)))
    (progn (alert "Failed to load RAM_Surface.dcl") nil)
    (progn
      (set_tile "ed_srf_name"   (ram:safe-str (ram:get 'surface 'name)))
      (set_tile "ed_maj_int"    (rtos (ram:get 'surface 'majorInt) 2 2))
      (set_tile "ed_min_int"    (rtos (ram:get 'surface 'minorInt) 2 2))
      (set_tile "ed_max_len"    (rtos (ram:get 'surface 'maxTriLen) 2 1))
      (set_tile "chk_tin"       (if (ram:get 'surface 'showTin) "1" "0"))
      (set_tile "chk_major"     (if (ram:get 'surface 'showMajor) "1" "0"))
      (set_tile "chk_minor"     (if (ram:get 'surface 'showMinor) "1" "0"))
      (set_tile "chk_clbl"      (if (ram:get 'surface 'showLabels) "1" "0"))
      (set_tile "chk_bnd"       (if (ram:get 'surface 'showBoundary) "1" "0"))
      (set_tile "txt_tri_count"
        (strcat "Triangles: " (itoa (length (ram:get 'surface 'triangles)))
                "  |  Breaklines: " (itoa (length (ram:get 'surface 'breaklines)))))

      (setq styles '("Standard 1m/5m (Topographic)"
                     "Detailed 0.5m/2.5m (Design)"
                     "Elevation Color Bands"
                     "Slope & Contours (Analysis)"))
      (start_list "pop_srf_style")
      (mapcar 'add_list styles)
      (end_list)
      (setq sIdx (vl-position (ram:get 'surface 'style) styles))
      (set_tile "pop_srf_style" (itoa (if sIdx sIdx 0)))

      (setq grps (mapcar 'car (ram:get 'groups 'list)))
      (start_list "pop_grp")
      (mapcar 'add_list grps)
      (end_list)
      (setq gIdx (vl-position (ram:get 'surface 'pointGroup) grps))
      (set_tile "pop_grp" (itoa (if gIdx gIdx 0)))

      (action_tile "pop_srf_style"
        "(cond
           ((= $value \"0\") (set_tile \"ed_maj_int\" \"5.00\")(set_tile \"ed_min_int\" \"1.00\")(set_tile \"chk_tin\" \"0\"))
           ((= $value \"1\") (set_tile \"ed_maj_int\" \"2.50\")(set_tile \"ed_min_int\" \"0.50\")(set_tile \"chk_tin\" \"0\"))
           ((= $value \"2\") (set_tile \"ed_maj_int\" \"2.00\")(set_tile \"ed_min_int\" \"0.50\")(set_tile \"chk_major\" \"1\")(set_tile \"chk_minor\" \"1\"))
           ((= $value \"3\") (set_tile \"ed_maj_int\" \"2.00\")(set_tile \"ed_min_int\" \"1.00\")(set_tile \"chk_tin\" \"1\"))
         )"
      )
      (action_tile "btn_create"  "(ram:srf-save-tiles grps styles)(done_dialog 1)")
      (action_tile "btn_rebuild" "(ram:srf-save-tiles grps styles)(done_dialog 2)")
      (action_tile "btn_query"   "(done_dialog 3)")
      (action_tile "btn_brk"     "(done_dialog 4)")
      (action_tile "btn_bnd"     "(done_dialog 5)")
      (action_tile "btn_hide"    "(done_dialog 6)")
      (action_tile "cancel"      "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (cond
        ((or (= act 1) (= act 2)) (ram:rebuild-surface))
        ((= act 3)
         (setq pt (getpoint "\nPick point in drawing to query TIN elevation: "))
         (if pt
           (if (setq z (ram:srf-get-elev (car pt) (cadr pt)))
             (alert (strcat "TIN Elevation = " (rtos z 2 3) " m"))
             (alert "Picked point is outside the TIN surface triangles.")
           )
         )
        )
        ((= act 4)
         (setq ent (car (entsel "\nSelect polyline breakline: ")))
         (if ent
           (progn
             (setq verts (ram:extract-poly-verts ent))
             (ram:set 'surface 'breaklines (cons verts (ram:get 'surface 'breaklines)))
             (setq h (ram:attach-object-reactor ent "BRK"))
             (if h (ram:set 'surface 'breaklineHandles (cons h (ram:get 'surface 'breaklineHandles))))
             (ram:mark-dirty 'surface)
             (if (fboundp 'ram:auto-sync-if-enabled) (ram:auto-sync-if-enabled))
             (princ "\n[RAM] Breakline registered with live reactor & edge constraint.")
           )
         )
        )
        ((= act 5)
         (setq ent (car (entsel "\nSelect closed outer boundary polyline: ")))
         (if ent
           (progn
             (ram:set 'surface 'outerBoundary (ram:extract-poly-verts ent))
             (ram:set 'surface 'outerBoundaryHandle (ram:attach-object-reactor ent "OBND"))
             (ram:mark-dirty 'surface)
             (if (fboundp 'ram:auto-sync-if-enabled) (ram:auto-sync-if-enabled))
             (princ "\n[RAM] Outer boundary set with live reactor.")
           )
         )
        )
        ((= act 6)
         (setq ent (car (entsel "\nSelect closed hide/void boundary polyline: ")))
         (if ent
           (progn
             (ram:set 'surface 'hideBoundary (ram:extract-poly-verts ent))
             (ram:mark-dirty 'surface)
             (if (fboundp 'ram:auto-sync-if-enabled) (ram:auto-sync-if-enabled))
             (princ "\n[RAM] Hide boundary set.")
           )
         )
        )
      )
    )
  )
)

(defun ram:srf-save-tiles (grps styles / )
  (ram:set 'surface 'name         (get_tile "ed_srf_name"))
  (ram:set 'surface 'pointGroup   (nth (atoi (get_tile "pop_grp")) grps))
  (if styles (ram:set 'surface 'style (nth (atoi (get_tile "pop_srf_style")) styles)))
  (ram:set 'surface 'majorInt     (ram:to-real (get_tile "ed_maj_int") 1.0))
  (ram:set 'surface 'minorInt     (ram:to-real (get_tile "ed_min_int") 0.2))
  (ram:set 'surface 'maxTriLen    (ram:to-real (get_tile "ed_max_len") 150.0))
  (ram:set 'surface 'showTin      (= (get_tile "chk_tin") "1"))
  (ram:set 'surface 'showMajor    (= (get_tile "chk_major") "1"))
  (ram:set 'surface 'showMinor    (= (get_tile "chk_minor") "1"))
  (ram:set 'surface 'showLabels   (= (get_tile "chk_clbl") "1"))
  (ram:set 'surface 'showBoundary (= (get_tile "chk_bnd") "1"))
)

;; Spot elevation & local slope labeler on TIN surface grid (command: RAMSPOT)
(defun ram:srf-spot-elev-grid (spacing / tris minX maxX minY maxY x y z zx zy slp ht count )
  (setq tris (ram:get 'surface 'triangles))
  (if (= (length tris) 0)
    (princ "\n[RAM] Build TIN surface first before plotting spot elevations.")
    (progn
      (ram:create-project-layers)
      (setq spacing (max 5.0 spacing))
      (setq ht (ram:text-ht 1.1))
      (setq minX 1e12 maxX -1e12 minY 1e12 maxY -1e12)
      (foreach tr tris
        (foreach p tr
          (if (< (car p) minX) (setq minX (car p)))
          (if (> (car p) maxX) (setq maxX (car p)))
          (if (< (cadr p) minY) (setq minY (cadr p)))
          (if (> (cadr p) maxY) (setq maxY (cadr p)))
        )
      )
      (setq count 0 y minY)
      (while (<= y maxY)
        (setq x minX)
        (while (<= x maxX)
          (setq z (ram:srf-get-elev x y))
          (if z
            (progn
              (setq zx (ram:srf-get-elev (+ x 1.0) y))
              (setq zy (ram:srf-get-elev x (+ y 1.0)))
              (setq slp
                (if (and zx zy)
                  (* 100.0 (sqrt (+ (expt (- zx z) 2) (expt (- zy z) 2))))
                  0.0
                )
              )
              (ram:draw-text (list x y 0.0)
                             (strcat (rtos z 2 2) "m (" (rtos slp 2 1) "%)")
                             ht "RAM-SRF-CLBL" 0.0 1 2)
              (setq count (1+ count))
            )
          )
          (setq x (+ x spacing))
        )
        (setq y (+ y spacing))
      )
      (princ (strcat "\n[RAM] Plotted " (itoa count) " spot elevation & slope labels."))
    )
  )
)

(defun c:RAMSPOT ( / sp )
  (setq sp (getreal "\nSpot elevation grid spacing (m) <50.0>: "))
  (if (not sp) (setq sp 50.0))
  (ram:with-undo '(lambda () (ram:srf-spot-elev-grid sp)))
  (princ)
)

(princ)
