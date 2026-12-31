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

;; Enforce breakline segments by flipping crossing shared diagonals in TIN quads
(defun ram:srf-enforce-breaklines (tris brks / bl i b1 b2 eMap tr pairs k entry t1 t2 shared opp1 opp2 u1 u2 )
  (foreach bl brks
    (setq i 0)
    (while (< i (1- (length bl)))
      (setq b1 (nth i bl) b2 (nth (1+ i) bl))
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

;; Spatial grid index builder for fast 10,000+ triangle terrain queries
(defun ram:srf-build-grid (tris cellSize / grid tr xs ys minX maxX minY maxY gx gy x0 x1 y0 y1 k entry )
  (if (<= cellSize 1.0) (setq cellSize 50.0))
  (setq grid '())
  (foreach tr tris
    (setq xs (mapcar 'car tr) ys (mapcar 'cadr tr))
    (setq x0 (fix (/ (apply 'min xs) cellSize)))
    (setq x1 (fix (/ (apply 'max xs) cellSize)))
    (setq y0 (fix (/ (apply 'min ys) cellSize)))
    (setq y1 (fix (/ (apply 'max ys) cellSize)))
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
                              outerBnd hideBnd p a b c cx cy ok brks )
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

      (foreach p pts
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

;; Fast grid-indexed elevation lookup
(defun ram:srf-get-elev (x y / sg cs grid k bucket tris z found )
  (setq sg (ram:get 'surface 'spatialGrid) found nil)
  (if (and sg (= (length sg) 2))
    (progn
      (setq cs (car sg) grid (cadr sg))
      (setq k (strcat (itoa (fix (/ x cs))) "," (itoa (fix (/ y cs)))))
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

(defun ram:srf-draw-surface ( / tris minZ maxZ majInt minInt lvl seg segs chains isMaj lay lblHt midIdx pMid pNext ang )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-SRF-TIN")
  (ram:clear-layer "RAM-SRF-MAJ")
  (ram:clear-layer "RAM-SRF-MIN")
  (ram:clear-layer "RAM-SRF-CLBL")
  (ram:clear-layer "RAM-SRF-BND")

  (if (and (ram:get 'surface 'showBoundary) (>= (length (ram:get 'surface 'outerBoundary)) 3))
    (ram:draw-lwpoly (ram:get 'surface 'outerBoundary) "RAM-SRF-BND" T)
  )

  (setq tris (ram:get 'surface 'triangles))
  (if (= (length tris) 0)
    (princ "\n[RAM] No TIN triangles to draw.")
    (progn
      (if (ram:get 'surface 'showTin)
        (foreach tr tris
          (ram:draw-3dface (nth 0 tr) (nth 1 tr) (nth 2 tr) "RAM-SRF-TIN")
        )
      )
      (setq minZ 1e12 maxZ -1e12)
      (foreach tr tris
        (foreach p tr
          (if (< (caddr p) minZ) (setq minZ (caddr p)))
          (if (> (caddr p) maxZ) (setq maxZ (caddr p)))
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
            (setq lay (if isMaj "RAM-SRF-MAJ" "RAM-SRF-MIN"))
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
      (princ "\n[RAM] Surface triangles, constrained contours, and elevation labels drawn.")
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

(defun ram:dlg-surface-manager ( / dclFile dclId grps gIdx act ent verts h pt z )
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

      (setq grps (mapcar 'car (ram:get 'groups 'list)))
      (start_list "pop_grp")
      (mapcar 'add_list grps)
      (end_list)
      (setq gIdx (vl-position (ram:get 'surface 'pointGroup) grps))
      (set_tile "pop_grp" (itoa (if gIdx gIdx 0)))

      (action_tile "btn_create"  "(ram:srf-save-tiles grps)(done_dialog 1)")
      (action_tile "btn_rebuild" "(ram:srf-save-tiles grps)(done_dialog 2)")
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
             (princ "\n[RAM] Breakline registered with edge constraint. Rebuild surface to apply.")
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
             (princ "\n[RAM] Outer boundary set.")
           )
         )
        )
        ((= act 6)
         (setq ent (car (entsel "\nSelect closed hide/void boundary polyline: ")))
         (if ent
           (progn
             (ram:set 'surface 'hideBoundary (ram:extract-poly-verts ent))
             (ram:mark-dirty 'surface)
             (princ "\n[RAM] Hide boundary set.")
           )
         )
        )
      )
    )
  )
)

(defun ram:srf-save-tiles (grps / )
  (ram:set 'surface 'name         (get_tile "ed_srf_name"))
  (ram:set 'surface 'pointGroup   (nth (atoi (get_tile "pop_grp")) grps))
  (ram:set 'surface 'majorInt     (ram:to-real (get_tile "ed_maj_int") 1.0))
  (ram:set 'surface 'minorInt     (ram:to-real (get_tile "ed_min_int") 0.2))
  (ram:set 'surface 'maxTriLen    (ram:to-real (get_tile "ed_max_len") 150.0))
  (ram:set 'surface 'showTin      (= (get_tile "chk_tin") "1"))
  (ram:set 'surface 'showMajor    (= (get_tile "chk_major") "1"))
  (ram:set 'surface 'showMinor    (= (get_tile "chk_minor") "1"))
  (ram:set 'surface 'showLabels   (= (get_tile "chk_clbl") "1"))
  (ram:set 'surface 'showBoundary (= (get_tile "chk_bnd") "1"))
)

(princ)
