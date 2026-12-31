;;; ===========================================================================
;;; 13_Structures.lsp - Module 13: Bridges, Culverts, Level Crossings & Turnouts
;;; Editable Structures Register that plots scaled symbols directly on both
;;; AutoCAD Plan View (centerline) and Profile View.
;;; ===========================================================================

(defun ram:str-draw-on-plan ( / listStr pt ht lbl )
  (ram:create-project-layers)
  (setq listStr (ram:get 'structures 'list))
  (setq ht (ram:text-ht 1.8))
  (foreach st listStr
    (setq pt (ram:ha-point-at-sta (nth 2 st)))
    (if pt
      (progn
        (ram:draw-symbol-diamond (list (nth 0 pt) (nth 1 pt) 0.0) (* ht 1.4) "RAM-STRUCT-MRK")
        (setq lbl (strcat (nth 0 st) " [" (nth 1 st) "] " (ram:fmt-chainage (nth 2 st) 1)))
        (ram:draw-text (list (+ (nth 0 pt) (* ht 2.0)) (+ (nth 1 pt) ht) 0.0)
                       lbl ht "RAM-STRUCT-MRK" 0.0 0 0)
      )
    )
  )
  (princ (strcat "\n[RAM] Plotted " (itoa (length listStr)) " structure(s) on Plan View."))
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
        (add_list (strcat (nth 0 st) " | " (nth 1 st) " | " (ram:fmt-chainage (nth 2 st) 2)
                          " | Span=" (rtos (nth 3 st) 2 1) "m | Inv=" (rtos (nth 4 st) 2 2) "m"))
      )
      (end_list)

      (if (> (length listStr) 0)
        (progn
          (setq idx 0)
          (set_tile "lst_structs" "0")
          (set_tile "ed_str_id"   (nth 0 (car listStr)))
          (set_tile "ed_str_sta"  (ram:fmt-chainage (nth 2 (car listStr)) 3))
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
             (ram:mark-dirty 'groundProfile)
             (ram:with-undo 'ram:str-draw-on-plan)
           )
         )
        )
        ((= act 2)
         (setq updated (list sId sType sSta sSpan sInv sSkew sRem))
         (ram:set 'structures 'list (subst updated (nth idx listStr) listStr))
         (ram:mark-dirty 'groundProfile)
         (ram:with-undo 'ram:str-draw-on-plan)
        )
        ((= act 3)
         (ram:set 'structures 'list (ram:remove-nth idx listStr))
         (ram:mark-dirty 'groundProfile)
         (ram:with-undo 'ram:str-draw-on-plan)
        )
        ((= act 4) (ram:with-undo 'ram:str-draw-on-plan))
      )
    )
  )
)

(princ)
