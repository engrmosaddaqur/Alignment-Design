;;; ===========================================================================
;;; 17_MultiManager.lsp - Module 17: Multi-Alignment & Multi-Surface
;;; Commands: RAMALNMGR (Main/Loop/Siding/Yard), RAMSRFMGR (EG/Subgrade/FG)
;;; Safely swaps active state in *RAM:DATA* and triggers dynamic rebuild.
;;; ===========================================================================

(defun ram:multi-get-section (secKey / )
  (ram:init-state)
  (cdr (assoc secKey *RAM:DATA*))
)

(defun ram:multi-set-section (secKey val / old )
  (ram:init-state)
  (setq old (assoc secKey *RAM:DATA*))
  (if old
    (setq *RAM:DATA* (subst (cons secKey val) old *RAM:DATA*))
    (setq *RAM:DATA* (append *RAM:DATA* (list (cons secKey val))))
  )
  val
)

;; ---------------------------------------------------------------------------
;; Multi-Alignment Repository
;; Entry: (name halignAlist chainageAlist cantAlist valignAlist)
;; ---------------------------------------------------------------------------
(defun ram:multi-align-list ( / lst )
  (setq lst (cdr (assoc 'alignments *RAM:DATA*)))
  (if (listp lst) lst '())
)

(defun ram:multi-save-current-align (name / repo entry filtered )
  (if (or (not name) (= (vl-string-trim " " name) ""))
    (setq name (ram:safe-str (ram:get 'halign 'name)))
  )
  (if (= name "") (setq name "Main Line Alignment"))
  (ram:set 'halign 'name name)
  (ram:set 'project 'alignName name)
  (setq repo (ram:multi-align-list))
  (setq entry
    (list name
          (ram:multi-get-section 'halign)
          (ram:multi-get-section 'chainage)
          (ram:multi-get-section 'cant)
          (ram:multi-get-section 'valign))
  )
  (setq filtered (vl-remove-if '(lambda (x) (= (strcase (car x)) (strcase name))) repo))
  (ram:multi-set-section 'alignments (append filtered (list entry)))
  name
)

(defun ram:multi-load-align (name / repo match )
  (setq repo (ram:multi-align-list))
  (setq match (car (vl-remove-if-not '(lambda (x) (= (strcase (car x)) (strcase name))) repo)))
  (if match
    (progn
      (ram:multi-save-current-align (ram:get 'halign 'name))
      (ram:multi-set-section 'halign   (nth 1 match))
      (ram:multi-set-section 'chainage (nth 2 match))
      (ram:multi-set-section 'cant     (nth 3 match))
      (ram:multi-set-section 'valign   (nth 4 match))
      (ram:set 'project 'alignName (nth 0 match))
      (ram:set 'profile 'alignName (nth 0 match))
      (ram:mark-dirty 'halign)
      (if (fboundp 'ram:reattach-all-reactors) (ram:reattach-all-reactors))
      (if (fboundp 'ram:auto-sync-if-enabled) (ram:auto-sync-if-enabled))
      (princ (strcat "\n[RAM] Switched active alignment to: " (nth 0 match)))
      T
    )
    nil
  )
)

(defun ram:dlg-multi-align-mgr ( / dclFile dclId loop repo idx aName act sel )
  (ram:multi-save-current-align (ram:get 'halign 'name))
  (setq dclFile (ram:path "dcl/RAM_MultiMgr.dcl"))
  (setq loop T)
  (while loop
    (setq repo (ram:multi-align-list))
    (setq dclId (load_dialog dclFile))
    (if (or (not dclId) (not (new_dialog "ram_multi_align_mgr" dclId)))
      (progn (alert "Failed to load RAM_MultiMgr.dcl") (setq loop nil))
      (progn
        (start_list "lst_alns")
        (foreach item repo
          (add_list
            (strcat (if (= (strcase (car item)) (strcase (ram:safe-str (ram:get 'halign 'name)))) "* " "  ")
                    (car item)
                    "  |  PIs: " (itoa (length (cdr (assoc 'pis (nth 1 item)))))
                    "  |  PVIs: " (itoa (length (cdr (assoc 'pvis (nth 4 item))))))
          )
        )
        (end_list)
        (set_tile "lst_alns" "0")
        (set_tile "ed_aln_name" (ram:safe-str (ram:get 'halign 'name)))
        (action_tile "lst_alns"
          "(setq idx (atoi $value))(if (< idx (length repo)) (set_tile \"ed_aln_name\" (car (nth idx repo))))"
        )
        (action_tile "btn_save_cur" "(setq aName (get_tile \"ed_aln_name\"))(done_dialog 1)")
        (action_tile "btn_new"      "(setq aName (get_tile \"ed_aln_name\"))(done_dialog 2)")
        (action_tile "btn_switch"   "(setq idx (atoi (get_tile \"lst_alns\")))(done_dialog 3)")
        (action_tile "btn_del"      "(setq idx (atoi (get_tile \"lst_alns\")))(done_dialog 4)")
        (action_tile "cancel"       "(done_dialog 0)")
        (setq act (start_dialog))
        (unload_dialog dclId)
        (cond
          ((= act 0) (setq loop nil))
          ((= act 1)
           (ram:multi-save-current-align aName)
           (princ (strcat "\n[RAM] Saved active alignment as: " aName))
          )
          ((= act 2)
           (if (= (vl-string-trim " " aName) "")
             (setq aName (strcat "Loop-" (itoa (1+ (length repo)))))
           )
           (ram:multi-save-current-align aName)
           (princ (strcat "\n[RAM] Created/cloned alignment: " aName))
          )
          ((= act 3)
           (if (and (>= idx 0) (< idx (length repo)))
             (progn
               (setq sel (car (nth idx repo)))
               (ram:multi-load-align sel)
               (setq loop nil)
             )
           )
          )
          ((= act 4)
           (if (<= (length repo) 1)
             (alert "Cannot delete the last alignment.")
             (if (and (>= idx 0) (< idx (length repo)))
               (ram:multi-set-section 'alignments (ram:remove-nth idx repo))
             )
           )
          )
        )
      )
    )
  )
)

;; ---------------------------------------------------------------------------
;; Multi-Surface Repository
;; Entry: (name surfaceAlist)
;; ---------------------------------------------------------------------------
(defun ram:multi-srf-list ( / lst )
  (setq lst (cdr (assoc 'surfaces *RAM:DATA*)))
  (if (listp lst) lst '())
)

(defun ram:multi-save-current-srf (name / repo entry filtered )
  (if (or (not name) (= (vl-string-trim " " name) ""))
    (setq name (ram:safe-str (ram:get 'surface 'name)))
  )
  (if (= name "") (setq name "Existing Ground Surface"))
  (ram:set 'surface 'name name)
  (ram:set 'profile 'surfaceName name)
  (setq repo (ram:multi-srf-list))
  (setq entry (list name (ram:multi-get-section 'surface)))
  (setq filtered (vl-remove-if '(lambda (x) (= (strcase (car x)) (strcase name))) repo))
  (ram:multi-set-section 'surfaces (append filtered (list entry)))
  name
)

(defun ram:multi-load-srf (name / repo match )
  (setq repo (ram:multi-srf-list))
  (setq match (car (vl-remove-if-not '(lambda (x) (= (strcase (car x)) (strcase name))) repo)))
  (if match
    (progn
      (ram:multi-save-current-srf (ram:get 'surface 'name))
      (ram:multi-set-section 'surface (nth 1 match))
      (ram:set 'profile 'surfaceName (nth 0 match))
      (ram:mark-dirty 'surface)
      (if (fboundp 'ram:reattach-all-reactors) (ram:reattach-all-reactors))
      (if (fboundp 'ram:auto-sync-if-enabled) (ram:auto-sync-if-enabled))
      (princ (strcat "\n[RAM] Switched active surface to: " (nth 0 match)))
      T
    )
    nil
  )
)

(defun ram:dlg-multi-srf-mgr ( / dclFile dclId loop repo idx sName act sel )
  (ram:multi-save-current-srf (ram:get 'surface 'name))
  (setq dclFile (ram:path "dcl/RAM_MultiMgr.dcl"))
  (setq loop T)
  (while loop
    (setq repo (ram:multi-srf-list))
    (setq dclId (load_dialog dclFile))
    (if (or (not dclId) (not (new_dialog "ram_multi_srf_mgr" dclId)))
      (progn (alert "Failed to load RAM_MultiMgr.dcl") (setq loop nil))
      (progn
        (start_list "lst_srfs")
        (foreach item repo
          (add_list
            (strcat (if (= (strcase (car item)) (strcase (ram:safe-str (ram:get 'surface 'name)))) "* " "  ")
                    (car item)
                    "  |  Tris: " (itoa (length (cdr (assoc 'triangles (nth 1 item)))))
                    "  |  Style: " (ram:safe-str (cdr (assoc 'style (nth 1 item)))))
          )
        )
        (end_list)
        (set_tile "lst_srfs" "0")
        (set_tile "ed_srf_name" (ram:safe-str (ram:get 'surface 'name)))
        (action_tile "lst_srfs"
          "(setq idx (atoi $value))(if (< idx (length repo)) (set_tile \"ed_srf_name\" (car (nth idx repo))))"
        )
        (action_tile "btn_save_cur" "(setq sName (get_tile \"ed_srf_name\"))(done_dialog 1)")
        (action_tile "btn_new"      "(setq sName (get_tile \"ed_srf_name\"))(done_dialog 2)")
        (action_tile "btn_switch"   "(setq idx (atoi (get_tile \"lst_srfs\")))(done_dialog 3)")
        (action_tile "btn_del"      "(setq idx (atoi (get_tile \"lst_srfs\")))(done_dialog 4)")
        (action_tile "cancel"       "(done_dialog 0)")
        (setq act (start_dialog))
        (unload_dialog dclId)
        (cond
          ((= act 0) (setq loop nil))
          ((= act 1)
           (ram:multi-save-current-srf sName)
           (princ (strcat "\n[RAM] Saved active surface as: " sName))
          )
          ((= act 2)
           (if (= (vl-string-trim " " sName) "")
             (setq sName (strcat "Surface-" (itoa (1+ (length repo)))))
           )
           (ram:multi-save-current-srf sName)
           (princ (strcat "\n[RAM] Created/cloned surface: " sName))
          )
          ((= act 3)
           (if (and (>= idx 0) (< idx (length repo)))
             (progn
               (setq sel (car (nth idx repo)))
               (ram:multi-load-srf sel)
               (setq loop nil)
             )
           )
          )
          ((= act 4)
           (if (<= (length repo) 1)
             (alert "Cannot delete the last surface.")
             (if (and (>= idx 0) (< idx (length repo)))
               (ram:multi-set-section 'surfaces (ram:remove-nth idx repo))
             )
           )
          )
        )
      )
    )
  )
)

(defun c:RAMALNMGR () (ram:dlg-multi-align-mgr) (princ))
(defun c:RAMSRFMGR () (ram:dlg-multi-srf-mgr) (princ))

(princ)
