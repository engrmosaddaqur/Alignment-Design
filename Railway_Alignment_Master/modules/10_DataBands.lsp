;;; ===========================================================================
;;; 10_DataBands.lsp - Module 10: Profile Data Band Manager
;;; Toggle rows ON/OFF, reorder Up/Down, configure Elevation & Chainage precision
;;; ===========================================================================

(defun ram:swap-items (lst i j / a b out k )
  (if (or (< i 0) (< j 0) (>= i (length lst)) (>= j (length lst)))
    lst
    (progn
      (setq a (nth i lst) b (nth j lst) out '() k 0)
      (foreach item lst
        (cond
          ((= k i) (setq out (cons b out)))
          ((= k j) (setq out (cons a out)))
          (T       (setq out (cons item out)))
        )
        (setq k (1+ k))
      )
      (reverse out)
    )
  )
)

(defun ram:dlg-data-bands ( / dclFile dclId bands act idx item toggled ePrec cPrec loop )
  (setq dclFile (ram:path "dcl/RAM_DataBands.dcl"))
  (setq bands (ram:get 'bands 'list))
  (setq ePrec (ram:get 'bands 'elevPrec))
  (setq cPrec (ram:get 'bands 'chainPrec))
  (setq loop T)

  (while loop
    (setq dclId (load_dialog dclFile))
    (if (or (not dclId) (not (new_dialog "ram_data_bands" dclId)))
      (progn (alert "Failed to load RAM_DataBands.dcl") (setq loop nil))
      (progn
        (start_list "lst_bands")
        (foreach b bands
          (add_list (strcat (if (nth 2 b) "[ON]  " "[OFF] ") (nth 1 b)
                            "  (dec=" (itoa (nth 3 b)) ")"))
        )
        (end_list)
        (set_tile "ed_elev_prec"  (itoa ePrec))
        (set_tile "ed_chain_prec" (itoa cPrec))

        (action_tile "btn_up"
          "(setq idx (atoi (get_tile \"lst_bands\")))(done_dialog 1)"
        )
        (action_tile "btn_down"
          "(setq idx (atoi (get_tile \"lst_bands\")))(done_dialog 2)"
        )
        (action_tile "btn_toggle"
          "(setq idx (atoi (get_tile \"lst_bands\")))(done_dialog 3)"
        )
        (action_tile "accept"
          "(setq ePrec (atoi (get_tile \"ed_elev_prec\"))
                 cPrec (atoi (get_tile \"ed_chain_prec\")))
           (done_dialog 4)"
        )
        (action_tile "cancel" "(done_dialog 0)")

        (setq act (start_dialog))
        (unload_dialog dclId)

        (cond
          ((= act 0) (setq loop nil))
          ((= act 1) (setq bands (ram:swap-items bands idx (1- idx))))
          ((= act 2) (setq bands (ram:swap-items bands idx (1+ idx))))
          ((= act 3)
           (setq item (nth idx bands))
           (if item
             (progn
               (setq toggled (list (nth 0 item) (nth 1 item) (not (nth 2 item)) (nth 3 item)))
               (setq bands (subst toggled item bands))
             )
           )
          )
          ((= act 4)
           (ram:set 'bands 'list bands)
           (ram:set 'bands 'elevPrec ePrec)
           (ram:set 'bands 'chainPrec cPrec)
           (ram:mark-dirty 'dataBands)
           (if (and (fboundp 'ram:dyn-auto-enabled-p) (ram:dyn-auto-enabled-p))
             (ram:sync-dirty)
             (ram:with-undo 'ram:prof-draw-view)
           )
           (setq loop nil)
          )
        )
      )
    )
  )
)

(princ)
