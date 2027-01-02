;;; ===========================================================================
;;; RAM_NOD.lsp - DWG Named Object Dictionary Persistence
;;; Stores the linked .ram project path inside the DWG via vlax-ldata-put
;;; so reopening a drawing automatically offers to reload its .ram file
;;; and re-attach Visual LISP object reactors.
;;; ===========================================================================

(setq *RAM:NOD-DICT* "RAM_PROJECT_LINK")

(defun ram:nod-embed-snapshot ( / raw len chunkSize idx pos count )
  (if (and (boundp '*RAM:DATA*) *RAM:DATA* (fboundp 'vlax-ldata-put))
    (progn
      (setq raw (vl-catch-all-apply 'vl-prin1-to-string (list *RAM:DATA*)))
      (if (and raw (not (vl-catch-all-error-p raw)) (= (type raw) 'STR))
        (progn
          (setq len (strlen raw) chunkSize 7500 idx 0 pos 1 count 0)
          (while (<= pos len)
            (vl-catch-all-apply 'vlax-ldata-put
              (list *RAM:NOD-DICT* (strcat "snap_" (itoa idx)) (substr raw pos chunkSize)))
            (setq pos (+ pos chunkSize) idx (1+ idx) count (1+ count))
          )
          (vl-catch-all-apply 'vlax-ldata-put (list *RAM:NOD-DICT* "snapCount" count))
          T
        )
        nil
      )
    )
    nil
  )
)

(defun ram:nod-restore-snapshot ( / count idx chunk raw parsed )
  (if (not (fboundp 'vlax-ldata-get))
    nil
    (progn
      (setq count (vl-catch-all-apply 'vlax-ldata-get (list *RAM:NOD-DICT* "snapCount")))
      (if (and (not (vl-catch-all-error-p count)) (numberp count) (> count 0))
        (progn
          (setq idx 0 raw "")
          (while (< idx count)
            (setq chunk (vl-catch-all-apply 'vlax-ldata-get (list *RAM:NOD-DICT* (strcat "snap_" (itoa idx)))))
            (if (and chunk (not (vl-catch-all-error-p chunk)) (= (type chunk) 'STR))
              (setq raw (strcat raw chunk))
            )
            (setq idx (1+ idx))
          )
          (if (> (strlen raw) 0)
            (progn
              (setq parsed (vl-catch-all-apply 'read (list raw)))
              (if (and parsed (not (vl-catch-all-error-p parsed)) (listp parsed))
                (progn
                  (setq *RAM:DATA* parsed)
                  (princ (strcat "\n[RAM] Restored embedded DWG project snapshot (" (itoa count) " chunk(s))."))
                  T
                )
                nil
              )
            )
            nil
          )
        )
        nil
      )
    )
  )
)

(defun ram:nod-save-link (ramPath / )
  (if (and ramPath (> (strlen ramPath) 0) (fboundp 'vlax-ldata-put))
    (progn
      (vl-catch-all-apply 'vlax-ldata-put (list *RAM:NOD-DICT* "ramPath" ramPath))
      (vl-catch-all-apply 'vlax-ldata-put (list *RAM:NOD-DICT* "version" *RAM:VERSION*))
      (vl-catch-all-apply 'vlax-ldata-put (list *RAM:NOD-DICT* "alignHandle" (ram:safe-str (ram:get 'halign 'sourceHandle))))
      (ram:nod-embed-snapshot)
      T
    )
    (ram:nod-embed-snapshot)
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

(defun ram:nod-autoload-check ( / savedPath loaded ah ent )
  (setq savedPath (ram:nod-get-link))
  (setq loaded nil)
  (if (and savedPath (findfile savedPath))
    (if (ram:load-ram-file savedPath)
      (progn
        (princ (strcat "\n[RAM] Auto-loaded linked project from DWG NOD: " savedPath))
        (setq loaded T)
      )
    )
  )
  ;; Fallback: restore embedded chunked snapshot if external .ram file is missing/moved
  (if (not loaded)
    (setq loaded (ram:nod-restore-snapshot))
  )
  (if loaded
    (progn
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
)

(princ)
