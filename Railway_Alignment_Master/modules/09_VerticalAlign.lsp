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

(defun ram:va-sync-tiles (pvis idx / p prev next d1 d2 g1 g2 A L R )
  (if (and pvis (>= idx 0) (< idx (length pvis)))
    (progn
      (setq p (nth idx pvis))
      (set_tile "ed_pvi_id"   (nth 0 p))
      (set_tile "ed_pvi_sta"  (ram:fmt-chainage-eq (nth 1 p) 3))
      (set_tile "ed_pvi_elev" (rtos (nth 2 p) 2 3))
      (set_tile "ed_pvi_len"  (rtos (nth 3 p) 2 1))
      (setq g1 0.0 g2 0.0)
      (if (> idx 0)
        (progn
          (setq prev (nth (1- idx) pvis))
          (setq d1 (- (nth 1 p) (nth 1 prev)))
          (if (> (abs d1) 1e-6) (setq g1 (* 100.0 (/ (- (nth 2 p) (nth 2 prev)) d1))))
        )
      )
      (if (< idx (1- (length pvis)))
        (progn
          (setq next (nth (1+ idx) pvis))
          (setq d2 (- (nth 1 next) (nth 1 p)))
          (if (> (abs d2) 1e-6) (setq g2 (* 100.0 (/ (- (nth 2 next) (nth 2 p)) d2))))
        )
      )
      (setq A (abs (- g2 g1)))
      (setq L (max 0.0 (float (nth 3 p))))
      (setq R (if (> A 1e-5) (/ (* L 100.0) A) 0.0))
      (set_tile "ed_pvi_g1"  (rtos g1 2 3))
      (set_tile "ed_pvi_g2"  (rtos g2 2 3))
      (set_tile "ed_pvi_rad" (rtos R 2 1))
    )
  )
)

(defun ram:va-calc-len-from-rad ( / g1 g2 A R L )
  (setq g1 (ram:to-real (get_tile "ed_pvi_g1") 0.0))
  (setq g2 (ram:to-real (get_tile "ed_pvi_g2") 0.0))
  (setq R  (max 0.0 (ram:to-real (get_tile "ed_pvi_rad") 0.0)))
  (setq A  (abs (- g2 g1)))
  (if (and (> R 0.0) (> A 1e-5))
    (progn
      (setq L (/ (* R A) 100.0))
      (set_tile "ed_pvi_len" (rtos L 2 1))
      (set_tile "txt_status" (strcat "Computed Length L = " (rtos L 2 1) " m from R = " (rtos R 2 0) " m (|A|=" (rtos A 2 2) "%)."))
    )
    (set_tile "txt_status" "Need non-zero Radius (R) and grade change (g2 - g1) to compute L.")
  )
)

(defun ram:dlg-vertical-align ( / dclFile dclId pvis act idx pId pSta pElev pLen g2New updated nextP nextNew dNext pt ins hS vS vEx datum sta0 )
  (setq dclFile (ram:path "dcl/RAM_VAlign.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_valign_designer" dclId)))
    (progn (alert "Failed to load RAM_VAlign.dcl") nil)
    (progn
      (setq pvis (vl-sort (ram:get 'valign 'pvis) '(lambda (a b) (< (nth 1 a) (nth 1 b)))))
      (ram:set 'valign 'pvis pvis)
      (start_list "lst_pvis")
      (foreach p pvis
        (add_list (strcat (nth 0 p) " | " (ram:fmt-chainage-eq (nth 1 p) 2)
                          " | Z=" (rtos (nth 2 p) 2 3) " | L=" (rtos (nth 3 p) 2 1) " m"))
      )
      (end_list)

      (setq idx 0)
      (if (> (length pvis) 0)
        (progn
          (setq idx (ram:recall-idx 'valign_pvi (length pvis)))
          (set_tile "lst_pvis" (itoa idx))
          (ram:va-sync-tiles pvis idx)
        )
      )

      (ram:set-status "Adjust Elevation (+/-0.10m), Radius (R->Length), or Outgoing Grade (%) then Update PVI.")

      (action_tile "lst_pvis"
        "(setq idx (atoi $value))
         (ram:remember-idx 'valign_pvi idx)
         (ram:va-sync-tiles pvis idx)"
      )
      (action_tile "btn_lv_up"
        "(set_tile \"ed_pvi_elev\" (rtos (+ (ram:to-real (get_tile \"ed_pvi_elev\") 0.0) 0.10) 2 3))
         (set_tile \"txt_status\" \"Elevation nudged +0.10 m. Click Update PVI to apply.\")"
      )
      (action_tile "btn_lv_dn"
        "(set_tile \"ed_pvi_elev\" (rtos (- (ram:to-real (get_tile \"ed_pvi_elev\") 0.0) 0.10) 2 3))
         (set_tile \"txt_status\" \"Elevation nudged -0.10 m. Click Update PVI to apply.\")"
      )
      (action_tile "btn_r_to_l" "(ram:va-calc-len-from-rad)")
      (action_tile "btn_set_g2"
        "(setq idx (atoi (get_tile \"lst_pvis\"))
               g2New (ram:to-real (get_tile \"ed_pvi_g2\") 0.0))
         (done_dialog 6)"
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
        ((= act 6)
         (if (< idx (1- (length pvis)))
           (progn
             (setq nextP (nth (1+ idx) pvis))
             (setq dNext (- (nth 1 nextP) (nth 1 (nth idx pvis))))
             (setq nextNew (list (nth 0 nextP) (nth 1 nextP)
                                 (+ (nth 2 (nth idx pvis)) (* (/ g2New 100.0) dNext))
                                 (nth 3 nextP)))
             (ram:set 'valign 'pvis (subst nextNew nextP pvis))
             (ram:mark-dirty 'designProfile)
             (ram:rebuild-profile)
             (princ (strcat "\n[RAM] Outgoing grade set to " (rtos g2New 2 2) "% (updated " (nth 0 nextP) " elev)."))
           )
           (princ "\n[RAM] Select a PVI before the last point to apply outgoing grade.")
         )
        )
      )
    )
  )
)

;; Interactive live PVI pick-and-move directly inside Profile View (command: RAMPVIMOVE)
(defun ram:va-pick-move-pvi ( / ins pvis hS vS vEx datum sta0 pPick bestIdx bestD i p px py d pNew newSta newElev updated sorted )
  (setq ins  (ram:get 'profile 'insertPt))
  (setq pvis (ram:get 'valign 'pvis))
  (cond
    ((not ins) (princ "\n[RAM] Draw Profile View first (RAMPROF) before moving PVIs visually."))
    ((or (not pvis) (= (length pvis) 0)) (princ "\n[RAM] No PVIs found. Add PVIs first via RAMVA."))
    (T
     (setq hS    (max 1.0 (ram:get 'profile 'hScale)))
     (setq vS    (max 1.0 (ram:get 'profile 'vScale)))
     (setq vEx   (/ hS vS))
     (setq datum (ram:get 'profile 'datumValue))
     (setq sta0  (ram:get 'halign 'startChainage))
     (setq pPick (getpoint "\nPick near PVI to move on Profile View: "))
     (if pPick
       (progn
         (setq bestIdx 0 bestD 1e18 i 0)
         (foreach p pvis
           (setq px (+ (car ins) (- (nth 1 p) sta0)))
           (setq py (+ (cadr ins) (* (- (nth 2 p) datum) vEx)))
           (setq d  (ram:dist2d pPick (list px py)))
           (if (< d bestD) (setq bestD d bestIdx i))
           (setq i (1+ i))
         )
         (setq p (nth bestIdx pvis))
         (setq pNew (getpoint pPick
                      (strcat "\nPick new position for " (nth 0 p)
                              " (cur STA " (ram:fmt-chainage-eq (nth 1 p) 2)
                              " EL " (rtos (nth 2 p) 2 3) "): ")))
         (if pNew
           (progn
             (setq newSta  (+ sta0 (- (car pNew) (car ins))))
             (setq newElev (+ datum (/ (- (cadr pNew) (cadr ins)) vEx)))
             (setq updated (list (nth 0 p) newSta newElev (nth 3 p)))
             (setq sorted  (vl-sort (subst updated p pvis) '(lambda (a b) (< (nth 1 a) (nth 1 b)))))
             (ram:set 'valign 'pvis sorted)
             (ram:mark-dirty 'designProfile)
             (ram:rebuild-profile)
             (princ (strcat "\n[RAM] Moved " (nth 0 p) " -> STA " (ram:fmt-chainage-eq newSta 3)
                            "  EL " (rtos newElev 2 3) " m."))
           )
         )
       )
     )
    )
  )
)

(defun c:RAMPVIMOVE () (ram:with-undo 'ram:va-pick-move-pvi) (princ))

(princ)
