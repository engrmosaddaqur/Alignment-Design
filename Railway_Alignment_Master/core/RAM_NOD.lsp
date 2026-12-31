;;; ===========================================================================
;;; RAM_NOD.lsp - DWG Named Object Dictionary Persistence
;;; Stores the linked .ram project path inside the DWG via vlax-ldata-put
;;; so reopening a drawing automatically offers to reload its .ram file
;;; and re-attach Visual LISP object reactors.
;;; ===========================================================================

(setq *RAM:NOD-DICT* "RAM_PROJECT_LINK")

(defun ram:nod-save-link (ramPath / )
  (if (and ramPath (> (strlen ramPath) 0) (fboundp 'vlax-ldata-put))
    (progn
      (vl-catch-all-apply 'vlax-ldata-put (list *RAM:NOD-DICT* "ramPath" ramPath))
      (vl-catch-all-apply 'vlax-ldata-put (list *RAM:NOD-DICT* "version" *RAM:VERSION*))
      (vl-catch-all-apply 'vlax-ldata-put (list *RAM:NOD-DICT* "alignHandle" (ram:safe-str (ram:get 'halign 'sourceHandle))))
      T
    )
    nil
  )
)

(defun ram:nod-get-link ( / p )
  (if (not (fboundp 'vlax-ldata-get))
    nil
    (progn
      (setq p (vl-catch-all-apply 'vlax-ldata-get (list *RAM:NOD-DICT* "ramPath")))
      (if (and (not (vl-catch-all-error-p p)) (= (type p) 'STR) (> (strlen p) 0))
        p
        nil
      )
    )
  )
)

(defun ram:nod-autoload-check ( / savedPath ah ent )
  (setq savedPath (ram:nod-get-link))
  (if (and savedPath (findfile savedPath))
    (if (ram:load-ram-file savedPath)
      (progn
        (princ (strcat "\n[RAM] Auto-loaded linked project from DWG NOD: " savedPath))
        (setq ah (ram:get 'halign 'sourceHandle))
        (if (and ah (> (strlen ah) 0))
          (progn
            (setq ent (vl-catch-all-apply 'handent (list ah)))
            (if (and ent (not (vl-catch-all-error-p ent)) (entget ent))
              (ram:attach-object-reactor ent "ALIGN_PI")
            )
          )
        )
        T
      )
      nil
    )
    nil
  )
)

(princ)
