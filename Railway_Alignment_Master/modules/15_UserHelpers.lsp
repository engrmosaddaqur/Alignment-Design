;;; ===========================================================================
;;; 15_UserHelpers.lsp - Module 15: User-Friendly Utilities (v1.0)
;;;   - Guided Next-Step workflow helper for RAM Main Control Panel
;;;   - RAMFIND : Jump / Zoom to Plan, Profile, or Cross-Section at Chainage
;;;   - RAMINFO : Click in Plan View for live Chainage/Offset/GL/RL/Cant readout
;;;   - RAMLAY  : One-click Layer Visibility Toggle dialog (LT-safe DXF 62)
;;;   - RAMPLOT : Batch PDF Export for RAM_PP_* and RAM_XS_* Paper Space layouts
;;;   - RAMHELP : Built-in Quick Reference & Command Cheat-Sheet dialog
;;; ===========================================================================

;; ---------------------------------------------------------------------------
;; Guided Next-Step indicator for RAM Main Control Panel
;; ---------------------------------------------------------------------------
(defun ram:next-step-info ( / pts tris elems profSamps pvis xsecs dirtyTxt )
  (setq pts       (ram:get 'points 'list))
  (setq tris      (ram:get 'surface 'triangles))
  (setq elems     (ram:get 'halign 'elements))
  (setq profSamps (ram:get 'profile 'samples))
  (setq pvis      (ram:get 'valign 'pvis))
  (setq xsecs     (ram:get 'xsec 'sections))
  (setq dirtyTxt  (ram:dirty-summary-text))
  (cond
    ((= (length pts) 0)
     (list "Step 1: Import Survey Points (CSV) or click Load Demo." 2)
    )
    ((= (length tris) 0)
     (list "Step 2: Points ready -> Next: Build TIN Surface (Module 04)." 4)
    )
    ((= (length elems) 0)
     (list "Step 3: Surface ready -> Next: Create Horizontal Alignment (Module 05)." 5)
    )
    ((= (length profSamps) 0)
     (list "Step 4: Alignment ready -> Next: Draw Ground Profile (Module 08)." 8)
    )
    ((= (length pvis) 0)
     (list "Step 5: Profile ready -> Next: Design Vertical PVIs (Module 09)." 9)
    )
    ((= (length xsecs) 0)
     (list "Step 6: Profile designed -> Next: Generate Cross-Sections (Module 12)." 12)
    )
    ((/= dirtyTxt "All modules up to date.")
     (list "Pending edits detected -> Next: Click Rebuild All to sync drawings." 24)
    )
    (T
     (list "Project ready -> Next: Validate, Export 18-Sheet Excel, or Batch PDF." 25)
    )
  )
)

(defun ram:run-next-step ( / info code )
  (setq info (ram:next-step-info))
  (setq code (cadr info))
  (cond
    ((= code 2)  (ram:dlg-point-manager))
    ((= code 4)  (ram:dlg-surface-manager))
    ((= code 5)  (ram:dlg-horizontal-align))
    ((= code 8)  (ram:dlg-ground-profile))
    ((= code 9)  (ram:dlg-vertical-align))
    ((= code 12) (ram:dlg-xsec-sheets))
    ((= code 24) (ram:rebuild-all))
    ((= code 25) (ram:print-validation-report))
    (T           (princ))
  )
)

;; ---------------------------------------------------------------------------
;; RAMFIND - Jump / Zoom to Chainage in Plan, Profile, or Cross-Section View
;; ---------------------------------------------------------------------------
(defun ram:jump-to-chainage ( sta viewMode / pt insPt hScale vScale vExag s0 px py
                                           xsecs bestIdx bestDiff idx xs orig cols dx dy col row )
  (cond
    ((= viewMode "Plan")
     (if (and (fboundp 'ram:ha-point-at-sta) (> (length (ram:get 'halign 'elements)) 0))
       (progn
         (setq pt (ram:ha-point-at-sta sta))
         (if pt
           (progn
             (command "_.ZOOM" "_C" (list (car pt) (cadr pt)) 80.0)
             (princ (strcat "\n[RAM] Zoomed Plan to STA " (ram:fmt-chainage-eq sta 3)))
           )
           (alert (strcat "Station outside horizontal alignment range: " (ram:fmt-chainage-eq sta 3)))
         )
       )
       (alert "No horizontal alignment defined yet.")
     )
    )
    ((= viewMode "Profile")
     (if (> (length (ram:get 'profile 'samples)) 0)
       (progn
         (setq insPt  (ram:get 'profile 'insertPt))
         (if (not insPt) (setq insPt '(0.0 0.0 0.0)))
         (setq hScale (ram:get 'profile 'hScale))
         (setq vScale (ram:get 'profile 'vScale))
         (if (or (not hScale) (<= hScale 0.0)) (setq hScale 1000.0))
         (if (or (not vScale) (<= vScale 0.0)) (setq vScale 100.0))
         (setq vExag (/ hScale vScale))
         (setq s0 (car (car (ram:get 'profile 'samples))))
         (setq px (+ (car insPt) (- sta s0)))
         (setq py (+ (cadr insPt) (* 10.0 vExag)))
         (command "_.ZOOM" "_C" (list px py) (* 120.0 (max 0.5 (/ vExag 10.0))))
         (princ (strcat "\n[RAM] Zoomed Profile to STA " (ram:fmt-chainage-eq sta 3)))
       )
       (alert "No ground profile drawn yet. Run RAMPROF first.")
     )
    )
    ((= viewMode "Cross-Section")
     (setq xsecs (ram:get 'xsec 'sections))
     (setq orig  (ram:get 'xsec 'gridOrigin))
     (if (and (> (length xsecs) 0) orig)
       (progn
         (setq bestIdx 0 bestDiff 1e12 idx 0)
         (foreach xs xsecs
           (if (< (abs (- (nth 0 xs) sta)) bestDiff)
             (setq bestDiff (abs (- (nth 0 xs) sta)) bestIdx idx)
           )
           (setq idx (1+ idx))
         )
         (setq cols (if (ram:get 'xsec 'gridCols) (ram:get 'xsec 'gridCols) 4))
         (setq dx   (if (ram:get 'xsec 'gridDx)   (ram:get 'xsec 'gridDx)   70.4))
         (setq dy   (if (ram:get 'xsec 'gridDy)   (ram:get 'xsec 'gridDy)   38.0))
         (setq col  (rem bestIdx cols))
         (setq row  (/ bestIdx cols))
         (setq px   (+ (car orig) (* col dx)))
         (setq py   (- (cadr orig) (* row dy)))
         (command "_.ZOOM" "_C" (list px py) (max 40.0 (* dx 0.85)))
         (princ (strcat "\n[RAM] Zoomed to Cross-Section near STA "
                        (ram:fmt-chainage-eq (nth 0 (nth bestIdx xsecs)) 3)))
       )
       (alert "No cross-sections generated yet. Run RAMXSEC first.")
     )
    )
  )
  (princ)
)

(defun ram:dlg-find-chainage ( / dclFile dclId staStr viewIdx act views )
  (setq dclFile (ram:path "dcl/RAM_Helpers.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_find_chainage" dclId)))
    (progn (alert "Failed to load RAM_Helpers.dcl (ram_find_chainage).") nil)
    (progn
      (setq views '("Plan" "Profile" "Cross-Section"))
      (set_tile "ed_jump_sta" (ram:fmt-chainage-eq (ram:get 'project 'startStation) 0))
      (start_list "pop_jump_view")
      (mapcar 'add_list views)
      (end_list)
      (set_tile "pop_jump_view" "0")
      (set_tile "txt_jump_hint" "Tip: Enter 1250 or 1+250. Plan, Profile, or nearest X-Section.")

      (action_tile "accept"
        "(setq staStr (get_tile \"ed_jump_sta\"))
         (setq viewIdx (atoi (get_tile \"pop_jump_view\")))
         (done_dialog 1)"
      )
      (action_tile "cancel" "(done_dialog 0)")
      (setq act (start_dialog))
      (unload_dialog dclId)
      (if (= act 1)
        (ram:jump-to-chainage (ram:parse-chainage staStr) (nth viewIdx views))
      )
    )
  )
  (princ)
)

;; ---------------------------------------------------------------------------
;; RAMINFO - Live Click Inquiry (Chainage, Offset L/R, GL, RL, Cant, Structure)
;; ---------------------------------------------------------------------------
;; Finite-difference tangent azimuth at station (safe on tangents, arcs & spirals)
(defun ram:ha-azimuth-at-sta (sta / elems s0 sEnd ds p1 p2 )
  (setq elems (ram:get 'halign 'elements))
  (if (or (= (length elems) 0) (not (fboundp 'ram:ha-point-at-sta)))
    0.0
    (progn
      (setq s0   (ram:get 'halign 'startChainage))
      (setq sEnd (cdr (assoc 'endSta (last elems))))
      (setq ds   0.25)
      (setq p1   (ram:ha-point-at-sta (max s0 (- sta ds))))
      (setq p2   (ram:ha-point-at-sta (min sEnd (+ sta ds))))
      (if (and p1 p2 (> (ram:dist2d (list (car p1) (cadr p1)) (list (car p2) (cadr p2))) 1e-6))
        (angle (list (car p1) (cadr p1)) (list (car p2) (cadr p2)))
        0.0
      )
    )
  )
)

(defun ram:cmd-live-inquiry ( / pt elems s0 sEnd step bestSta bestDist s p d
                                az dx dy cross offSide offMag gl rl grd grdTxt
                                pvis curves profPts bestP bestPd st nearStr msg cantTxt )
  (setq elems (ram:get 'halign 'elements))
  (if (or (= (length elems) 0) (not (fboundp 'ram:ha-point-at-sta)))
    (progn (alert "No horizontal alignment defined yet.") (princ))
    (progn
      (setq pt (getpoint "\nPick point in Plan View for live RAM inquiry: "))
      (if pt
        (progn
          (setq s0   (ram:get 'halign 'startChainage))
          (setq sEnd (cdr (assoc 'endSta (last elems))))
          (setq step 2.0 bestSta s0 bestDist 1e12 s s0)
          (while (<= s sEnd)
            (setq p (ram:ha-point-at-sta s))
            (if p
              (progn
                (setq d (ram:dist2d pt (list (car p) (cadr p))))
                (if (< d bestDist) (setq bestDist d bestSta s))
              )
            )
            (setq s (+ s step))
          )
          ;; Refine to 0.1m
          (setq s (max s0 (- bestSta 2.0)))
          (while (<= s (min sEnd (+ bestSta 2.0)))
            (setq p (ram:ha-point-at-sta s))
            (if p
              (progn
                (setq d (ram:dist2d pt (list (car p) (cadr p))))
                (if (< d bestDist) (setq bestDist d bestSta s))
              )
            )
            (setq s (+ s 0.1))
          )
          (setq p  (ram:ha-point-at-sta bestSta))
          (setq az (ram:ha-azimuth-at-sta bestSta))
          (setq dx (- (car pt) (car p)) dy (- (cadr pt) (cadr p)))
          (setq cross (- (* dx (sin az)) (* dy (cos az))))
          (setq offMag bestDist)
          (setq offSide (cond ((< offMag 0.05) "CL") ((> cross 0.0) "L") (T "R")))

          (setq gl (if (fboundp 'ram:srf-get-elev) (ram:srf-get-elev (car pt) (cadr pt)) nil))
          (setq rl nil grd nil grdTxt "N/A")
          (setq pvis (ram:get 'valign 'pvis) curves (ram:get 'valign 'curves))
          (if (and (>= (length pvis) 2) (fboundp 'ram:va-eval-elev))
            (progn
              (setq rl  (ram:va-eval-elev bestSta pvis curves))
              (setq grd (if (fboundp 'ram:va-eval-grad) (ram:va-eval-grad bestSta pvis curves) nil))
              (if grd
                (setq grdTxt
                  (if (< (abs grd) 1e-5)
                    "LEVEL (0.00%)"
                    (strcat (rtos (* 100.0 grd) 2 2) "% (1:" (rtos (/ 1.0 (abs grd)) 2 0) ")")
                  )
                )
              )
            )
            (progn
              (setq profPts (ram:get 'profile 'samples))
              (if (> (length profPts) 0)
                (progn
                  (setq bestPd 1e12 bestP nil)
                  (foreach ps profPts
                    (if (< (abs (- (nth 0 ps) bestSta)) bestPd)
                      (setq bestPd (abs (- (nth 0 ps) bestSta)) bestP ps)
                    )
                  )
                  (if bestP (setq rl (nth 2 bestP)))
                )
              )
            )
          )

          (setq cantTxt "0 mm (Tangent)")
          (foreach rec (ram:get 'cant 'records)
            (if (< (abs (- (cdr (assoc 'chainage rec)) bestSta)) 12.5)
              (setq cantTxt (strcat (rtos (cdr (assoc 'Ca rec)) 2 1) " mm ("
                                    (cdr (assoc 'gauge rec)) ", R="
                                    (rtos (cdr (assoc 'radius rec)) 2 0) "m)"))
            )
          )

          (setq nearStr "None within 25m")
          (foreach st (ram:get 'structures 'list)
            (if (< (abs (- (nth 2 st) bestSta)) 25.0)
              (setq nearStr (strcat (nth 0 st) " (" (nth 1 st) " @ " (ram:fmt-chainage-eq (nth 2 st) 1) ")"))
            )
          )

          (setq msg
            (strcat
              "RAM Live Point Inquiry\n"
              "------------------------------\n"
              "Chainage : " (ram:fmt-chainage-eq bestSta 3) "\n"
              "Offset   : " (rtos offMag 2 2) " m (" offSide ")\n"
              "Ground Z : " (if gl (strcat (rtos gl 2 3) " m") "Outside TIN") "\n"
              "Design Z : " (if rl (strcat (rtos rl 2 3) " m") "N/A") "\n"
              "Gradient : " grdTxt "\n"
              "Cut/Fill : " (if (and gl rl) (strcat (rtos (- rl gl) 2 3) " m (+Fill / -Cut)") "N/A") "\n"
              "Cant     : " cantTxt "\n"
              "Structure: " nearStr
            )
          )
          (princ (strcat "\n" msg "\n"))
          (alert msg)
        )
      )
    )
  )
  (princ)
)

;; ---------------------------------------------------------------------------
;; RAMLAY - One-Click Layer Group Visibility Toggle (LT-safe DXF 62 sign flip)
;; ---------------------------------------------------------------------------
(defun ram:set-layer-pattern-on ( pat turnOn / layEntry layName ent ed c62 )
  (setq layEntry (tblnext "LAYER" T))
  (while layEntry
    (setq layName (cdr (assoc 2 layEntry)))
    (if (wcmatch (strcase layName) (strcase pat))
      (progn
        (setq ent (tblobjname "LAYER" layName))
        (if ent
          (progn
            (setq ed  (entget ent))
            (setq c62 (abs (cdr (assoc 62 ed))))
            (if (= c62 0) (setq c62 7))
            (setq ed (subst (cons 62 (if turnOn c62 (- c62))) (assoc 62 ed) ed))
            (entmod ed)
          )
        )
      )
    )
    (setq layEntry (tblnext "LAYER"))
  )
)

(defun ram:layer-pattern-on-p ( pat / layEntry layName foundOn )
  (setq foundOn nil)
  (setq layEntry (tblnext "LAYER" T))
  (while (and layEntry (not foundOn))
    (setq layName (cdr (assoc 2 layEntry)))
    (if (and (wcmatch (strcase layName) (strcase pat))
             (> (cdr (assoc 62 layEntry)) 0))
      (setq foundOn T)
    )
    (setq layEntry (tblnext "LAYER"))
  )
  foundOn
)

(defun ram:dlg-layer-toggle ( / dclFile dclId act states )
  (setq dclFile (ram:path "dcl/RAM_Helpers.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_layer_toggle" dclId)))
    (progn (alert "Failed to load RAM_Helpers.dcl (ram_layer_toggle).") nil)
    (progn
      (set_tile "tg_pts"      (if (ram:layer-pattern-on-p "RAM-PT-*") "1" "0"))
      (set_tile "tg_tin"      (if (ram:layer-pattern-on-p "RAM-SRF-TIN") "1" "0"))
      (set_tile "tg_contours" (if (ram:layer-pattern-on-p "RAM-SRF-CONTOUR*") "1" "0"))
      (set_tile "tg_halign"   (if (ram:layer-pattern-on-p "RAM-HAL-*") "1" "0"))
      (set_tile "tg_cant"     (if (ram:layer-pattern-on-p "RAM-CANT-*") "1" "0"))
      (set_tile "tg_prof"     (if (ram:layer-pattern-on-p "RAM-PROF-*") "1" "0"))
      (set_tile "tg_xsec"     (if (ram:layer-pattern-on-p "RAM-XSEC-*") "1" "0"))
      (set_tile "tg_str"      (if (ram:layer-pattern-on-p "RAM-STR-*") "1" "0"))

      (action_tile "btn_all_on"
        "(foreach k '(\"tg_pts\" \"tg_tin\" \"tg_contours\" \"tg_halign\" \"tg_cant\" \"tg_prof\" \"tg_xsec\" \"tg_str\") (set_tile k \"1\"))"
      )
      (action_tile "btn_all_off"
        "(foreach k '(\"tg_tin\" \"tg_contours\" \"tg_cant\" \"tg_xsec\") (set_tile k \"0\"))"
      )
      (action_tile "accept"
        "(setq states
           (list
             (cons \"RAM-PT-*\"          (= (get_tile \"tg_pts\") \"1\"))
             (cons \"RAM-SRF-TIN\"       (= (get_tile \"tg_tin\") \"1\"))
             (cons \"RAM-SRF-CONTOUR*\"  (= (get_tile \"tg_contours\") \"1\"))
             (cons \"RAM-HAL-*\"         (= (get_tile \"tg_halign\") \"1\"))
             (cons \"RAM-CANT-*\"        (= (get_tile \"tg_cant\") \"1\"))
             (cons \"RAM-PROF-*\"        (= (get_tile \"tg_prof\") \"1\"))
             (cons \"RAM-XSEC-*\"        (= (get_tile \"tg_xsec\") \"1\"))
             (cons \"RAM-STR-*\"         (= (get_tile \"tg_str\") \"1\"))
           )
         )
         (done_dialog 1)"
      )
      (action_tile "cancel" "(done_dialog 0)")
      (setq act (start_dialog))
      (unload_dialog dclId)

      (if (= act 1)
        (progn
          (foreach pair states
            (ram:set-layer-pattern-on (car pair) (cdr pair))
          )
          (vl-catch-all-apply 'command (list "_.REGEN"))
          (princ "\n[RAM] Layer visibility updated.")
        )
      )
    )
  )
  (princ)
)

;; ---------------------------------------------------------------------------
;; RAMPLOT - Paper-Size Aware Batch PDF Export + Combined Publish Set (.dsd)
;; ---------------------------------------------------------------------------
(defun ram:write-dsd-file (dsdPath dwgPath layNames outPdf / fp )
  (setq fp (open dsdPath "w"))
  (if fp
    (progn
      (write-line "[DWF6Version]" fp)
      (write-line "Ver=1" fp)
      (write-line "[DWF6MinorVersion]" fp)
      (write-line "MinorVer=1" fp)
      (foreach lName layNames
        (write-line (strcat "[DWF6Sheet:" lName "]") fp)
        (write-line (strcat "DWG=" dwgPath) fp)
        (write-line (strcat "Layout=" lName) fp)
        (write-line "Setup=" fp)
        (write-line (strcat "OriginalSheetPath=" dwgPath) fp)
      )
      (write-line "[Target]" fp)
      (write-line "Type=6" fp)
      (write-line (strcat "DWF=" outPdf) fp)
      (write-line "OUT=" fp)
      (write-line "PWD=" fp)
      (write-line "[PdfOptions]" fp)
      (write-line "IncludeHyperlinks=FALSE" fp)
      (write-line "CreateBookmarks=TRUE" fp)
      (close fp)
      T
    )
    nil
  )
)

(defun ram:cmd-batch-pdf ( / outDir layNames oldTab oldCmd count pdfFile paperSz
                             sSize dwgPath dsdFile combinedPdf err )
  (setq layNames '())
  (foreach lName (layoutlist)
    (if (wcmatch (strcase lName) "RAM_PP_*,RAM_XS_*")
      (setq layNames (cons lName layNames))
    )
  )
  (setq layNames (reverse layNames))
  (if (= (length layNames) 0)
    (alert "No RAM layouts found (RAM_PP_* / RAM_XS_*).\nGenerate layouts first using RAMSHEET or RAMXSHEET.")
    (progn
      (setq outDir (ram:get 'project 'folder))
      (if (or (not outDir) (= outDir "")) (setq outDir (vl-string-right-trim "\\/" (getvar "DWGPREFIX"))))
      (setq sSize   (strcase (ram:safe-str (ram:get 'layouts 'sheetSize))))
      (setq paperSz (if (= sSize "A3")
                      "ISO full bleed A3 (420.00 x 297.00 MM)"
                      "ISO full bleed A1 (841.00 x 594.00 MM)"))
      (setq oldTab (getvar "CTAB"))
      (setq oldCmd (getvar "CMDECHO"))
      (setvar "CMDECHO" 0)
      (setq count 0)
      (foreach lName layNames
        (setq pdfFile (strcat (vl-string-right-trim "\\/" outDir) "\\" lName ".pdf"))
        (if (findfile pdfFile) (vl-file-delete pdfFile))
        (setvar "CTAB" lName)
        (setq err
          (vl-catch-all-apply 'command
            (list "_.-PLOT" "_Y" lName "DWG To PDF.pc3" paperSz
                  "_M" "_L" "_N" "_E" "_F" "_C" "_Y" "acad.ctb" "_Y" "_N" "_N" "_N" pdfFile "_N" "_Y")
          )
        )
        (if (not (vl-catch-all-error-p err))
          (setq count (1+ count))
          (princ (strcat "\n[RAM] PDF plot failed for " lName ": " (vl-catch-all-error-message err)))
        )
      )
      (setvar "CTAB" oldTab)
      (setvar "CMDECHO" oldCmd)
      (setq dwgPath     (strcat (getvar "DWGPREFIX") (getvar "DWGNAME")))
      (setq dsdFile     (strcat (vl-string-right-trim "\\/" outDir) "\\RAM_Batch_Publish.dsd"))
      (setq combinedPdf (strcat (vl-string-right-trim "\\/" outDir) "\\RAM_Combined_Sheets.pdf"))
      (ram:write-dsd-file dsdFile dwgPath layNames combinedPdf)
      (alert (strcat "Batch PDF Export (" (if (= sSize "A3") "A3" "A1") ") finished.\nExported "
                     (itoa count) " of " (itoa (length layNames)) " sheet(s) to:\n" outDir
                     "\n\nCombined publish set saved:\n" dsdFile
                     "\n(Run PUBLISH -> Load .dsd for one combined multi-sheet PDF.)"))
    )
  )
  (princ)
)

;; ---------------------------------------------------------------------------
;; RAMHELP - Built-in Quick Reference & Command Cheat-Sheet Dialog
;; ---------------------------------------------------------------------------
(defun ram:dlg-quick-help ( / dclFile dclId act lines )
  (setq dclFile (ram:path "dcl/RAM_Helpers.dcl"))
  (setq dclId (load_dialog dclFile))
  (if (or (not dclId) (not (new_dialog "ram_quick_help" dclId)))
    (progn (alert "Failed to load RAM_Helpers.dcl (ram_quick_help).") nil)
    (progn
      (setq lines
        '(
          "=== QUICK START WORKFLOW ==="
          "  1. RAMDEMO   -> Load instant sample railway corridor (25 pts, TIN, PIs, PVIs)"
          "  2. RAMPROJ   -> Project scale, BG/MG gauge, criteria & title block"
          "  3. RAMIMP    -> Import PENZD CSV/TXT (duplicate-safe + bad-line report)"
          "  4. RAMSRF    -> Build TIN surface, breaklines, contours & RAMSPOT labels"
          "  5. RAMHA     -> Horizontal alignment (cubic spirals, Track-2, sta equations)"
          "  6. RAMPROF   -> Ground profile, PVI tangents, 1:N GRAD & RL band"
          "  7. RAMVA     -> Design vertical PVIs / parabolic curves"
          "  8. RAMXSEC   -> Cross-sections, cut/fill hatch & Prismoidal volumes"
          "  9. RAMSHEET  -> Framed A1/A3 Plan & Profile layouts (+ Earthwork box)"
          " 10. RAMXSHEET -> Synced A1/A3 Cross-Section layouts"
          " 11. RAMPLOT   -> Batch export all RAM_PP_* / RAM_XS_* layouts to PDF"
          ""
          "=== PRODUCTIVITY SHORTCUTS ==="
          "  RAM / RM     -> Open Main Control Panel"
          "  RAMFIND      -> Jump/Zoom to Plan, Profile, or X-Section at Chainage"
          "  RAMINFO      -> Click in Plan View for Chainage/Offset/GL/RL/Cant"
          "  RAMLAY       -> One-click Layer visibility toggle"
          "  RAMVALID     -> Engineering checks with recommended fix hints"
          "  RAMBUILD     -> Rebuild All dynamic layers (1-step Undo + .bak backup)"
          "  RAMLANDXML   -> Export LandXML 1.2 (TIN + Line/Spiral/Curve + PVIs)"
          "  RAMXMLIN     -> Import LandXML 1.2 (<P> points & <PVI> profile)"
          "  RAMMENU      -> Reload CAD Tools Menu Bar & Ribbon Tab"
        )
      )
      (start_list "lst_help")
      (mapcar 'add_list lines)
      (end_list)

      (action_tile "btn_demo" "(done_dialog 1)")
      (action_tile "btn_menu" "(done_dialog 2)")
      (action_tile "cancel"   "(done_dialog 0)")
      (setq act (start_dialog))
      (unload_dialog dclId)
      (cond
        ((= act 1) (if (fboundp 'ram:load-demo-project) (ram:load-demo-project)))
        ((= act 2) (if (fboundp 'ram:ensure-cadtools-ui) (ram:ensure-cadtools-ui T)))
      )
    )
  )
  (princ)
)

;; Direct shortcut commands
(defun c:RAMFIND () (ram:dlg-find-chainage) (princ))
(defun c:RAMINFO () (ram:cmd-live-inquiry) (princ))
(defun c:RAMLAY  () (ram:dlg-layer-toggle) (princ))
(defun c:RAMPLOT () (ram:cmd-batch-pdf) (princ))
(defun c:RAMHELP () (ram:dlg-quick-help) (princ))

(princ)
