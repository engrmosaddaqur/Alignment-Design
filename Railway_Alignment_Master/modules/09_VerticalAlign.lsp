;;; ===========================================================================
;;; 09_VerticalAlign.lsp - Module 09: PVI Vertical Alignment Designer v1.0
;;;   - Interactive Pick PVI directly on AutoCAD Profile View
;;;   - Protected g1/g2/K calculations against zero-length / zero-A segments
;;;   - Undo-safe profile redraws & inline overlap warnings
;;; ===========================================================================

(defun ram:va-recalculate ( / pvis n curves i prev pCur next d1 d2 g1 g2 L A K bvc evc bvcElev cType
                              samples newSamples s sta dl grad vInfo gl cut fill )
  (setq pvis (vl-sort (ram:get 'valign 'pvis) '(lambda (a b) (< (nth 1 a) (nth 1 b)))))
  (setq n (length pvis))
  (setq curves '())

  (if (>= n 3)
    (progn
      (setq i 1)
      (while (< i (- n 1))
        (setq prev (nth (1- i) pvis))
        (setq pCur (nth i pvis))
        (setq next (nth (1+ i) pvis))
        (setq d1 (- (nth 1 pCur) (nth 1 prev)))
        (setq d2 (- (nth 1 next) (nth 1 pCur)))
        (setq g1 (if (> (abs d1) 1e-6) (/ (- (nth 2 pCur) (nth 2 prev)) d1) 0.0))
        (setq g2 (if (> (abs d2) 1e-6) (/ (- (nth 2 next) (nth 2 pCur)) d2) 0.0))
        (setq L  (max 0.0 (float (nth 3 pCur))))
        (setq A  (- g2 g1))
        (setq K  (if (> (abs A) 1e-6) (/ L (* 100.0 (abs A))) 0.0))
        (setq bvc (- (nth 1 pCur) (/ L 2.0)))
        (setq evc (+ (nth 1 pCur) (/ L 2.0)))
        (setq bvcElev (- (nth 2 pCur) (* g1 (/ L 2.0))))
        (setq cType (if (< A 0.0) "Crest" "Sag"))
        (setq curves
          (cons
            (list
              (cons 'id (nth 0 pCur)) (cons 'sta (nth 1 pCur)) (cons 'elev (nth 2 pCur))
              (cons 'L L) (cons 'g1 g1) (cons 'g2 g2) (cons 'A A) (cons 'K K)
              (cons 'bvc bvc) (cons 'evc evc) (cons 'bvcElev bvcElev) (cons 'type cType)
            )
            curves
          )
        )
        (setq i (1+ i))
      )
    )
  )
  (setq curves (reverse curves))
  (ram:set 'valign 'curves curves)

  (setq samples (ram:get 'profile 'samples))
  (if (and (>= n 2) (> (length samples) 0))
    (progn
      (setq newSamples '())
      (foreach s samples
        (setq sta (nth 0 s) gl (nth 1 s))
        (setq dl (ram:va-eval-elev sta pvis curves))
        (setq grad (ram:va-eval-grad sta pvis curves))
        (setq vInfo (ram:va-curve-label sta curves))
        (setq cut  (if (> gl dl) (- gl dl) 0.0))
        (setq fill (if (> dl gl) (- dl gl) 0.0))
        (setq newSamples
          (cons
            (list sta gl dl cut fill (* grad 100.0) (nth 6 s) (nth 7 s) (nth 8 s) vInfo
                  (if (>= (length s) 11) (nth 10 s) "")
                  (if (>= (length s) 12) (nth 11 s) ""))
            newSamples
          )
        )
      )
      (ram:set 'profile 'samples (reverse newSamples))
    )
  )
  (ram:clear-dirty 'designProfile)
  (princ (strcat "\n[RAM] Vertical Alignment updated: " (itoa (length curves)) " parabolic curve(s)."))
)

(defun ram:va-eval-elev (sta pvis curves / vc res i p1 p2 d g )
  (setq res nil)
  (foreach vc curves
    (if (and (not res) (>= sta (cdr (assoc 'bvc vc))) (<= sta (cdr (assoc 'evc vc))) (> (cdr (assoc 'L vc)) 0.0))
      (setq res (ram:vcurve-elev
                  (cdr (assoc 'bvcElev vc)) (cdr (assoc 'g1 vc))
                  (cdr (assoc 'g2 vc)) (cdr (assoc 'L vc))
                  (- sta (cdr (assoc 'bvc vc)))))
    )
  )
  (if (not res)
    (progn
      (setq i 0)
      (while (and (not res) (< i (1- (length pvis))))
        (setq p1 (nth i pvis) p2 (nth (1+ i) pvis))
        (if (and (>= sta (nth 1 p1)) (<= sta (nth 1 p2)))
          (progn
            (setq d (- (nth 1 p2) (nth 1 p1)))
            (setq g (if (> (abs d) 1e-6) (/ (- (nth 2 p2) (nth 2 p1)) d) 0.0))
            (setq res (+ (nth 2 p1) (* g (- sta (nth 1 p1)))))
          )
        )
        (setq i (1+ i))
      )
    )
  )
  (if res res (nth 2 (car pvis)))
)

(defun ram:va-eval-grad (sta pvis curves / vc res i p1 p2 d )
  (setq res nil)
  (foreach vc curves
    (if (and (not res) (>= sta (cdr (assoc 'bvc vc))) (<= sta (cdr (assoc 'evc vc))) (> (cdr (assoc 'L vc)) 0.0))
      (setq res (ram:vcurve-grad
                  (cdr (assoc 'g1 vc)) (cdr (assoc 'g2 vc))
                  (cdr (assoc 'L vc)) (- sta (cdr (assoc 'bvc vc)))))
    )
  )
  (if (not res)
    (progn
      (setq i 0)
      (while (and (not res) (< i (1- (length pvis))))
        (setq p1 (nth i pvis) p2 (nth (1+ i) pvis))
        (if (and (>= sta (nth 1 p1)) (<= sta (nth 1 p2)))
          (progn
            (setq d (- (nth 1 p2) (nth 1 p1)))
            (setq res (if (> (abs d) 1e-6) (/ (- (nth 2 p2) (nth 2 p1)) d) 0.0))
          )
        )
        (setq i (1+ i))
      )
    )
  )
  (if res res 0.0)
)

(defun ram:va-curve-label (sta curves / lbl )
  (setq lbl "")
  (foreach vc curves
    (if (and (>= sta (cdr (assoc 'bvc vc))) (<= sta (cdr (assoc 'evc vc))))
      (setq lbl (strcat (cdr (assoc 'type vc)) " L=" (rtos (cdr (assoc 'L vc)) 2 0)))
    )
  )
  lbl
)

(defun ram:dlg-vertical-align ( / dclFile dclId pvis act idx pId pSta pElev pLen updated pt ins hS vS vEx datum sta0 )
  (setq dclFile (ram:path "dcl/RAM_VAlign.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_valign_designer" dclId)))
    (progn (alert "Failed to load RAM_VAlign.dcl") nil)
    (progn
      (setq pvis (ram:get 'valign 'pvis))
      (start_list "lst_pvis")
      (foreach p pvis
        (add_list (strcat (nth 0 p) " | " (ram:fmt-chainage-eq (nth 1 p) 2)
                          " | Z=" (rtos (nth 2 p) 2 3) " | L=" (rtos (nth 3 p) 2 1) " m"))
      )
      (end_list)

      (if (> (length pvis) 0)
        (progn
          (setq idx (ram:recall-idx 'valign_pvi (length pvis)))
          (set_tile "lst_pvis" (itoa idx))
          (set_tile "ed_pvi_id"   (nth 0 (nth idx pvis)))
          (set_tile "ed_pvi_sta"  (ram:fmt-chainage-eq (nth 1 (nth idx pvis)) 3))
          (set_tile "ed_pvi_elev" (rtos (nth 2 (nth idx pvis)) 2 3))
          (set_tile "ed_pvi_len"  (rtos (nth 3 (nth idx pvis)) 2 1))
        )
      )

      (ram:set-status "Tip: Click 'Pick on Profile' to add a PVI directly inside AutoCAD.")

      (action_tile "lst_pvis"
        "(setq idx (atoi $value))
         (ram:remember-idx 'valign_pvi idx)
         (set_tile \"ed_pvi_id\"   (nth 0 (nth idx pvis)))
         (set_tile \"ed_pvi_sta\"  (ram:fmt-chainage-eq (nth 1 (nth idx pvis)) 3))
         (set_tile \"ed_pvi_elev\" (rtos (nth 2 (nth idx pvis)) 2 3))
         (set_tile \"ed_pvi_len\"  (rtos (nth 3 (nth idx pvis)) 2 1))"
      )
      (action_tile "btn_add"
        "(setq pId (get_tile \"ed_pvi_id\")
               pSta (ram:parse-chainage (get_tile \"ed_pvi_sta\"))
               pElev (ram:to-real (get_tile \"ed_pvi_elev\") 0.0)
               pLen (ram:to-real (get_tile \"ed_pvi_len\") 100.0))
         (done_dialog 1)"
      )
      (action_tile "btn_update"
        "(setq idx (atoi (get_tile \"lst_pvis\"))
               pId (get_tile \"ed_pvi_id\")
               pSta (ram:parse-chainage (get_tile \"ed_pvi_sta\"))
               pElev (ram:to-real (get_tile \"ed_pvi_elev\") 0.0)
               pLen (ram:to-real (get_tile \"ed_pvi_len\") 100.0))
         (done_dialog 2)"
      )
      (action_tile "btn_del"  "(setq idx (atoi (get_tile \"lst_pvis\")))(done_dialog 3)")
      (action_tile "btn_pick" "(setq pLen (ram:to-real (get_tile \"ed_pvi_len\") 100.0))(done_dialog 5)")
      (action_tile "btn_apply" "(done_dialog 4)")
      (action_tile "cancel"   "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (cond
        ((= act 1)
         (ram:set 'valign 'pvis (append pvis (list (list pId pSta pElev pLen))))
         (ram:mark-dirty 'designProfile)
         (ram:rebuild-profile)
        )
        ((= act 2)
         (setq updated (list pId pSta pElev pLen))
         (ram:set 'valign 'pvis (subst updated (nth idx pvis) pvis))
         (ram:mark-dirty 'designProfile)
         (ram:rebuild-profile)
        )
        ((= act 3)
         (ram:set 'valign 'pvis (ram:remove-nth idx pvis))
         (ram:mark-dirty 'designProfile)
         (ram:rebuild-profile)
        )
        ((= act 4) (ram:rebuild-profile))
        ((= act 5)
         (setq pt (getpoint "\nPick PVI point on Profile View: "))
         (if pt
           (progn
             (setq ins (ram:get 'profile 'insertPt))
             (setq hS (max 1.0 (ram:get 'profile 'hScale)))
             (setq vS (max 1.0 (ram:get 'profile 'vScale)))
             (setq vEx (/ hS vS))
             (setq datum (ram:get 'profile 'datumValue))
             (setq sta0 (ram:get 'halign 'startChainage))
             (setq pSta (+ sta0 (- (car pt) (car ins))))
             (setq pElev (+ datum (/ (- (cadr pt) (cadr ins)) vEx)))
             (setq pId (strcat "PVI-" (itoa (1+ (length pvis)))))
             (ram:set 'valign 'pvis (append pvis (list (list pId pSta pElev pLen))))
             (ram:mark-dirty 'designProfile)
             (ram:rebuild-profile)
           )
         )
        )
      )
    )
  )
)

(princ)
