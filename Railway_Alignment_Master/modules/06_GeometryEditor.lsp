;;; ===========================================================================
;;; 06_GeometryEditor.lsp - Module 06: Alignment Geometry Editor v1.0
;;;   - Asymmetric Entry (Ls_in) & Exit (Ls_out) editing per PI
;;;   - Move PI interactively in AutoCAD Drawing Area
;;;   - Live Ghost Preview & inline validation warning display
;;; ===========================================================================

(defun ram:insert-after-nth (idx newItem lst / out i )
  (setq out '() i 0)
  (foreach item lst
    (setq out (cons item out))
    (if (= i idx) (setq out (cons newItem out)))
    (setq i (1+ i))
  )
  (if (or (< idx 0) (>= idx (length lst)))
    (append lst (list newItem))
    (reverse out)
  )
)

(defun ram:dlg-geometry-editor ( / dclFile dclId elems pis warns act idx newR newLsIn newLsOut selPi updated newPt transType newId newPi )
  (setq dclFile (ram:path "dcl/RAM_GeomEditor.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_geom_editor" dclId)))
    (progn (alert "Failed to load RAM_GeomEditor.dcl") nil)
    (progn
      (setq elems (ram:get 'halign 'elements))
      (setq pis   (ram:get 'halign 'pis))
      (setq warns (ram:get 'halign 'overlapWarnings))

      (start_list "lst_elements")
      (foreach e elems
        (add_list
          (strcat (cdr (assoc 'id e)) " | " (cdr (assoc 'type e))
                  " | " (ram:fmt-chainage-eq (if (cdr (assoc 'startSta e)) (cdr (assoc 'startSta e)) 0.0) 1)
                  " | L=" (rtos (cdr (assoc 'length e)) 2 2) " m | R="
                  (if (cdr (assoc 'radius e)) (rtos (cdr (assoc 'radius e)) 2 2) "-")
                  " | " (ram:safe-str (cdr (assoc 'trans e))))
        )
      )
      (end_list)

      (start_list "lst_pis")
      (foreach p pis
        (add_list
          (strcat (nth 0 p) " | E=" (rtos (nth 1 p) 2 2) " | N=" (rtos (nth 2 p) 2 2)
                  " | R=" (rtos (nth 3 p) 2 1) " | LsIn=" (rtos (nth 4 p) 2 1)
                  " | LsOut=" (rtos (if (>= (length p) 6) (nth 5 p) (nth 4 p)) 2 1))
        )
      )
      (end_list)

      (if (> (length pis) 0)
        (progn
          (setq idx (ram:recall-idx 'geom_pi (length pis)))
          (set_tile "lst_pis" (itoa idx))
          (set_tile "ed_pi_radius" (rtos (nth 3 (nth idx pis)) 2 2))
          (set_tile "ed_pi_lsin"   (rtos (nth 4 (nth idx pis)) 2 2))
          (set_tile "ed_pi_lsout"  (rtos (if (>= (length (nth idx pis)) 6) (nth 5 (nth idx pis)) (nth 4 (nth idx pis))) 2 2))
        )
      )

      (ram:set-status
        (if warns
          (strcat "WARNING: " (car warns))
          "Geometry OK. Select any PI to edit, Insert, Move, or Delete."
        )
      )

      (action_tile "lst_pis"
        "(setq idx (atoi $value))
         (ram:remember-idx 'geom_pi idx)
         (set_tile \"ed_pi_radius\" (rtos (nth 3 (nth idx pis)) 2 2))
         (set_tile \"ed_pi_lsin\"   (rtos (nth 4 (nth idx pis)) 2 2))
         (set_tile \"ed_pi_lsout\"  (rtos (if (>= (length (nth idx pis)) 6) (nth 5 (nth idx pis)) (nth 4 (nth idx pis))) 2 2))"
      )
      (action_tile "btn_apply_pi"
        "(setq idx (atoi (get_tile \"lst_pis\"))
               newR (ram:to-real (get_tile \"ed_pi_radius\") 1000.0)
               newLsIn (ram:to-real (get_tile \"ed_pi_lsin\") 80.0)
               newLsOut (ram:to-real (get_tile \"ed_pi_lsout\") 80.0))
         (done_dialog 1)"
      )
      (action_tile "btn_move_pi"   "(setq idx (atoi (get_tile \"lst_pis\")))(done_dialog 6)")
      (action_tile "btn_insert_pi" "(setq idx (atoi (get_tile \"lst_pis\")))
                                    (setq newR (ram:to-real (get_tile \"ed_pi_radius\") 1000.0)
                                          newLsIn (ram:to-real (get_tile \"ed_pi_lsin\") 80.0)
                                          newLsOut (ram:to-real (get_tile \"ed_pi_lsout\") 80.0))
                                    (done_dialog 8)")
      (action_tile "btn_del_pi"    "(setq idx (atoi (get_tile \"lst_pis\")))(done_dialog 9)")
      (action_tile "btn_preview"   "(done_dialog 7)")
      (action_tile "btn_reverse"   "(done_dialog 2)")
      (action_tile "btn_recalc"    "(done_dialog 3)")
      (action_tile "btn_validate"  "(done_dialog 4)")
      (action_tile "btn_zoom"      "(setq idx (atoi (get_tile \"lst_pis\")))(done_dialog 5)")
      (action_tile "cancel"        "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (cond
        ((= act 1)
         (setq selPi (nth idx pis))
         (if selPi
           (progn
             (setq transType (if (and (>= (length selPi) 7) (nth 6 selPi)) (nth 6 selPi) "Cubic Parabola"))
             (setq updated (list (nth 0 selPi) (nth 1 selPi) (nth 2 selPi) newR newLsIn newLsOut transType))
             (ram:set 'halign 'pis (subst updated selPi pis))
             (ram:rebuild-alignment)
           )
         )
        )
        ((= act 2)
         (ram:set 'halign 'pis (reverse pis))
         (ram:rebuild-alignment)
         (princ "\n[RAM] Alignment reversed and recalculated.")
        )
        ((= act 3) (ram:rebuild-alignment))
        ((= act 4) (ram:print-validation-report))
        ((= act 5)
         (setq selPi (nth idx pis))
         (if selPi (command "_.ZOOM" "_C" (list (nth 1 selPi) (nth 2 selPi)) 120.0))
        )
        ((= act 6)
         (setq selPi (nth idx pis))
         (if selPi
           (progn
             (setq newPt (getpoint (list (nth 1 selPi) (nth 2 selPi)) (strcat "\nPick new position for " (nth 0 selPi) ": ")))
             (if newPt
               (progn
                 (setq transType (if (and (>= (length selPi) 7) (nth 6 selPi)) (nth 6 selPi) "Cubic Parabola"))
                 (setq updated (list (nth 0 selPi) (car newPt) (cadr newPt) (nth 3 selPi) (nth 4 selPi)
                                     (if (>= (length selPi) 6) (nth 5 selPi) (nth 4 selPi)) transType))
                 (ram:set 'halign 'pis (subst updated selPi pis))
                 (ram:rebuild-alignment)
               )
             )
           )
         )
        )
        ((= act 7) (ram:ha-ghost-preview))
        ((= act 8)
         (setq newPt (getpoint "\nPick location for new PI (inserted after selected PI): "))
         (if newPt
           (progn
             (setq newId (strcat "PI-" (itoa (1+ (length pis)))))
             (setq newPi (list newId (car newPt) (cadr newPt) newR newLsIn newLsOut "Cubic Parabola"))
             (ram:set 'halign 'pis (ram:insert-after-nth (if (> (length pis) 0) idx -1) newPi pis))
             (ram:rebuild-alignment)
             (princ (strcat "\n[RAM] Inserted " newId " after index " (itoa idx) "."))
           )
         )
        )
        ((= act 9)
         (if (<= (length pis) 2)
           (alert "Cannot delete PI: at least 2 control points are required for an alignment.")
           (progn
             (ram:set 'halign 'pis (ram:remove-nth idx pis))
             (ram:rebuild-alignment)
             (princ (strcat "\n[RAM] Deleted PI index " (itoa idx) "."))
           )
         )
        )
      )
    )
  )
)

(princ)
