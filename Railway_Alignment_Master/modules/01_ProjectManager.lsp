;;; ===========================================================================
;;; 01_ProjectManager.lsp - Module 01: Project Manager (v1.0 Universal UI)
;;; Adds Plot Scale, Station Format (0+000 / KM), Cant Gradient Limit,
;;; Formation Width, and Cut/Fill Side Slopes.
;;; ===========================================================================

(defun ram:dlg-project-manager ( / dclFile dclId act fPath scales scIdx )
  (setq dclFile (ram:path "dcl/RAM_Project.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_project_manager" dclId)))
    (progn (alert "Failed to load RAM_Project.dcl") nil)
    (progn
      (set_tile "ed_proj_name"   (ram:safe-str (ram:get 'project 'name)))
      (set_tile "ed_sec_name"    (ram:safe-str (ram:get 'project 'sectionName)))
      (set_tile "ed_start_sta"   (ram:fmt-chainage (ram:get 'project 'startStation) 3))
      (set_tile "ed_end_sta"     (ram:fmt-chainage (ram:get 'project 'endStation) 3))
      (set_tile "ed_align_name"  (ram:safe-str (ram:get 'project 'alignName)))
      (set_tile "ed_h_unit"      (ram:safe-str (ram:get 'project 'horizUnit)))
      (set_tile "ed_v_unit"      (ram:safe-str (ram:get 'project 'vertUnit)))
      (set_tile "ed_folder"      (ram:safe-str (ram:get 'project 'folder)))
      (set_tile "ed_speed"       (rtos (ram:get 'project 'designSpeed) 2 1))
      (set_tile "ed_cant_grad"   (rtos (ram:get 'project 'cantGradLimit) 2 0))
      (set_tile "ed_form_w"      (rtos (ram:get 'project 'formationWidth) 2 2))
      (set_tile "ed_cut_slp"     (rtos (ram:get 'project 'sideSlopeCut) 2 2))
      (set_tile "ed_fill_slp"    (rtos (ram:get 'project 'sideSlopeFill) 2 2))

      (start_list "pop_gauge")
      (mapcar 'add_list '("BG" "MG" "Dual Gauge"))
      (end_list)
      (set_tile "pop_gauge"
        (cond
          ((= (ram:get 'project 'gaugeMode) "BG") "0")
          ((= (ram:get 'project 'gaugeMode) "MG") "1")
          (T "2")
        )
      )

      (setq scales '("1:500" "1:1000" "1:2000" "1:2500"))
      (start_list "pop_scale")
      (mapcar 'add_list scales)
      (end_list)
      (setq scIdx (vl-position (strcat "1:" (rtos (ram:get 'project 'plotScale) 2 0)) scales))
      (set_tile "pop_scale" (itoa (if scIdx scIdx 1)))

      (start_list "pop_stafmt")
      (mapcar 'add_list '("0+000.000" "KM 0.000"))
      (end_list)
      (set_tile "pop_stafmt" (if (= (ram:get 'project 'stationFormat) "KM") "1" "0"))

      (ram:set-status "Configure project defaults, plot scale, and railway design parameters.")

      (action_tile "btn_new"     "(ram:pm-apply-tiles)(done_dialog 1)")
      (action_tile "btn_open"    "(done_dialog 2)")
      (action_tile "btn_save"    "(ram:pm-apply-tiles)(done_dialog 3)")
      (action_tile "btn_save_as" "(ram:pm-apply-tiles)(done_dialog 4)")
      (action_tile "btn_apply"   "(ram:pm-apply-tiles)(done_dialog 5)")
      (action_tile "cancel"      "(done_dialog 0)")

      (setq act (start_dialog))
      (unload_dialog dclId)

      (cond
        ((= act 1)
         (setq *RAM:DATA* (ram:default-state))
         (ram:create-project-layers)
         (princ "\n[RAM] New project initialized with v1.0 AutoCAD layers.")
        )
        ((= act 2)
         (setq fPath (getfiled "Open Railway Alignment Project" (ram:get 'project 'folder) "ram" 4))
         (if fPath
           (if (ram:load-ram-file fPath)
             (progn
               (ram:create-project-layers)
               (alert (strcat "Loaded project:\n" (ram:get 'project 'name)))
             )
             (alert "Invalid or unreadable .ram project file.")
           )
         )
        )
        ((= act 3)
         (setq fPath (ram:get 'project 'filePath))
         (if (or (not fPath) (= fPath ""))
           (setq fPath (getfiled "Save Railway Alignment Project" (ram:get 'project 'folder) "ram" 1))
         )
         (if fPath
           (progn
             (ram:save-ram-file fPath)
             (princ (strcat "\n[RAM] Project saved: " fPath))
           )
         )
        )
        ((= act 4)
         (setq fPath (getfiled "Save Project As" (ram:get 'project 'folder) "ram" 1))
         (if fPath
           (progn
             (ram:save-ram-file fPath)
             (princ (strcat "\n[RAM] Project saved as: " fPath))
           )
         )
        )
        ((= act 5)
         (ram:create-project-layers)
         (ram:mark-dirty 'halign)
         (princ "\n[RAM] Project settings applied.")
        )
      )
    )
  )
)

(defun ram:pm-apply-tiles ( / gIdx gMode scVal fmt )
  (ram:set 'project 'name           (get_tile "ed_proj_name"))
  (ram:set 'project 'sectionName    (get_tile "ed_sec_name"))
  (ram:set 'project 'startStation   (ram:parse-chainage (get_tile "ed_start_sta")))
  (ram:set 'project 'endStation     (ram:parse-chainage (get_tile "ed_end_sta")))
  (ram:set 'project 'alignName      (get_tile "ed_align_name"))
  (ram:set 'project 'horizUnit      (get_tile "ed_h_unit"))
  (ram:set 'project 'vertUnit       (get_tile "ed_v_unit"))
  (ram:set 'project 'folder         (get_tile "ed_folder"))
  (ram:set 'project 'designSpeed    (ram:to-real (get_tile "ed_speed") 120.0))
  (ram:set 'project 'cantGradLimit  (ram:to-real (get_tile "ed_cant_grad") 720.0))
  (ram:set 'project 'formationWidth (ram:to-real (get_tile "ed_form_w") 6.85))
  (ram:set 'project 'sideSlopeCut   (ram:to-real (get_tile "ed_cut_slp") 1.5))
  (ram:set 'project 'sideSlopeFill  (ram:to-real (get_tile "ed_fill_slp") 2.0))

  (setq gIdx (atoi (get_tile "pop_gauge")))
  (setq gMode (nth gIdx '("BG" "MG" "Dual Gauge")))
  (ram:set 'project 'gaugeMode gMode)
  (ram:set 'cant 'gaugeMode gMode)
  (ram:set 'cant 'cantGradLimit (ram:to-real (get_tile "ed_cant_grad") 720.0))

  (setq scVal (nth (atoi (get_tile "pop_scale")) '(500.0 1000.0 2000.0 2500.0)))
  (ram:set 'project 'plotScale scVal)

  (setq fmt (if (= (get_tile "pop_stafmt") "1") "KM" "PLUS"))
  (ram:set 'project 'stationFormat fmt)

  (ram:set 'halign 'name (get_tile "ed_align_name"))
  (ram:set 'halign 'startChainage (ram:parse-chainage (get_tile "ed_start_sta")))
  (ram:set 'halign 'designSpeed (ram:to-real (get_tile "ed_speed") 120.0))
  (ram:pref-set 'lastFolder (get_tile "ed_folder"))
)

(princ)
