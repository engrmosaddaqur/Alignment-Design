;;; ===========================================================================
;;; 03_PointGroups.lsp - Module 03: Point Group Manager
;;; Filter survey points by Description wildcards (GL*, TOP*, TOE*, CL*, BR*)
;;; ===========================================================================

(defun ram:group-match-points (grpName / grps target descPat pts res )
  (setq grps (ram:get 'groups 'list))
  (setq target nil)
  (foreach g grps
    (if (= (strcase (car g)) (strcase grpName)) (setq target g))
  )
  (if (not target)
    (ram:get 'points 'list)
    (progn
      (setq descPat (strcase (ram:safe-str (nth 1 target))))
      (setq pts (ram:get 'points 'list))
      (setq res '())
      (foreach p pts
        (if (or (= descPat "*") (wcmatch (strcase (ram:safe-str (nth 4 p))) descPat))
          (setq res (cons p res))
        )
      )
      (reverse res)
    )
  )
)

(defun ram:dlg-point-groups ( / dclFile dclId grps act idx gName gFilt updated )
  (setq dclFile (ram:path "dcl/RAM_Groups.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_point_groups" dclId)))
    (progn (alert "Failed to load RAM_Groups.dcl") nil)
    (progn
      (setq grps (ram:get 'groups 'list))
      (start_list "lst_groups")
      (foreach g grps
        (add_list (strcat (nth 0 g) "  [" (nth 1 g) "]"))
      )
      (end_list)

      (if (> (length grps) 0)
        (progn
          (set_tile "lst_groups" "0")
          (set_tile "ed_grp_name" (nth 0 (car grps)))
          (set_tile "ed_desc_filt" (nth 1 (car grps)))
          (set_tile "txt_match_cnt" (strcat "Matching Points: " (itoa (length (ram:group-match-points (nth 0 (car grps)))))))
        )
      )

      (action_tile "lst_groups"
        "(setq idx (atoi $value))
         (set_tile \"ed_grp_name\" (nth 0 (nth idx grps)))
         (set_tile \"ed_desc_filt\" (nth 1 (nth idx grps)))
         (set_tile \"txt_match_cnt\" (strcat \"Matching Points: \" (itoa (length (ram:group-match-points (nth 0 (nth idx grps)))))))"
      )
      (action_tile "btn_new"
        "(setq gName (get_tile \"ed_grp_name\") gFilt (get_tile \"ed_desc_filt\"))(done_dialog 1)"
      )
      (action_tile "btn_del"
        "(setq idx (atoi (get_tile \"lst_groups\")))(done_dialog 2)"
      )
      (action_tile "btn_apply"
        "(setq idx (atoi (get_tile \"lst_groups\")) gName (get_tile \"ed_grp_name\") gFilt (get_tile \"ed_desc_filt\"))(done_dialog 3)"
      )
      (action_tile "cancel" "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (cond
        ((= act 1)
         (if (> (strlen gName) 0)
           (progn
             (ram:set 'groups 'list (append grps (list (list gName gFilt "" nil nil))))
             (ram:mark-dirty 'groups)
             (if (fboundp 'ram:auto-sync-if-enabled) (ram:auto-sync-if-enabled))
             (princ (strcat "\n[RAM] Created Point Group: " gName))
           )
         )
        )
        ((= act 2)
         (ram:set 'groups 'list (ram:remove-nth idx grps))
         (ram:mark-dirty 'groups)
         (if (fboundp 'ram:auto-sync-if-enabled) (ram:auto-sync-if-enabled))
        )
        ((= act 3)
         (setq updated (list gName gFilt "" nil nil))
         (ram:set 'groups 'list (subst updated (nth idx grps) grps))
         (ram:mark-dirty 'groups)
         (if (fboundp 'ram:auto-sync-if-enabled) (ram:auto-sync-if-enabled))
         (princ (strcat "\n[RAM] Updated Point Group: " gName))
        )
      )
    )
  )
)

(princ)
