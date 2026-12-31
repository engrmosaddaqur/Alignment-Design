;;; ===========================================================================
;;; 08_ProfileDesign.lsp - Module 08: Ground Surface Profile & View v1.0
;;;   - Scale-aware Profile View grid, labels & band heights
;;;   - Automatic projection of BR*/CULV*/LC* structures onto Profile View
;;;   - Dual Gauge (BG / MG) cant band formatting
;;; ===========================================================================

(defun ram:cant-band-text (sta / recs bgTxt mgTxt )
  (setq recs (ram:get 'cant 'records) bgTxt "" mgTxt "")
  (foreach r recs
    (if (and (>= sta (cdr (assoc 'tsSta r))) (<= sta (cdr (assoc 'stSta r))))
      (cond
        ((= (cdr (assoc 'gauge r)) "BG") (setq bgTxt (strcat "BG:" (rtos (cdr (assoc 'Ca r)) 2 0))))
        ((= (cdr (assoc 'gauge r)) "MG") (setq mgTxt (strcat "MG:" (rtos (cdr (assoc 'Ca r)) 2 0))))
      )
    )
  )
  (cond
    ((and (> (strlen bgTxt) 0) (> (strlen mgTxt) 0)) (strcat bgTxt "/" mgTxt))
    ((> (strlen bgTxt) 0) bgTxt)
    ((> (strlen mgTxt) 0) mgTxt)
    (T "-")
  )
)

;; Detect nearest structure survey point (BR*, CULV*, LC*) within 15m of station coords
(defun ram:struct-at-coords (e n / pts desc lbl best )
  (setq pts (ram:get 'points 'list) best "")
  (foreach p pts
    (setq desc (strcase (ram:safe-str (nth 4 p))))
    (if (and (or (wcmatch desc "BR*") (wcmatch desc "CULV*") (wcmatch desc "LC*"))
             (<= (ram:dist2d (list e n) (list (nth 1 p) (nth 2 p))) 15.0))
      (setq best desc)
    )
  )
  best
)

(defun ram:prof-sample-ground ( / stations samples missing st z cantTxt strTxt )
  (setq stations (ram:get 'chainage 'stations))
  (if (= (length stations) 0)
    (setq stations (ram:ch-generate-stations))
  )
  (setq samples '() missing '())
  (foreach st stations
    (setq z (ram:srf-get-elev (cdr (assoc 'E st)) (cdr (assoc 'N st))))
    (if (not z)
      (progn
        (setq missing (cons (cdr (assoc 'sta st)) missing))
        (setq z 0.0)
      )
    )
    (setq cantTxt (ram:cant-band-text (cdr (assoc 'sta st))))
    (setq strTxt  (ram:struct-at-coords (cdr (assoc 'E st)) (cdr (assoc 'N st))))
    ;; (sta gl dl cut fill grad hrad trans cant vcurve struct remark)
    (setq samples
      (cons
        (list
          (cdr (assoc 'sta st)) z z 0.0 0.0 0.0
          (cdr (assoc 'R st)) (cdr (assoc 'elType st))
          cantTxt "" strTxt ""
        )
        samples
      )
    )
  )
  (ram:set 'profile 'samples (reverse samples))
  (ram:set 'profile 'missingStations (reverse missing))
  (ram:clear-dirty 'groundProfile)
  (princ (strcat "\n[RAM] Sampled ground profile at " (itoa (length samples))
                 " stations (" (itoa (length missing)) " outside surface)."))
  (reverse samples)
)

(defun ram:prof-draw-view ( / ins samples hScale vScale vExag datum minZ maxZ x0 y0
                              glPts dlPts s x yG yD bands rowH curY b valTxt lblHt valHt topY )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-PROF-GRID")
  (ram:clear-layer "RAM-PROF-GL")
  (ram:clear-layer "RAM-PROF-DESIGN")
  (ram:clear-layer "RAM-PROF-BAND")
  (ram:clear-layer "RAM-STRUCT-MRK")

  (setq ins     (ram:get 'profile 'insertPt))
  (setq samples (ram:get 'profile 'samples))
  (if (= (length samples) 0)
    (princ "\n[RAM] No profile samples to draw.")
    (progn
      (setq hScale (max 1.0 (ram:get 'profile 'hScale)))
      (setq vScale (max 1.0 (ram:get 'profile 'vScale)))
      (setq vExag  (/ hScale vScale))
      (setq x0 (car ins) y0 (cadr ins))
      (setq lblHt (ram:text-ht 2.0))
      (setq valHt (ram:text-ht 1.5))
      (setq rowH  (* 14.0 (/ (ram:get 'project 'plotScale) 1000.0)))

      (setq minZ (apply 'min (mapcar 'cadr samples)))
      (setq maxZ (apply 'max (mapcar 'cadr samples)))
      (if (= (ram:get 'profile 'datumMode) "Automatic")
        (setq datum (- (fix minZ) 2.0))
        (setq datum (ram:get 'profile 'datumValue))
      )
      (ram:set 'profile 'datumValue datum)
      (setq topY (+ y0 (* (- maxZ datum -4.0) vExag)))

      (setq glPts '() dlPts '())
      (foreach s samples
        (setq x  (+ x0 (- (nth 0 s) (nth 0 (car samples)))))
        (setq yG (+ y0 (* (- (nth 1 s) datum) vExag)))
        (setq yD (+ y0 (* (- (nth 2 s) datum) vExag)))
        (setq glPts (cons (list x yG) glPts))
        (setq dlPts (cons (list x yD) dlPts))
        (ram:draw-line (list x y0) (list x topY) "RAM-PROF-GRID")

        ;; Mark structures (BR*, CULV*, LC*) automatically onto Profile View
        (if (and (nth 10 s) (> (strlen (nth 10 s)) 0))
          (progn
            (ram:draw-line (list x yG) (list x topY) "RAM-STRUCT-MRK")
            (ram:draw-text (list x (+ topY valHt) 0.0) (nth 10 s) valHt "RAM-STRUCT-MRK" 0.0 1 0)
          )
        )
      )
      (ram:draw-lwpoly (reverse glPts) "RAM-PROF-GL" nil)
      (ram:draw-lwpoly (reverse dlPts) "RAM-PROF-DESIGN" nil)

      (setq bands (ram:get 'bands 'list))
      (setq curY y0)
      (foreach b bands
        (if (nth 2 b)
          (progn
            (setq curY (- curY rowH))
            (ram:draw-line (list (- x0 (* 48.0 (/ (ram:get 'project 'plotScale) 1000.0))) curY)
                           (list (car (car glPts)) curY) "RAM-PROF-BAND")
            (ram:draw-text (list (- x0 (* 45.0 (/ (ram:get 'project 'plotScale) 1000.0)))
                                 (+ curY (* rowH 0.3)) 0.0)
                           (nth 1 b) lblHt "RAM-PROF-BAND" 0.0 0 0)
            (foreach s samples
              (setq x (+ x0 (- (nth 0 s) (nth 0 (car samples)))))
              (setq valTxt (ram:band-value-text (nth 0 b) s (nth 3 b)))
              (ram:draw-text (list x (+ curY (* rowH 0.14)) 0.0) valTxt valHt "RAM-PROF-BAND" (/ pi 2.0) 0 0)
            )
          )
        )
      )
      (ram:clear-dirty 'dataBands)
      (princ "\n[RAM] Profile View, Structure Markers, and Data Bands drawn.")
    )
  )
)

(defun ram:band-value-text (key sample prec / )
  (cond
    ((= key "CHAINAGE") (ram:fmt-chainage (nth 0 sample) prec))
    ((= key "GL")       (rtos (nth 1 sample) 2 prec))
    ((= key "DL")       (rtos (nth 2 sample) 2 prec))
    ((= key "CUT")      (if (> (nth 3 sample) 0.001) (rtos (nth 3 sample) 2 prec) "-"))
    ((= key "FILL")     (if (> (nth 4 sample) 0.001) (rtos (nth 4 sample) 2 prec) "-"))
    ((= key "GRAD")     (rtos (nth 5 sample) 2 prec))
    ((= key "HRAD")     (if (> (nth 6 sample) 0.0) (rtos (nth 6 sample) 2 prec) "TAN"))
    ((= key "TRANS")    (ram:safe-str (nth 7 sample)))
    ((= key "CANT")     (ram:safe-str (nth 8 sample)))
    ((= key "VCURVE")   (ram:safe-str (nth 9 sample)))
    ((= key "STRUCT")   (ram:safe-str (nth 10 sample)))
    ((= key "REMARKS")  (ram:safe-str (nth 11 sample)))
    (T "")
  )
)

(defun ram:dlg-ground-profile ( / dclFile dclId act pt )
  (setq dclFile (ram:path "dcl/RAM_Profile.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_profile_designer" dclId)))
    (progn (alert "Failed to load RAM_Profile.dcl") nil)
    (progn
      (set_tile "ed_align_name" (ram:safe-str (ram:get 'halign 'name)))
      (set_tile "ed_srf_name"   (ram:safe-str (ram:get 'surface 'name)))
      (set_tile "ed_interval"   (rtos (ram:get 'profile 'sampleInterval) 2 1))
      (set_tile "ed_h_scale"    (rtos (ram:get 'profile 'hScale) 2 0))
      (set_tile "ed_v_scale"    (rtos (ram:get 'profile 'vScale) 2 0))
      (set_tile "ed_datum"      (rtos (ram:get 'profile 'datumValue) 2 2))
      (set_tile "chk_auto_dat"  (if (= (ram:get 'profile 'datumMode) "Automatic") "1" "0"))

      (action_tile "accept"
        "(ram:set 'profile 'sampleInterval (ram:to-real (get_tile \"ed_interval\") 25.0))
         (ram:set 'profile 'hScale (ram:to-real (get_tile \"ed_h_scale\") 1000.0))
         (ram:set 'profile 'vScale (ram:to-real (get_tile \"ed_v_scale\") 100.0))
         (ram:set 'profile 'datumMode (if (= (get_tile \"chk_auto_dat\") \"1\") \"Automatic\" \"Manual\"))
         (ram:set 'profile 'datumValue (ram:to-real (get_tile \"ed_datum\") 0.0))
         (done_dialog 1)"
      )
      (action_tile "cancel" "(done_dialog 0)")
      (setq act (start_dialog))
      (unload_dialog dclId)

      (if (= act 1)
        (progn
          (setq pt (getpoint "\nPick lower-left insertion point for Profile View: "))
          (if pt (ram:set 'profile 'insertPt pt))
          (ram:rebuild-profile)
        )
      )
    )
  )
)

(princ)
