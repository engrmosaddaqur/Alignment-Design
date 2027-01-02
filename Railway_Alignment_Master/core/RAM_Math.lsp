;;; ===========================================================================
;;; RAM_Math.lsp - Geometry Engine v1.0
;;;   - Asymmetric Cubic Parabola Transitions (Ls_in != Ls_out)
;;;   - Zero-Radius / Near-Zero-Deflection Guards
;;;   - Cant Equilibrium, Deficiency, Excess & Runoff Gradient (1 in N)
;;;   - Ray-casting Point-in-Polygon for Surface Boundaries
;;;   - Average-End-Area Earthwork Volumes & Protected Vertical Curves
;;; ===========================================================================

(defun ram:rad->deg (r) (* r (/ 180.0 pi)))
(defun ram:deg->rad (d) (* d (/ pi 180.0)))

(defun ram:dist2d (p1 p2)
  (sqrt (+ (expt (- (car p2) (car p1)) 2) (expt (- (cadr p2) (cadr p1)) 2)))
)

(defun ram:angle2d (p1 p2)
  (atan (- (cadr p2) (cadr p1)) (- (car p2) (car p1)))
)

(defun ram:norm-angle (a / )
  (while (<= a (- pi)) (setq a (+ a (* 2.0 pi))))
  (while (> a pi)      (setq a (- a (* 2.0 pi))))
  a
)

(defun ram:unit-vec (p1 p2 / d )
  (setq d (ram:dist2d p1 p2))
  (if (> d 1e-9)
    (list (/ (- (car p2) (car p1)) d) (/ (- (cadr p2) (cadr p1)) d))
    '(1.0 0.0)
  )
)

(defun ram:perp-vec (u side / )
  (list (* (- (cadr u)) side) (* (car u) side))
)

(defun ram:pt-add (p v s)
  (list (+ (car p) (* (car v) s)) (+ (cadr p) (* (cadr v) s)))
)

;; ---------------------------------------------------------------------------
;; Asymmetric Cubic Parabola Transition Curve Engine
;; Supports LsIn != LsOut and guards against R <= 0 or tiny deflection delta
;; ---------------------------------------------------------------------------
(defun ram:cubic-parabola-asym (R LsIn LsOut deltaRad /
                                th1 th2 X1 Y1 s1 k1 X2 Y2 s2 k2
                                halfD sinD cosD tanHalfD T1 T2 deltaC Lc valid )
  (setq LsIn  (max 0.0 (float LsIn)))
  (setq LsOut (max 0.0 (float LsOut)))
  (cond
    ((or (not R) (<= R 1e-3) (<= deltaRad 1e-4))
     (list
       (cons 'th1 0.0) (cons 'th2 0.0)
       (cons 'X1 0.0) (cons 'Y1 0.0) (cons 's1 0.0) (cons 'k1 0.0)
       (cons 'X2 0.0) (cons 'Y2 0.0) (cons 's2 0.0) (cons 'k2 0.0)
       (cons 'T1 0.0) (cons 'T2 0.0)
       (cons 'deltaC 0.0) (cons 'Lc 0.0) (cons 'valid nil)
     )
    )
    (T
     (setq th1 (if (> LsIn 0.0)  (/ LsIn  (* 2.0 R)) 0.0))
     (setq th2 (if (> LsOut 0.0) (/ LsOut (* 2.0 R)) 0.0))
     (setq X1  (if (> LsIn 0.0)  (* LsIn  (- 1.0 (/ (* th1 th1) 10.0))) 0.0))
     (setq Y1  (if (> LsIn 0.0)  (/ (* LsIn LsIn) (* 6.0 R)) 0.0))
     (setq s1  (if (> LsIn 0.0)  (/ (* LsIn LsIn) (* 24.0 R)) 0.0))
     (setq k1  (if (> LsIn 0.0)  (- X1 (* R (sin th1))) 0.0))

     (setq X2  (if (> LsOut 0.0) (* LsOut (- 1.0 (/ (* th2 th2) 10.0))) 0.0))
     (setq Y2  (if (> LsOut 0.0) (/ (* LsOut LsOut) (* 6.0 R)) 0.0))
     (setq s2  (if (> LsOut 0.0) (/ (* LsOut LsOut) (* 24.0 R)) 0.0))
     (setq k2  (if (> LsOut 0.0) (- X2 (* R (sin th2))) 0.0))

     (setq halfD (min (/ deltaRad 2.0) (- (/ pi 2.0) 1e-4)))
     (setq sinD (sin deltaRad))
     (setq cosD (cos deltaRad))
     (setq tanHalfD (/ (sin halfD) (cos halfD)))

     ;; Asymmetric tangent distances derived from displaced circle center
     (if (> sinD 1e-6)
       (progn
         (setq T1 (+ k1 (* (+ R s1) tanHalfD) (/ (- s2 s1) sinD)))
         (setq T2 (+ k2 (* (+ R s2) tanHalfD) (/ (- s1 s2) sinD)))
       )
       (progn
         (setq T1 (+ k1 (* (+ R s1) tanHalfD)))
         (setq T2 (+ k2 (* (+ R s2) tanHalfD)))
       )
     )
     (setq deltaC (- deltaRad th1 th2))
     (setq Lc (if (> deltaC 0.0) (* R deltaC) 0.0))
     (setq valid (and (>= deltaC 0.0) (>= T1 0.0) (>= T2 0.0)))

     (list
       (cons 'th1 th1) (cons 'th2 th2)
       (cons 'X1 X1) (cons 'Y1 Y1) (cons 's1 s1) (cons 'k1 k1)
       (cons 'X2 X2) (cons 'Y2 Y2) (cons 's2 s2) (cons 'k2 k2)
       (cons 'T1 T1) (cons 'T2 T2)
       (cons 'deltaC deltaC) (cons 'Lc Lc) (cons 'valid valid)
     )
    )
  )
)

;; Backwards-compatible symmetric wrapper
(defun ram:cubic-parabola-params (R Ls deltaRad / )
  (ram:cubic-parabola-asym R Ls Ls deltaRad)
)

;; Sample cubic parabola vertices y = x^3 / (6 * R * Ls)
(defun ram:sample-cubic-parabola (startPt uTan R Ls dir segs / uPerp i x y pts )
  (if (or (<= R 1e-3) (<= Ls 1e-3))
    (list startPt)
    (progn
      (setq uPerp (ram:perp-vec uTan dir))
      (setq pts '() i 0)
      (while (<= i segs)
        (setq x (* Ls (/ (float i) (float segs))))
        (setq y (/ (* x x x) (* 6.0 R Ls)))
        (setq pts (cons (ram:pt-add (ram:pt-add startPt uTan x) uPerp y) pts))
        (setq i (1+ i))
      )
      (reverse pts)
    )
  )
)

;; ---------------------------------------------------------------------------
;; Exact Clothoid (Euler Spiral) Transition Engine (Fresnel Power Series)
;; Parameter A^2 = R * Ls; deflection theta(s) = s^2 / (2 * R * Ls)
;; ---------------------------------------------------------------------------
(defun ram:clothoid-fresnel (s R Ls / th th2 th3 th4 x y )
  (if (or (<= R 1e-3) (<= Ls 1e-3) (<= s 0.0))
    '(0.0 0.0 0.0)
    (progn
      (setq th  (/ (* s s) (* 2.0 R Ls)))
      (setq th2 (* th th))
      (setq th3 (* th2 th))
      (setq th4 (* th2 th2))
      ;; 5-term Fresnel series: exact to sub-millimetre for railway spirals
      (setq x (* s (+ 1.0
                      (- (/ th2 10.0))
                      (/ th4 216.0)
                      (- (/ (* th4 th2) 9360.0)))))
      (setq y (* s th (+ (/ 1.0 3.0)
                         (- (/ th2 42.0))
                         (/ th4 1320.0)
                         (- (/ (* th4 th2) 75600.0)))))
      (list x y th)
    )
  )
)

(defun ram:clothoid-asym (R LsIn LsOut deltaRad /
                          f1 f2 th1 th2 X1 Y1 s1 k1 X2 Y2 s2 k2
                          halfD sinD tanHalfD T1 T2 deltaC Lc valid )
  (setq LsIn  (max 0.0 (float LsIn)))
  (setq LsOut (max 0.0 (float LsOut)))
  (cond
    ((or (not R) (<= R 1e-3) (<= deltaRad 1e-4))
     (list
       (cons 'th1 0.0) (cons 'th2 0.0)
       (cons 'X1 0.0) (cons 'Y1 0.0) (cons 's1 0.0) (cons 'k1 0.0)
       (cons 'X2 0.0) (cons 'Y2 0.0) (cons 's2 0.0) (cons 'k2 0.0)
       (cons 'T1 0.0) (cons 'T2 0.0)
       (cons 'deltaC 0.0) (cons 'Lc 0.0) (cons 'valid nil)
     )
    )
    (T
     (if (> LsIn 0.0)
       (progn
         (setq f1  (ram:clothoid-fresnel LsIn R LsIn))
         (setq X1  (nth 0 f1) Y1 (nth 1 f1) th1 (nth 2 f1))
         (setq s1  (- Y1 (* R (- 1.0 (cos th1)))))
         (setq k1  (- X1 (* R (sin th1))))
       )
       (setq X1 0.0 Y1 0.0 th1 0.0 s1 0.0 k1 0.0)
     )
     (if (> LsOut 0.0)
       (progn
         (setq f2  (ram:clothoid-fresnel LsOut R LsOut))
         (setq X2  (nth 0 f2) Y2 (nth 1 f2) th2 (nth 2 f2))
         (setq s2  (- Y2 (* R (- 1.0 (cos th2)))))
         (setq k2  (- X2 (* R (sin th2))))
       )
       (setq X2 0.0 Y2 0.0 th2 0.0 s2 0.0 k2 0.0)
     )

     (setq halfD (min (/ deltaRad 2.0) (- (/ pi 2.0) 1e-4)))
     (setq sinD (sin deltaRad))
     (setq tanHalfD (/ (sin halfD) (cos halfD)))
     (if (> sinD 1e-6)
       (progn
         (setq T1 (+ k1 (* (+ R s1) tanHalfD) (/ (- s2 s1) sinD)))
         (setq T2 (+ k2 (* (+ R s2) tanHalfD) (/ (- s1 s2) sinD)))
       )
       (progn
         (setq T1 (+ k1 (* (+ R s1) tanHalfD)))
         (setq T2 (+ k2 (* (+ R s2) tanHalfD)))
       )
     )
     (setq deltaC (- deltaRad th1 th2))
     (setq Lc (if (> deltaC 0.0) (* R deltaC) 0.0))
     (setq valid (and (>= deltaC 0.0) (>= T1 0.0) (>= T2 0.0)))
     (list
       (cons 'th1 th1) (cons 'th2 th2)
       (cons 'X1 X1) (cons 'Y1 Y1) (cons 's1 s1) (cons 'k1 k1)
       (cons 'X2 X2) (cons 'Y2 Y2) (cons 's2 s2) (cons 'k2 k2)
       (cons 'T1 T1) (cons 'T2 T2)
       (cons 'deltaC deltaC) (cons 'Lc Lc) (cons 'valid valid)
     )
    )
  )
)

;; Sample exact Clothoid (Euler Spiral) points along arc-length s in [0..Ls]
(defun ram:sample-clothoid (startPt uTan R Ls dir segs / uPerp i s xy pts )
  (if (or (<= R 1e-3) (<= Ls 1e-3))
    (list startPt)
    (progn
      (setq uPerp (ram:perp-vec uTan dir))
      (setq pts '() i 0)
      (while (<= i segs)
        (setq s (* Ls (/ (float i) (float segs))))
        (setq xy (ram:clothoid-fresnel s R Ls))
        (setq pts (cons (ram:pt-add (ram:pt-add startPt uTan (nth 0 xy)) uPerp (nth 1 xy)) pts))
        (setq i (1+ i))
      )
      (reverse pts)
    )
  )
)

(defun ram:sample-arc (center R ang1 ang2 dir segs / sweep i a pts )
  (setq sweep (ram:norm-angle (- ang2 ang1)))
  (if (and (> dir 0) (< sweep 0.0)) (setq sweep (+ sweep (* 2.0 pi))))
  (if (and (< dir 0) (> sweep 0.0)) (setq sweep (- sweep (* 2.0 pi))))
  (setq pts '() i 0)
  (while (<= i segs)
    (setq a (+ ang1 (* sweep (/ (float i) (float segs)))))
    (setq pts (cons (list (+ (car center) (* R (cos a))) (+ (cadr center) (* R (sin a)))) pts))
    (setq i (1+ i))
  )
  (reverse pts)
)

;; ---------------------------------------------------------------------------
;; Cant & Runoff Gradient Engine (BG / MG / Dual Gauge)
;; Ce (mm) = (G_eff * V^2) / (127 * R)
;; Cant Gradient denom = (Ls * 1000) / Ca   [1 in N]
;; ---------------------------------------------------------------------------
(defun ram:calc-cant-grad (Ca Ls / )
  (if (and (> Ca 0.1) (> Ls 0.1))
    (/ (* Ls 1000.0) Ca)
    0.0
  )
)

(defun ram:calc-cant (G_eff V_kmh R Ca LsIn maxCant maxCd maxCx gradLimit / Ce Cd Cx gradDen status )
  (if (or (not R) (<= R 0.0))
    (list
      (cons 'Ce 0.0) (cons 'Ca 0.0) (cons 'Cd 0.0) (cons 'Cx 0.0)
      (cons 'gradDen 0.0) (cons 'status "TANGENT")
    )
    (progn
      (setq Ce (/ (* G_eff V_kmh V_kmh) (* 127.0 R)))
      (setq Cd (max 0.0 (- Ce Ca)))
      (setq Cx (max 0.0 (- Ca Ce)))
      (setq gradDen (ram:calc-cant-grad Ca LsIn))
      (setq status
        (cond
          ((> Ca maxCant) "FAIL: Actual Cant > Limit")
          ((> Cd maxCd)   "FAIL: Cant Deficiency > Limit")
          ((> Cx maxCx)   "FAIL: Cant Excess > Limit")
          ((and (> gradDen 0.0) (> gradLimit 0.0) (< gradDen gradLimit))
           (strcat "FAIL: Cant Grad 1:" (rtos gradDen 2 0) " steeper than 1:" (rtos gradLimit 2 0)))
          (T "OK")
        )
      )
      (list
        (cons 'Ce Ce) (cons 'Ca Ca) (cons 'Cd Cd) (cons 'Cx Cx)
        (cons 'gradDen gradDen) (cons 'status status)
      )
    )
  )
)

;; ---------------------------------------------------------------------------
;; Point-in-Polygon (Ray Casting) for Outer & Hide Surface Boundaries
;; ---------------------------------------------------------------------------
(defun ram:point-in-poly-p (pt poly / px py inside n i j xi yi xj yj inter )
  (setq n (length poly))
  (if (< n 3)
    nil
    (progn
      (setq px (car pt) py (cadr pt) inside nil i 0 j (1- n))
      (while (< i n)
        (setq xi (car (nth i poly)) yi (cadr (nth i poly)))
        (setq xj (car (nth j poly)) yj (cadr (nth j poly)))
        (setq inter
          (and (or (and (> yi py) (<= yj py)) (and (> yj py) (<= yi py)))
               (< px (+ xi (* (/ (- xj xi) (max 1e-12 (- yj yi))) (- py yi)))))
        )
        ;; Handle negative denominator properly
        (if (or (and (> yi py) (<= yj py)) (and (> yj py) (<= yi py)))
          (if (< px (+ xi (* (/ (- xj xi) (- yj yi)) (- py yi))))
            (setq inside (not inside))
          )
        )
        (setq j i i (1+ i))
      )
      inside
    )
  )
)

;; ---------------------------------------------------------------------------
;; Barycentric Point-in-Triangle Elevation Query
;; ---------------------------------------------------------------------------
(defun ram:interp-triangle-z (x y p1 p2 p3 / x1 y1 z1 x2 y2 z2 x3 y3 z3 det l1 l2 l3 )
  (setq x1 (car p1) y1 (cadr p1) z1 (caddr p1))
  (setq x2 (car p2) y2 (cadr p2) z2 (caddr p2))
  (setq x3 (car p3) y3 (cadr p3) z3 (caddr p3))
  (setq det (+ (* (- y2 y3) (- x1 x3)) (* (- x3 x2) (- y1 y3))))
  (if (< (abs det) 1e-9)
    nil
    (progn
      (setq l1 (/ (+ (* (- y2 y3) (- x x3)) (* (- x3 x2) (- y y3))) det))
      (setq l2 (/ (+ (* (- y3 y1) (- x x3)) (* (- x1 x3) (- y y3))) det))
      (setq l3 (- 1.0 l1 l2))
      (if (and (>= l1 -1e-4) (>= l2 -1e-4) (>= l3 -1e-4))
        (+ (* l1 z1) (* l2 z2) (* l3 z3))
        nil
      )
    )
  )
)

;; ---------------------------------------------------------------------------
;; Protected Vertical Alignment Parabolic Curve Helpers
;; ---------------------------------------------------------------------------
(defun ram:vcurve-elev (bvcElev g1 g2 L x / )
  (if (<= L 1e-6)
    (+ bvcElev (* g1 x))
    (+ bvcElev (* g1 x) (* (/ (- g2 g1) (* 2.0 L)) x x))
  )
)

(defun ram:vcurve-grad (g1 g2 L x / )
  (if (<= L 1e-6)
    g1
    (+ g1 (* (/ (- g2 g1) L) x))
  )
)

;; Average-end-area earthwork volume (m3)
(defun ram:calc-end-area-vol (a1 a2 dist / )
  (* 0.5 (+ (max 0.0 a1) (max 0.0 a2)) (max 0.0 dist))
)

;; Prismoidal earthwork volume (m3): V = L/6 * (A1 + 4*Am + A2)
(defun ram:calc-prismoidal-vol (a1 am a2 dist / )
  (* (/ (max 0.0 dist) 6.0) (+ (max 0.0 a1) (* 4.0 (max 0.0 am)) (max 0.0 a2)))
)

;; True mathematical floor (handles negative coordinates accurately)
(defun ram:floor (x / ix )
  (setq ix (fix x))
  (if (and (< x 0.0) (/= x (float ix)))
    (1- ix)
    ix
  )
)

;; Linear interpolation between (x1, y1) and (x2, y2)
(defun ram:lerp (x1 y1 x2 y2 x / )
  (if (< (abs (- x2 x1)) 1e-12)
    y1
    (+ y1 (* (- y2 y1) (/ (- x x1) (- x2 x1))))
  )
)

;; Shoelace formula for exact 2D polygon area (always >= 0)
(defun ram:calc-polygon-area (pts / n i j p1 p2 sum )
  (setq n (length pts))
  (if (< n 3)
    0.0
    (progn
      (setq sum 0.0 i 0)
      (while (< i n)
        (setq j (rem (1+ i) n))
        (setq p1 (nth i pts) p2 (nth j pts))
        (setq sum (+ sum (- (* (car p1) (cadr p2)) (* (car p2) (cadr p1)))))
        (setq i (1+ i))
      )
      (* 0.5 (abs sum))
    )
  )
)

;; Maximum permissible speed on curve (km/h): V = sqrt(127 * R * (Ca + Cd_max) / G_eff)
(defun ram:calc-vmax-kmh (G_eff R Ca maxCd / )
  (if (or (<= G_eff 0.0) (<= R 0.0) (<= (+ Ca maxCd) 0.0))
    0.0
    (sqrt (/ (* 127.0 R (+ Ca maxCd)) G_eff))
  )
)

;; Apply station equations: returns adjusted displayed station given raw distance
;; eqs = list of (rawBackSta aheadSta label) sorted by rawBackSta ascending
(defun ram:sta-apply-equation (rawSta eqs / shift eq )
  (setq shift 0.0)
  (foreach eq eqs
    (if (>= rawSta (nth 0 eq))
      (setq shift (- (nth 1 eq) (nth 0 eq)))
    )
  )
  (+ rawSta shift)
)

;; Format chainage with active station equations (if any)
(defun ram:fmt-chainage-eq (rawSta prec / eqs )
  (setq eqs (if (fboundp 'ram:get) (ram:get 'halign 'stationEquations) '()))
  (if (and eqs (> (length eqs) 0))
    (ram:fmt-chainage (ram:sta-apply-equation rawSta eqs) prec)
    (ram:fmt-chainage rawSta prec)
  )
)

;; Degree of curve (30.5m chord railway convention): D = 1750 / R
(defun ram:calc-degree-of-curve (R / )
  (if (and R (> R 1e-3)) (/ 1750.0 R) 0.0)
)

;; Grade compensation on curves (%): BG = 0.04% * D, MG = 0.03% * D, SG = 0.035% * D
(defun ram:calc-grade-comp-pct (R gaugeMode / D rate )
  (if (or (not R) (<= R 1e-3))
    0.0
    (progn
      (setq D (ram:calc-degree-of-curve R))
      (setq rate
        (cond
          ((= gaugeMode "MG") 0.03)
          ((= gaugeMode "SG") 0.035)
          (T 0.04)
        )
      )
      (* rate D)
    )
  )
)

;; ---------------------------------------------------------------------------
;; Bangladesh Railway (BRWWM 2013 / BRLWRM 2013) Track Design Formulas
;; Ref: Conventional Railway Track Construction Guide Book (Md. Mosaddaqur)
;; ---------------------------------------------------------------------------

;; Eq. 4.4: Desirable transition length (m) = max(0.008*Ca*Vm, 0.008*Cd*Vm, 0.72*Ca)
;; rounded up to the next convenient 5 m increment.
(defun ram:br-recommended-ls (Ca Cd Vm / l1 l2 l3 raw )
  (setq l1 (* 0.008 (max 0.0 Ca) (max 0.0 Vm)))
  (setq l2 (* 0.008 (max 0.0 Cd) (max 0.0 Vm)))
  (setq l3 (* 0.72  (max 0.0 Ca)))
  (setq raw (max l1 l2 l3))
  (if (<= raw 0.0)
    0.0
    (* 5.0 (float (if (= raw (* 5.0 (float (fix (/ raw 5.0)))))
                    (fix (/ raw 5.0))
                    (1+ (fix (/ raw 5.0))))))
  )
)

;; Eq. 4.2 (BG): V = 0.27 * sqrt(R * (Ca + Cd))
;; Eq. 4.3 (MG): V = 0.344 * sqrt(R * (Ca + Cd))
(defun ram:br-safe-speed (R Ca Cd gaugeMode / coeff )
  (if (or (not R) (<= R 0.0) (<= (+ Ca Cd) 0.0))
    0.0
    (progn
      (setq coeff (if (= (strcase (ram:safe-str gaugeMode)) "MG") 0.344 0.27))
      (* coeff (sqrt (* R (+ Ca Cd))))
    )
  )
)

;; Ch. 6.1: Rail joining system selection based on curve radius (m)
(defun ram:br-rail-join-type (R / )
  (cond
    ((or (not R) (<= R 0.0) (>= R 880.0)) "LWR")
    ((>= R 440.0)                         "SWR")
    (T                                    "Fish-Plated")
  )
)

;; Eq. 6.1: Thermal force in restrained rail (kN) = E * A * alpha * dT / 1000
;; Default A = 7670 mm2 (60E1 rail -> ~18.56 kN/degC)
(defun ram:br-lwr-thermal-kn (dT areaMm2 / A )
  (setq A (if (and areaMm2 (> areaMm2 0.0)) (float areaMm2) 7670.0))
  (/ (* 210000.0 A 0.00001152 (float dT)) 1000.0)
)

;; Ch. 4.3.2: Equivalent MG cant (mm) induced by BG cant on Dual Gauge common plane
(defun ram:br-dg-mg-cant (bgCa / )
  (* (float bgCa) (/ 1072.0 1750.0))
)

;; Ch. 5.3.1: Turnout diverging route speed (km/h): 1:12 -> 30, 1:8.5 -> 15
(defun ram:br-turnout-speed (denom / )
  (if (and denom (>= (float denom) 11.5)) 30.0 15.0)
)

;; Eq. 6.4: LWR tensor destressing extension (mm) = L * alpha * (t0 - tp) * 1000
(defun ram:br-lwr-destress-ext (lenM t0 tp / )
  (* (max 0.0 (float lenM)) 0.00001152 (- (float t0) (float tp)) 1000.0)
)

;; Lookup helper for *RAM:BR-STANDARDS*
(defun ram:br-std (key fallback / pair )
  (setq pair (if (boundp '*RAM:BR-STANDARDS*) (assoc key *RAM:BR-STANDARDS*) nil))
  (if pair (cdr pair) fallback)
)

;; Detect whether gauge mode represents Dual Gauge ("Dual Gauge" or "DG")
(defun ram:is-dual-gauge-p (gMode / s )
  (setq s (strcase (ram:safe-str gMode)))
  (or (= s "DG") (= s "DUAL GAUGE"))
)

(princ)
