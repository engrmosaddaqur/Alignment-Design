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

(defun ram:str-draw-on-plan ( / listStr pt ht azRad sc blk info )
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
        (setq info
          (strcat "Span=" (rtos (nth 3 st) 2 1) "m Inv=" (rtos (nth 4 st) 2 2) "m"
                  (if (= (nth 1 st) "Turnout")
                    (strcat " FP=" (rtos (ram:str-fouling-point (ram:get 'project 'doubleTrackSpacing) 12.0) 2 1) "m")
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
      (setq types '("Bridge" "Culvert" "Level Crossing" "Turnout" "Station"))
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

(princ)
