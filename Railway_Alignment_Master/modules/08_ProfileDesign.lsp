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

(defun ram:prof-draw-view ( / ins samples hScale vScale vExag datum minZ maxZ maxElev x0 y0 endX
                              glPts dlPts s x yG yD bands rowH curY b bKey bPrec valTxt lblHt valHt topY
                              ePrec cPrec gridStep zTick yTick pvis vc sta0 p1 p2 x1 y1 x2 y2
                              xBvc yBvc xPvi yPvi xEvc yEvc g1Pct g2Pct cType kVal )
  (ram:create-project-layers)
  (ram:clear-layer "RAM-PROF-GRID")
  (ram:clear-layer "RAM-PROF-GL")
  (ram:clear-layer "RAM-PROF-DESIGN")
  (ram:clear-layer "RAM-PROF-PVI")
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
      (setq sta0 (nth 0 (car samples)))
      (setq lblHt (ram:text-ht 2.0))
      (setq valHt (ram:text-ht 1.5))
      (setq rowH  (* 14.0 (/ (ram:get 'project 'plotScale) 1000.0)))
      (setq ePrec (if (ram:get 'bands 'elevPrec) (ram:get 'bands 'elevPrec) 3))
      (setq cPrec (if (ram:get 'bands 'chainPrec) (ram:get 'bands 'chainPrec) 3))

      (setq minZ (apply 'min (mapcar '(lambda (ps) (min (nth 1 ps) (nth 2 ps))) samples)))
      (setq maxZ (apply 'max (mapcar '(lambda (ps) (max (nth 1 ps) (nth 2 ps))) samples)))
      (if (= (ram:get 'profile 'datumMode) "Automatic")
        (setq datum (- (ram:floor minZ) 2.0))
        (setq datum (ram:get 'profile 'datumValue))
      )
      (ram:set 'profile 'datumValue datum)
      (setq maxElev (+ maxZ 4.0))
      (setq topY (+ y0 (* (- maxElev datum) vExag)))
      (setq endX (+ x0 (- (nth 0 (last samples)) sta0)))

      ;; Horizontal elevation gridlines + left-axis level labels
      (setq gridStep
        (cond
          ((> (- maxElev datum) 40.0) 10.0)
          ((> (- maxElev datum) 20.0) 5.0)
          ((> (- maxElev datum) 8.0)  2.0)
          (T 1.0)
        )
      )
      (setq zTick datum)
      (while (<= zTick (+ maxElev 1e-6))
        (setq yTick (+ y0 (* (- zTick datum) vExag)))
        (ram:draw-line (list x0 yTick) (list endX yTick) "RAM-PROF-GRID")
        (ram:draw-text (list (- x0 (* 2.0 (/ (ram:get 'project 'plotScale) 1000.0))) yTick 0.0)
                       (rtos zTick 2 (if (< gridStep 2.0) 1 0))
                       valHt "RAM-PROF-GRID" 0.0 2 2)
        (setq zTick (+ zTick gridStep))
      )

      (setq glPts '() dlPts '())
      (foreach s samples
        (setq x  (+ x0 (- (nth 0 s) sta0)))
        (setq yG (+ y0 (* (- (nth 1 s) datum) vExag)))
        (setq yD (+ y0 (* (- (nth 2 s) datum) vExag)))
        (setq glPts (cons (list x yG) glPts))
        (setq dlPts (cons (list x yD) dlPts))
        (ram:draw-line (list x y0) (list x topY) "RAM-PROF-GRID")

        ;; Mark survey-point structures (BR*, CULV*, LC*) automatically onto Profile View
        (if (and (nth 10 s) (> (strlen (nth 10 s)) 0))
          (progn
            (ram:draw-line (list x yG) (list x topY) "RAM-STRUCT-MRK")
            (ram:draw-text (list x (+ topY valHt) 0.0) (nth 10 s) valHt "RAM-STRUCT-MRK" 0.0 1 0)
          )
        )
      )
      (ram:draw-lwpoly (reverse glPts) "RAM-PROF-GL" nil)
      (ram:draw-lwpoly (reverse dlPts) "RAM-PROF-DESIGN" nil)

      ;; Draw any additional overlaid surfaces (e.g., Subgrade, Stripped, Flood, Proposed CSV)
      (ram:prof-draw-extra-surfaces samples x0 y0 sta0 datum vExag valHt)

      ;; Draw PVI tangents, BVC/PVI/EVC ticks, g1%/g2%, and Crest/Sag/K callouts on RAM-PROF-PVI
      (setq pvis (vl-sort (ram:get 'valign 'pvis) '(lambda (a b) (< (nth 1 a) (nth 1 b)))))
      (if (>= (length pvis) 2)
        (progn
          (setq p1 (car pvis))
          (foreach p2 (cdr pvis)
            (setq x1 (+ x0 (- (nth 1 p1) sta0)))
            (setq y1 (+ y0 (* (- (nth 2 p1) datum) vExag)))
            (setq x2 (+ x0 (- (nth 1 p2) sta0)))
            (setq y2 (+ y0 (* (- (nth 2 p2) datum) vExag)))
            (ram:draw-line (list x1 y1 0.0) (list x2 y2 0.0) "RAM-PROF-PVI")
            (ram:draw-symbol-diamond (list x1 y1 0.0) (* valHt 0.8) "RAM-PROF-PVI")
            (setq p1 p2)
          )
          (ram:draw-symbol-diamond
            (list (+ x0 (- (nth 1 (last pvis)) sta0))
                  (+ y0 (* (- (nth 2 (last pvis)) datum) vExag)) 0.0)
            (* valHt 0.8) "RAM-PROF-PVI")
        )
      )
      (foreach vc (ram:get 'valign 'curves)
        (setq xBvc (+ x0 (- (cdr (assoc 'bvc vc)) sta0)))
        (setq yBvc (+ y0 (* (- (cdr (assoc 'bvcElev vc)) datum) vExag)))
        (setq xPvi (+ x0 (- (cdr (assoc 'sta vc)) sta0)))
        (setq yPvi (+ y0 (* (- (cdr (assoc 'elev vc)) datum) vExag)))
        (setq xEvc (+ x0 (- (cdr (assoc 'evc vc)) sta0)))
        (setq yEvc (+ y0 (* (- (ram:vcurve-elev
                                  (cdr (assoc 'bvcElev vc)) (cdr (assoc 'g1 vc))
                                  (cdr (assoc 'g2 vc)) (cdr (assoc 'L vc))
                                  (cdr (assoc 'L vc)))
                               datum) vExag)))
        (setq g1Pct (* 100.0 (cdr (assoc 'g1 vc))))
        (setq g2Pct (* 100.0 (cdr (assoc 'g2 vc))))
        (setq cType (cdr (assoc 'type vc)))
        (setq kVal  (cdr (assoc 'K vc)))
        (ram:draw-line (list xBvc yBvc 0.0) (list xBvc (+ yBvc (* valHt 2.0)) 0.0) "RAM-PROF-PVI")
        (ram:draw-line (list xEvc yEvc 0.0) (list xEvc (+ yEvc (* valHt 2.0)) 0.0) "RAM-PROF-PVI")
        (ram:draw-text (list xBvc (+ yBvc (* valHt 2.4)) 0.0)
                       (strcat "BVC " (ram:fmt-chainage-eq (cdr (assoc 'bvc vc)) 1))
                       valHt "RAM-PROF-PVI" 0.0 1 0)
        (ram:draw-text (list xEvc (+ yEvc (* valHt 2.4)) 0.0)
                       (strcat "EVC " (ram:fmt-chainage-eq (cdr (assoc 'evc vc)) 1))
                       valHt "RAM-PROF-PVI" 0.0 1 0)
        (ram:draw-text (list xPvi (+ yPvi (* valHt 4.2)) 0.0)
                       (strcat (cdr (assoc 'id vc)) " " cType
                               " L=" (rtos (cdr (assoc 'L vc)) 2 0)
                               " K=" (rtos kVal 2 1)
                               " g1=" (rtos g1Pct 2 2) "% g2=" (rtos g2Pct 2 2) "%")
                       valHt "RAM-PROF-PVI" 0.0 1 0)
      )

      ;; Draw Data Bands honoring elevPrec / chainPrec from Band Manager
      (setq bands (ram:get 'bands 'list))
      (setq curY y0)
      (foreach b bands
        (if (nth 2 b)
          (progn
            (setq bKey (nth 0 b))
            (setq bPrec
              (cond
                ((= bKey "CHAINAGE") cPrec)
                ((member bKey '("GL" "DL" "RL" "CUT" "FILL")) ePrec)
                (T (nth 3 b))
              )
            )
            (setq curY (- curY rowH))
            (ram:draw-line (list (- x0 (* 48.0 (/ (ram:get 'project 'plotScale) 1000.0))) curY)
                           (list endX curY) "RAM-PROF-BAND")
            (ram:draw-text (list (- x0 (* 45.0 (/ (ram:get 'project 'plotScale) 1000.0)))
                                 (+ curY (* rowH 0.3)) 0.0)
                           (nth 1 b) lblHt "RAM-PROF-BAND" 0.0 0 0)
            (foreach s samples
              (setq x (+ x0 (- (nth 0 s) sta0)))
              (setq valTxt (ram:band-value-text bKey s bPrec))
              (ram:draw-text (list x (+ curY (* rowH 0.14)) 0.0) valTxt valHt "RAM-PROF-BAND" (/ pi 2.0) 0 0)
            )
          )
        )
      )

      ;; Re-draw Module 13 registered structure markers without wiping survey-point hits
      (if (fboundp 'ram:str-draw-on-profile-entities) (ram:str-draw-on-profile-entities))

      (ram:clear-dirty 'dataBands)
      (princ "\n[RAM] Profile View, Grid, PVI Callouts, Structure Markers & Data Bands drawn.")
    )
  )
)

(defun ram:band-value-text (key sample prec / gMode bgOff mgOff dl )
  (cond
    ((= key "CHAINAGE") (ram:fmt-chainage-eq (nth 0 sample) prec))
    ((= key "GL")       (rtos (nth 1 sample) 2 prec))
    ((= key "DL")       (rtos (nth 2 sample) 2 prec))
    ((= key "RL")
     (setq gMode (ram:safe-str (ram:get 'project 'gaugeMode)))
     (setq bgOff (if (ram:get 'project 'bgRailOffset) (ram:get 'project 'bgRailOffset) 0.65))
     (setq mgOff (if (ram:get 'project 'mgRailOffset) (ram:get 'project 'mgRailOffset) 0.55))
     (setq dl    (nth 2 sample))
     (cond
       ((= gMode "BG") (rtos (+ dl bgOff) 2 prec))
       ((= gMode "MG") (rtos (+ dl mgOff) 2 prec))
       (T (strcat "BG:" (rtos (+ dl bgOff) 2 prec) " / MG:" (rtos (+ dl mgOff) 2 prec)))
     )
    )
    ((= key "CUT")      (if (> (nth 3 sample) 0.001) (rtos (nth 3 sample) 2 prec) "-"))
    ((= key "FILL")     (if (> (nth 4 sample) 0.001) (rtos (nth 4 sample) 2 prec) "-"))
    ((= key "GRAD")
     (if (< (abs (nth 5 sample)) 0.001)
       "LEVEL"
       (strcat (rtos (nth 5 sample) 2 (min 2 prec)) "% (1:" (rtos (/ 100.0 (abs (nth 5 sample))) 2 0) ")")
     )
    )
    ((= key "HRAD")     (if (> (nth 6 sample) 0.0) (rtos (nth 6 sample) 2 prec) "TAN"))
    ((= key "TRANS")    (ram:safe-str (nth 7 sample)))
    ((= key "CANT")     (ram:safe-str (nth 8 sample)))
    ((= key "VCURVE")   (ram:safe-str (nth 9 sample)))
    ((= key "STRUCT")   (ram:safe-str (nth 10 sample)))
    ((= key "REMARKS")  (ram:safe-str (nth 11 sample)))
    (T "")
  )
)

(defun ram:prof-interp-csv (sta pairs / i a b d )
  (cond
    ((or (not pairs) (= (length pairs) 0)) nil)
    ((<= sta (car (car pairs))) (cadr (car pairs)))
    ((>= sta (car (last pairs))) (cadr (last pairs)))
    (T
      (setq i 0)
      (while (and (< i (1- (length pairs))) (> sta (car (nth (1+ i) pairs))))
        (setq i (1+ i))
      )
      (setq a (nth i pairs) b (nth (1+ i) pairs))
      (setq d (- (car b) (car a)))
      (if (> (abs d) 1e-6)
        (+ (cadr a) (* (- (cadr b) (cadr a)) (/ (- sta (car a)) d)))
        (cadr a)
      )
    )
  )
)

(defun ram:prof-draw-extra-surfaces (samples x0 y0 sta0 datum vExag valHt / extras idx es eName eKind eVal eCol lay pts s sta gl z x y )
  (setq extras (ram:get 'profile 'extraSurfaces))
  (if (and extras (> (length extras) 0))
    (progn
      (setq idx 0)
      (foreach es extras
        (setq eName (nth 0 es) eKind (nth 1 es) eVal (nth 2 es))
        (setq eCol  (if (nth 3 es) (nth 3 es) (nth (rem idx 3) '(4 6 30))))
        (setq lay   (strcat "RAM-PROF-SRF-" (itoa (1+ idx))))
        (ram:ensure-layer lay eCol "DASHED" 25)
        (ram:clear-layer lay)
        (setq pts '())
        (foreach s samples
          (setq sta (nth 0 s) gl (nth 1 s))
          (setq z
            (cond
              ((= eKind "OFFSET") (+ gl (float eVal)))
              ((= eKind "LEVEL")  (float eVal))
              ((= eKind "CSV")    (ram:prof-interp-csv sta eVal))
              (T gl)
            )
          )
          (if z
            (progn
              (setq x (+ x0 (- sta sta0)))
              (setq y (+ y0 (* (- z datum) vExag)))
              (setq pts (cons (list x y) pts))
            )
          )
        )
        (if (>= (length pts) 2)
          (progn
            (ram:draw-lwpoly (reverse pts) lay nil)
            (ram:draw-text (list (+ (car (car pts)) valHt) (cadr (car pts)) 0.0)
                           eName valHt lay 0.0 0 2)
          )
        )
        (setq idx (1+ idx))
      )
    )
  )
)

(defun ram:prof-load-csv-surface (path / fp ln toks sta z res )
  (setq res '())
  (if (and path (findfile path) (setq fp (open path "r")))
    (progn
      (while (setq ln (read-line fp))
        (setq toks (ram:split-str ln ",;"))
        (if (>= (length toks) 2)
          (progn
            (setq sta (ram:parse-chainage (nth 0 toks)))
            (setq z   (ram:to-real (nth 1 toks) nil))
            (if (and sta z) (setq res (cons (list sta z) res)))
          )
        )
      )
      (close fp)
      (vl-sort res '(lambda (a b) (< (car a) (car b))))
    )
    nil
  )
)

(defun ram:dlg-ground-profile ( / dclFile dclId act pt extras xsName xsVal csvPath pairs loopFlag )
  (setq loopFlag T)
  (while loopFlag
    (setq dclFile (ram:path "dcl/RAM_Profile.dcl"))
    (setq dclId (load_dialog dclFile))
    (if (or (not dclId) (not (new_dialog "ram_profile_designer" dclId)))
      (progn (alert "Failed to load RAM_Profile.dcl") (setq loopFlag nil))
      (progn
        (set_tile "ed_align_name" (ram:safe-str (ram:get 'halign 'name)))
        (set_tile "ed_srf_name"   (ram:safe-str (ram:get 'surface 'name)))
        (set_tile "ed_interval"   (rtos (ram:get 'profile 'sampleInterval) 2 1))
        (set_tile "ed_h_scale"    (rtos (ram:get 'profile 'hScale) 2 0))
        (set_tile "ed_v_scale"    (rtos (ram:get 'profile 'vScale) 2 0))
        (set_tile "ed_datum"      (rtos (ram:get 'profile 'datumValue) 2 2))
        (set_tile "chk_auto_dat"  (if (= (ram:get 'profile 'datumMode) "Automatic") "1" "0"))
        (set_tile "ed_xs_name"    "Subgrade")
        (set_tile "ed_xs_val"     "-0.85")

        (setq extras (ram:get 'profile 'extraSurfaces))
        (start_list "lst_extra_srf")
        (if (and extras (> (length extras) 0))
          (foreach es extras
            (add_list (strcat (nth 0 es) " [" (nth 1 es) ": "
                              (if (= (nth 1 es) "CSV")
                                (strcat (itoa (length (nth 2 es))) " pts")
                                (rtos (float (nth 2 es)) 2 2))
                              "]"))
          )
          (add_list "(No extra surfaces - click below to add)")
        )
        (end_list)

        (action_tile "btn_add_off"
          "(setq xsName (get_tile \"ed_xs_name\") xsVal (ram:to-real (get_tile \"ed_xs_val\") -0.85))(done_dialog 2)")
        (action_tile "btn_add_lvl"
          "(setq xsName (get_tile \"ed_xs_name\") xsVal (ram:to-real (get_tile \"ed_xs_val\") 10.0))(done_dialog 3)")
        (action_tile "btn_add_csv"
          "(setq xsName (get_tile \"ed_xs_name\"))(done_dialog 4)")
        (action_tile "btn_clr_srf" "(done_dialog 5)")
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

        (cond
          ((= act 0) (setq loopFlag nil))
          ((= act 1)
           (setq pt (getpoint "\nPick lower-left insertion point for Profile View: "))
           (if pt (ram:set 'profile 'insertPt pt))
           (ram:rebuild-profile)
           (setq loopFlag nil)
          )
          ((= act 2)
           (if (= (ram:safe-str xsName) "") (setq xsName "Subgrade"))
           (ram:set 'profile 'extraSurfaces
             (append (ram:get 'profile 'extraSurfaces)
                     (list (list xsName "OFFSET" xsVal nil))))
          )
          ((= act 3)
           (if (= (ram:safe-str xsName) "") (setq xsName "Flood Level"))
           (ram:set 'profile 'extraSurfaces
             (append (ram:get 'profile 'extraSurfaces)
                     (list (list xsName "LEVEL" xsVal nil))))
          )
          ((= act 4)
           (setq csvPath (getfiled "Select Secondary Surface (Sta,Z CSV)" "" "csv;txt" 4))
           (if (and csvPath (setq pairs (ram:prof-load-csv-surface csvPath)))
             (progn
               (if (= (ram:safe-str xsName) "") (setq xsName "Surface-2"))
               (ram:set 'profile 'extraSurfaces
                 (append (ram:get 'profile 'extraSurfaces)
                         (list (list xsName "CSV" pairs nil))))
             )
           )
          )
          ((= act 5) (ram:set 'profile 'extraSurfaces '()))
          (T (setq loopFlag nil))
        )
      )
    )
  )
)

(princ)
