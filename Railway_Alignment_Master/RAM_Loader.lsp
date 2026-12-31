;;; ===========================================================================
;;; Railway Alignment Master (RAM) - Main Loader & Command Dispatcher
;;; AutoCAD AutoLISP Entry Point
;;; Author  : Mosaddaq
;;; Version : 1.0
;;; Command : RAM
;;; Default Install Path: C:\CAD Tools\Alignment Design
;;; ===========================================================================

(vl-load-com)

(defun ram:resolve-root ( / found p )
  (cond
    ((and (boundp '*RAM:ROOT*) *RAM:ROOT* (vl-file-directory-p *RAM:ROOT*))
     *RAM:ROOT*
    )
    ((setq found (findfile "RAM_Loader.lsp"))
     (vl-filename-directory found)
    )
    ((vl-file-directory-p "C:/CAD Tools/Alignment Design")
     "C:/CAD Tools/Alignment Design"
    )
    ((setq found (findfile "Railway_Alignment_Master/RAM_Loader.lsp"))
     (vl-filename-directory found)
    )
    (T
     (setq p (getvar "DWGPREFIX"))
     (if (vl-file-directory-p (strcat p "Railway_Alignment_Master"))
       (strcat p "Railway_Alignment_Master")
       (vl-string-right-trim "\\/" p)
     )
    )
  )
)

(setq *RAM:ROOT* (ram:resolve-root))

(defun ram:path (relPath / )
  (strcat (vl-string-right-trim "\\/" *RAM:ROOT*) "/" relPath)
)

(defun ram:load-file (relPath / fullPath err )
  (setq fullPath (ram:path relPath))
  (if (findfile fullPath)
    (progn
      (setq err (vl-catch-all-apply 'load (list fullPath)))
      (if (vl-catch-all-error-p err)
        (progn
          (princ (strcat "\n[RAM ERROR] Failed loading " relPath ": "
                         (vl-catch-all-error-message err)))
          nil
        )
        T
      )
    )
    (progn
      (princ (strcat "\n[RAM ERROR] File not found: " fullPath))
      nil
    )
  )
)

(defun ram:bootstrap ( / files ok )
  (setq files
    (list
      "config/RAM_Config.lsp"
      "core/RAM_DataStore.lsp"
      "core/RAM_UI.lsp"
      "core/RAM_Reactors.lsp"
      "core/RAM_NOD.lsp"
      "core/RAM_Layers.lsp"
      "core/RAM_Math.lsp"
      "core/RAM_DynamicUpdate.lsp"
      "core/RAM_Validation.lsp"
      "core/RAM_Export.lsp"
      "modules/01_ProjectManager.lsp"
      "modules/02_SurveyPoints.lsp"
      "modules/03_PointGroups.lsp"
      "modules/04_SurfaceManager.lsp"
      "modules/05_HorizontalAlign.lsp"
      "modules/06_GeometryEditor.lsp"
      "modules/07_ChainageCant.lsp"
      "modules/08_ProfileDesign.lsp"
      "modules/09_VerticalAlign.lsp"
      "modules/10_DataBands.lsp"
      "modules/11_TablesReports.lsp"
      "modules/12_CrossSectionSheets.lsp"
      "modules/13_Structures.lsp"
    )
  )
  (setq ok T)
  (foreach f files
    (if (not (ram:load-file f))
      (setq ok nil)
    )
  )
  (if ok
    (progn
      (ram:init-state)
      (if (fboundp 'ram:nod-autoload-check) (ram:nod-autoload-check))
      (princ "\n==========================================================")
      (princ "\n  Railway Alignment Master v1.0 loaded successfully.")
      (princ "\n  Developer : Mosaddaq")
      (princ (strcat "\n  Root Path : " *RAM:ROOT*))
      (princ "\n  Type RAM to open the Main Control Panel.")
      (princ "\n==========================================================\n")
    )
    (princ "\n[RAM WARNING] One or more files failed to load. Check paths above.\n")
  )
  ok
)

(defun ram:len-str (lst / )
  (itoa (if (listp lst) (length lst) 0))
)

(defun c:RAM ( / dclFile dclId result loopFlag oldErr )
  (setq oldErr *error*)
  (defun *error* (msg)
    (if (and dclId (> dclId 0)) (unload_dialog dclId))
    (if (not (member msg '("Function cancelled" "quit / exit abort")))
      (princ (strcat "\n[RAM ERROR] " msg))
    )
    (setq *error* oldErr)
    (princ)
  )

  (setq dclFile (ram:path "dcl/RAM_Main.dcl"))
  (if (not (findfile dclFile))
    (progn
      (alert (strcat "Missing DCL file:\n" dclFile))
      (setq *error* oldErr)
      (princ)
    )
    (progn
      (setq loopFlag T)
      (while loopFlag
        (setq dclId (load_dialog dclFile))
        (if (or (not dclId) (not (new_dialog "ram_main_panel" dclId)))
          (progn
            (alert "Could not initialize Main Control Panel dialog (ram_main_panel).")
            (setq loopFlag nil)
          )
          (progn
            (set_tile "txt_proj_name"   (ram:safe-str (ram:get 'project 'name)))
            (set_tile "txt_align_name"  (ram:safe-str (ram:get 'project 'alignName)))
            (set_tile "txt_scale_fmt"
              (strcat
                "Scale 1:" (rtos (ram:get 'project 'plotScale) 2 0)
                "  |  Gauge: " (ram:safe-str (ram:get 'project 'gaugeMode))
                "  |  Format: " (if (= (ram:get 'project 'stationFormat) "KM") "KM 0.000" "0+000.000")
              )
            )
            (set_tile "txt_counts"
              (strcat
                "Points: " (ram:len-str (ram:get 'points 'list))
                "  |  TIN: " (ram:len-str (ram:get 'surface 'triangles))
                "  |  Elements: " (ram:len-str (ram:get 'halign 'elements))
                "  |  PVIs: " (ram:len-str (ram:get 'valign 'pvis))
                "  |  Structs: " (ram:len-str (ram:get 'structures 'list))
                "  |  XSec: " (ram:len-str (ram:get 'xsec 'sections))
              )
            )
            (set_tile "txt_dirty_state" (ram:dirty-summary-text))

            (action_tile "btn_m01"    "(done_dialog 1)")
            (action_tile "btn_m02"    "(done_dialog 2)")
            (action_tile "btn_m03"    "(done_dialog 3)")
            (action_tile "btn_m04"    "(done_dialog 4)")
            (action_tile "btn_m05"    "(done_dialog 5)")
            (action_tile "btn_m06"    "(done_dialog 6)")
            (action_tile "btn_m07"    "(done_dialog 7)")
            (action_tile "btn_m08"    "(done_dialog 8)")
            (action_tile "btn_m09"    "(done_dialog 9)")
            (action_tile "btn_bands"  "(done_dialog 10)")
            (action_tile "btn_m11"    "(done_dialog 11)")
            (action_tile "btn_m12"    "(done_dialog 12)")
            (action_tile "btn_m13"    "(done_dialog 13)")

            (action_tile "btn_upd_sel"   "(done_dialog 21)")
            (action_tile "btn_upd_align" "(done_dialog 22)")
            (action_tile "btn_upd_prof"  "(done_dialog 23)")
            (action_tile "btn_upd_all"   "(done_dialog 24)")
            (action_tile "btn_validate"  "(done_dialog 25)")

            (action_tile "cancel" "(done_dialog 0)")

            (setq result (start_dialog))
            (unload_dialog dclId)
            (setq dclId nil)

            (cond
              ((= result 0)  (setq loopFlag nil))
              ((= result 1)  (ram:dlg-project-manager))
              ((= result 2)  (ram:dlg-point-manager))
              ((= result 3)  (ram:dlg-point-groups))
              ((= result 4)  (ram:dlg-surface-manager))
              ((= result 5)  (ram:dlg-horizontal-align))
              ((= result 6)  (ram:dlg-geometry-editor))
              ((= result 7)  (ram:dlg-chainage-cant))
              ((= result 8)  (ram:dlg-ground-profile))
              ((= result 9)  (ram:dlg-vertical-align))
              ((= result 10) (ram:dlg-data-bands))
              ((= result 11) (ram:dlg-tables-export))
              ((= result 12) (ram:dlg-xsec-sheets))
              ((= result 13) (ram:dlg-structures))
              ((= result 21) (ram:cmd-refresh-selected))
              ((= result 22) (ram:rebuild-alignment))
              ((= result 23) (ram:rebuild-profile))
              ((= result 24) (ram:rebuild-all))
              ((= result 25) (ram:print-validation-report))
              (T             (setq loopFlag nil))
            )
          )
        )
      )
      (setq *error* oldErr)
      (princ)
    )
  )
)

;; Direct shortcut commands
(defun c:RAMPROJ     () (ram:dlg-project-manager) (princ))
(defun c:RAMIMP      () (ram:dlg-survey-import) (princ))
(defun c:RAMPTS      () (ram:dlg-point-manager) (princ))
(defun c:RAMEDITPT   () (ram:cmd-pick-edit-point) (princ))
(defun c:RAMGRP      () (ram:dlg-point-groups) (princ))
(defun c:RAMSRF      () (ram:dlg-surface-manager) (princ))
(defun c:RAMHA       () (ram:dlg-horizontal-align) (princ))
(defun c:RAMGEO      () (ram:dlg-geometry-editor) (princ))
(defun c:RAMCANT     () (ram:dlg-chainage-cant) (princ))
(defun c:RAMCANTDIAG () (ram:with-undo 'ram:draw-cant-diagram) (princ))
(defun c:RAMPROF     () (ram:dlg-ground-profile) (princ))
(defun c:RAMVA       () (ram:dlg-vertical-align) (princ))
(defun c:RAMBAND     () (ram:dlg-data-bands) (princ))
(defun c:RAMTBL      () (ram:dlg-tables-export) (princ))
(defun c:RAMXSEC     () (ram:dlg-xsec-sheets) (princ))
(defun c:RAMSHEET    () (ram:with-undo 'ram:create-paper-space-layouts) (princ))
(defun c:RAMMASS     () (ram:with-undo 'ram:draw-mass-haul-diagram) (princ))
(defun c:RAMSTR      () (ram:dlg-structures) (princ))
(defun c:RAMBUILD    () (ram:rebuild-all) (princ))
(defun c:RAMVALID    () (ram:print-validation-report) (princ))

(ram:bootstrap)
(princ)
