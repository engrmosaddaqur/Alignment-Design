;;; ===========================================================================
;;; 13_Structures.lsp - Module 13: Bridges, Culverts, Crossings & Turnouts
;;; Plots attributed AutoCAD blocks (LT-safe pure entmake) oriented along
;;; alignment azimuth on Plan View, auto-projects markers onto Profile View,
;;; and computes turnout fouling-point offset distance.
;;; ===========================================================================

(defun ram:str-block-name (sType / )
  (cond
    ((= sType "Bridge")         "RAM_BRG")
    ((= sType "Culvert")        "RAM_CULV")
    ((= sType "Level Crossing") "RAM_LC")
    ((= sType "Turnout")        "RAM_TO")
    ((= sType "Trap Switch")    "RAM_TO")
    ((= sType "Static Switch")  "RAM_TO")
    (T                          "RAM_STN")
  )
)

;; Compute fouling point distance behind turnout crossing (m)
;; Typical approximation: trackCenters / sin(crossingAngle)
(defun ram:str-fouling-point (trackSpacing crossingDenom / )
  (if (or (<= trackSpacing 0.0) (<= crossingDenom 0.0))
    0.0
    (* trackSpacing (sqrt (1+ (* crossingDenom crossingDenom))))
  )
)

;; Draw parametric railway Turnout / Trap Switch / Static Switch geometry & fouling point mark
(defun ram:str-draw-turnout-geometry (insPt azRad span trackSpacing sType remStr / denom leadLen divAng xEnd yEnd
                                                                                   cA sA gPt fpDist fpPt fpPerp
                                                                                   remUp isLH variantTag tagTxt signDir trapEnd )
  (setq denom   (if (and span (> span 0.0) (<= span 30.0)) 8.5 12.0))
  (setq leadLen (cond
                  ((= sType "Trap Switch") (if (and span (> span 0.0) (<= span 8.0)) 6.4 10.125))
                  ((= sType "Static Switch") 18.0)
                  ((= denom 8.5) 26.8)
                  (T 39.2)))
  (setq remUp (strcase (ram:safe-str remStr)))
  (setq isLH (wcmatch remUp "*LH*,*LEFT*"))
  (setq signDir (if isLH 1.0 -1.0))
  (setq variantTag (cond
                     ((wcmatch remUp "*D-VAR*,*D VAR*,*D-*") " D-var")
                     ((wcmatch remUp "*T-VAR*,*T VAR*,*T-*") " T-var")
                     (T "")))
  (setq divAng  (* signDir (atan (/ 1.0 denom))))
  (setq cA (cos azRad) sA (sin azRad))
  (setq xEnd (+ (car insPt) (* leadLen (cos (+ azRad divAng)))))
  (setq yEnd (+ (cadr insPt) (* leadLen (sin (+ azRad divAng)))))
  ;; Main through centerline tick & diverging lead line
  (ram:draw-line insPt (list (+ (car insPt) (* leadLen cA)) (+ (cadr insPt) (* leadLen sA)) 0.0) "RAM-STRUCT-BLK")
  (ram:draw-line insPt (list xEnd yEnd 0.0) "RAM-STRUCT-BLK")
  (cond
    ((= sType "Trap Switch")
     ;; BR Ch. 5.3.2: earth trap behind trap switch sloped up at 10% over 20 m
     (setq trapEnd (list (+ xEnd (* 20.0 (cos (+ azRad divAng))))
                         (+ yEnd (* 20.0 (sin (+ azRad divAng)))) 0.0))
     (ram:draw-line (list xEnd yEnd 0.0) trapEnd "RAM-DETAIL-BR")
     (ram:draw-text (list (+ xEnd 0.5) (+ yEnd 0.5) 0.0)
                    (strcat "TRAP SW " (if isLH "LH" "RH") " (" (rtos leadLen 2 2) "m) EARTH TRAP 10%/20m")
                    (ram:text-ht 1.0) "RAM-STRUCT-BLK" azRad 0 0)
    )
    ((= sType "Static Switch")
     ;; BR Ch. 5.3.3: fixed frog, no moving blades
     (ram:draw-text (list (+ xEnd 0.5) (+ yEnd 0.5) 0.0)
                    (strcat "STATIC SW " (if isLH "LH" "RH") " FIXED FROG")
                    (ram:text-ht 1.0) "RAM-STRUCT-BLK" azRad 0 0)
    )
    (T
     ;; Fouling point mark behind crossing
     (setq fpDist (ram:str-fouling-point (if (and trackSpacing (> trackSpacing 0.0)) trackSpacing 4.725) denom))
     (setq gPt    (list (+ (car insPt) (* fpDist cA)) (+ (cadr insPt) (* fpDist sA)) 0.0))
     (setq fpPerp (list (- sA) cA))
     (setq fpPt   (list (+ (car gPt) (* (car fpPerp) 1.5)) (+ (cadr gPt) (* (cadr fpPerp) 1.5)) 0.0))
     (ram:draw-line (list (- (car gPt) (* (car fpPerp) 1.5)) (- (cadr gPt) (* (cadr fpPerp) 1.5)) 0.0) fpPt "RAM-STRUCT-BLK")
     (setq tagTxt (strcat "TO 1:" (rtos denom 2 (if (= denom 8.5) 1 0)) " "
                          (if isLH "LH" "RH") variantTag " FP=" (rtos fpDist 2 1) "m"))
     (ram:draw-text (list (+ (car fpPt) 0.5) (+ (cadr fpPt) 0.5) 0.0)
                    tagTxt (ram:text-ht 1.1) "RAM-STRUCT-BLK" azRad 0 0)
    )
  )
)

(defun ram:str-draw-on-plan ( / listStr pt ht azRad sc blk info denom )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-STRUCT-BLK")
  (setq listStr (ram:get 'structures 'list))
  (setq ht (ram:text-ht 1.4))
  (setq sc (/ ht 1.2))
  (foreach st listStr
    (setq pt (ram:ha-point-at-sta (nth 2 st)))
    (if pt
      (progn
        (setq azRad (ram:deg->rad (nth 2 pt)))
        (setq blk (ram:str-block-name (nth 1 st)))
        (setq denom (if (and (numberp (nth 3 st)) (> (nth 3 st) 0.0) (<= (nth 3 st) 30.0)) 8.5 12.0))
        (setq info
          (strcat "Span=" (rtos (nth 3 st) 2 1) "m Inv=" (rtos (nth 4 st) 2 2) "m"
                  (if (= (nth 1 st) "Turnout")
                    (strcat " 1:" (rtos denom 2 (if (= denom 8.5) 1 0))
                            " FP=" (rtos (ram:str-fouling-point (ram:get 'project 'doubleTrackSpacing) denom) 2 1) "m")
                    "")))
        (ram:draw-struct-block
          blk (nth 1 st)
          (list (nth 0 pt) (nth 1 pt) 0.0)
          azRad sc
          (nth 0 st)
          (ram:fmt-chainage-eq (nth 2 st) 1)
          info
          "RAM-STRUCT-BLK"
        )
        (if (member (nth 1 st) '("Turnout" "Trap Switch" "Static Switch"))
          (ram:str-draw-turnout-geometry
            (list (nth 0 pt) (nth 1 pt) 0.0)
            azRad (nth 3 st) (ram:get 'project 'doubleTrackSpacing)
            (nth 1 st) (nth 6 st))
        )
      )
    )
  )
  (ram:str-draw-on-profile)
  (princ (strcat "\n[RAM] Plotted " (itoa (length listStr)) " attributed structure block(s) on Plan & Profile."))
)

;; Draw registered structure vertical lines & invert markers onto Profile View (no clear)
(defun ram:str-draw-on-profile-entities ( / profPt px py datum vScale startSta samples minZ maxZ topY listStr x yInv ht )
  (setq profPt (ram:get 'profile 'insertPt))
  (setq samples (ram:get 'profile 'samples))
  (setq listStr (ram:get 'structures 'list))
  (if (and profPt (> (length listStr) 0) (> (length samples) 0))
    (progn
      (setq px (car profPt) py (cadr profPt))
      (setq datum (ram:get 'profile 'datumValue))
      (setq vScale (/ (ram:get 'profile 'hScale) (max 1.0 (ram:get 'profile 'vScale))))
      (setq startSta (nth 0 (car samples)))
      (setq maxZ (apply 'max (mapcar '(lambda (s) (max (nth 1 s) (nth 2 s))) samples)))
      (setq topY (+ py (* (- maxZ datum -4.0) vScale)))
      (setq ht (ram:text-ht 1.4))
      (foreach st listStr
        (setq x (+ px (- (nth 2 st) startSta)))
        (setq yInv (+ py (* (- (nth 4 st) datum) vScale)))
        (ram:draw-line (list x py 0.0) (list x topY 0.0) "RAM-STRUCT-MRK")
        (if (> (nth 4 st) 0.0)
          (ram:draw-symbol-diamond (list x yInv 0.0) (* ht 0.9) "RAM-STRUCT-MRK")
        )
        (ram:draw-text (list (+ x 0.8) (+ topY (* ht 0.5)) 0.0)
                       (strcat (nth 0 st) " (" (nth 1 st) ")")
                       ht "RAM-STRUCT-MRK" (/ pi 2.0) 0 0)
      )
    )
  )
)

;; Auto-project registered structure vertical lines & invert markers onto Profile View
(defun ram:str-draw-on-profile ( / )
  (if (and (ram:get 'profile 'insertPt) (> (length (ram:get 'structures 'list)) 0) (ram:get 'profile 'samples))
    (progn
      (ram:clear-layer "RAM-STRUCT-MRK")
      (ram:str-draw-on-profile-entities)
    )
  )
)

(defun ram:dlg-structures ( / dclFile dclId listStr act idx sId sType sSta sSpan sInv sSkew sRem updated types tIdx )
  (setq dclFile (ram:path "dcl/RAM_Structures.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_structures" dclId)))
    (progn (alert "Failed to load RAM_Structures.dcl") nil)
    (progn
      (setq listStr (ram:get 'structures 'list))
      (setq types '("Bridge" "Culvert" "Level Crossing" "Turnout" "Trap Switch" "Static Switch" "Station"))
      (start_list "pop_str_type")
      (mapcar 'add_list types)
      (end_list)
      (set_tile "pop_str_type" "0")

      (start_list "lst_structs")
      (foreach st listStr
        (add_list (strcat (nth 0 st) " | " (nth 1 st) " | " (ram:fmt-chainage-eq (nth 2 st) 2)
                          " | Span=" (rtos (nth 3 st) 2 1) "m | Inv=" (rtos (nth 4 st) 2 2) "m"))
      )
      (end_list)

      (if (> (length listStr) 0)
        (progn
          (setq idx 0)
          (set_tile "lst_structs" "0")
          (set_tile "ed_str_id"   (nth 0 (car listStr)))
          (set_tile "ed_str_sta"  (ram:fmt-chainage-eq (nth 2 (car listStr)) 3))
          (set_tile "ed_str_span" (rtos (nth 3 (car listStr)) 2 2))
          (set_tile "ed_str_inv"  (rtos (nth 4 (car listStr)) 2 3))
          (set_tile "ed_str_skew" (rtos (nth 5 (car listStr)) 2 1))
          (set_tile "ed_str_rem"  (ram:safe-str (nth 6 (car listStr))))
          (setq tIdx (vl-position (nth 1 (car listStr)) types))
          (set_tile "pop_str_type" (itoa (if tIdx tIdx 0)))
        )
      )

      (action_tile "btn_add"
        "(setq sId (get_tile \"ed_str_id\")
               sType (nth (atoi (get_tile \"pop_str_type\")) types)
               sSta (ram:parse-chainage (get_tile \"ed_str_sta\"))
               sSpan (ram:to-real (get_tile \"ed_str_span\") 0.0)
               sInv (ram:to-real (get_tile \"ed_str_inv\") 0.0)
               sSkew (ram:to-real (get_tile \"ed_str_skew\") 0.0)
               sRem (get_tile \"ed_str_rem\"))
         (done_dialog 1)"
      )
      (action_tile "btn_update"
        "(setq idx (atoi (get_tile \"lst_structs\"))
               sId (get_tile \"ed_str_id\")
               sType (nth (atoi (get_tile \"pop_str_type\")) types)
               sSta (ram:parse-chainage (get_tile \"ed_str_sta\"))
               sSpan (ram:to-real (get_tile \"ed_str_span\") 0.0)
               sInv (ram:to-real (get_tile \"ed_str_inv\") 0.0)
               sSkew (ram:to-real (get_tile \"ed_str_skew\") 0.0)
               sRem (get_tile \"ed_str_rem\"))
         (done_dialog 2)"
      )
      (action_tile "btn_del"  "(setq idx (atoi (get_tile \"lst_structs\")))(done_dialog 3)")
      (action_tile "btn_plot" "(done_dialog 4)")
      (action_tile "cancel"   "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (cond
        ((= act 1)
         (if (> (strlen sId) 0)
           (progn
             (ram:set 'structures 'list (append listStr (list (list sId sType sSta sSpan sInv sSkew sRem))))
             (ram:mark-dirty 'structures)
             (if (and (fboundp 'ram:dyn-auto-enabled-p) (ram:dyn-auto-enabled-p))
               (ram:sync-dirty)
               (ram:with-undo 'ram:str-draw-on-plan)
             )
           )
         )
        )
        ((= act 2)
         (setq updated (list sId sType sSta sSpan sInv sSkew sRem))
         (ram:set 'structures 'list (subst updated (nth idx listStr) listStr))
         (ram:mark-dirty 'structures)
         (if (and (fboundp 'ram:dyn-auto-enabled-p) (ram:dyn-auto-enabled-p))
           (ram:sync-dirty)
           (ram:with-undo 'ram:str-draw-on-plan)
         )
        )
        ((= act 3)
         (ram:set 'structures 'list (ram:remove-nth idx listStr))
         (ram:mark-dirty 'structures)
         (if (and (fboundp 'ram:dyn-auto-enabled-p) (ram:dyn-auto-enabled-p))
           (ram:sync-dirty)
           (ram:with-undo 'ram:str-draw-on-plan)
         )
        )
        ((= act 4) (ram:with-undo 'ram:str-draw-on-plan))
      )
    )
  )
)

;; Find nearest alignment chainage to picked XY point (2m coarse + 0.1m refine)
(defun ram:str-nearest-sta (px py / elems s0 sEnd s bestSta bestD p d )
  (setq elems (ram:get 'halign 'elements))
  (if (= (length elems) 0)
    nil
    (progn
      (setq s0 (float (ram:get 'halign 'startChainage)))
      (setq sEnd (float (cdr (assoc 'endSta (last elems)))))
      (setq s s0 bestSta s0 bestD 1e18)
      (while (<= s sEnd)
        (setq p (ram:ha-point-at-sta s))
        (if p
          (progn
            (setq d (ram:dist2d (list px py) (list (car p) (cadr p))))
            (if (< d bestD) (setq bestD d bestSta s))
          )
        )
        (setq s (+ s 2.0))
      )
      (setq s (max s0 (- bestSta 2.0)))
      (while (<= s (min sEnd (+ bestSta 2.0)))
        (setq p (ram:ha-point-at-sta s))
        (if p
          (progn
            (setq d (ram:dist2d (list px py) (list (car p) (cadr p))))
            (if (< d bestD) (setq bestD d bestSta s))
          )
        )
        (setq s (+ s 0.1))
      )
      bestSta
    )
  )
)

;; Parametric S-curve crossover connecting Track-1 & Track-2 (1:8.5 or 1:12)
(defun ram:str-draw-crossover ( / pPick chOpt staStr sta pt azRad sp side signOff denom totalLen
                                  i steps tVal u sOff pX pY nx ny pts vSpd )
  (ram:create-project-layers)
  (setq sp (ram:get 'project 'doubleTrackSpacing))
  (if (or (not sp) (<= sp 0.0)) (setq sp 4.725))
  (setq side (if (ram:get 'halign 'track2Side) (ram:get 'halign 'track2Side) "Left"))
  (setq signOff (if (= side "Right") -1.0 1.0))
  (setq staStr (getstring "\nEnter Crossover start chainage (e.g. 0+250) or Enter to pick on Plan: "))
  (if (and staStr (> (strlen staStr) 0))
    (setq sta (ram:parse-chainage staStr))
    (progn
      (setq pPick (getpoint "\nPick Crossover start point near Track-1 centerline: "))
      (if pPick
        (setq sta (ram:str-nearest-sta (car pPick) (cadr pPick)))
        (setq sta nil)
      )
    )
  )
  (if sta
    (progn
      (initget "8.5 12")
      (setq chOpt (getkword "\nSelect crossing ratio [8.5/12] <12>: "))
      (setq denom (if (= chOpt "8.5") 8.5 12.0))
      (setq totalLen (* sp denom))
      (setq vSpd (ram:br-turnout-speed denom))
      (setq steps 20 i 0 pts '())
      (while (<= i steps)
        (setq tVal (/ (float i) (float steps)))
        ;; Smooth S-curve cubic transition: 3t^2 - 2t^3
        (setq u (* tVal tVal (- 3.0 (* 2.0 tVal))))
        (setq sOff (* signOff sp u))
        (setq pt (ram:ha-point-at-sta (+ sta (* tVal totalLen))))
        (if pt
          (progn
            (setq azRad (ram:deg->rad (nth 2 pt)))
            (setq nx (- (sin azRad)) ny (cos azRad))
            (setq pX (+ (nth 0 pt) (* nx sOff)))
            (setq pY (+ (nth 1 pt) (* ny sOff)))
            (setq pts (cons (list pX pY) pts))
          )
        )
        (setq i (1+ i))
      )
      (if (>= (length pts) 2)
        (progn
          (ram:draw-lwpoly (reverse pts) "RAM-STRUCT-BLK" nil)
          (setq pt (ram:ha-point-at-sta (+ sta (* 0.5 totalLen))))
          (if pt
            (ram:draw-text (list (nth 0 pt) (nth 1 pt) 0.0)
                           (strcat "CROSSOVER 1:" (rtos denom 2 (if (= denom 8.5) 1 0))
                                   " L=" (rtos totalLen 2 1) "m V=" (rtos vSpd 2 0) "km/h")
                           (ram:text-ht 1.2) "RAM-STRUCT-BLK" (ram:deg->rad (nth 2 pt)) 0 0)
          )
          (princ (strcat "\n[RAM] Crossover 1:" (rtos denom 2 (if (= denom 8.5) 1 0))
                         " drawn from " (ram:fmt-chainage-eq sta 1)
                         " (L=" (rtos totalLen 2 1) "m, track spacing=" (rtos sp 2 3) "m)."))
        )
      )
    )
  )
)

(defun c:RAMCROSSOVER () (ram:with-undo 'ram:str-draw-crossover) (princ))

(princ)

