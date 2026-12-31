;;; ===========================================================================
;;; RAM_Validation.lsp - Engineering Design Validation Engine v1.0
;;; Checks duplicates, TIN coverage, asymmetric curve transitions, tangent
;;; overlaps, cant limits & cant gradient (1 in N), and vertical overlaps.
;;; ===========================================================================

(defun ram:run-validation ( / issues pts dupCount tris elems overlaps cRecs missing pvis prevEvc )
  (setq issues '())

  ;; 1. Survey points & duplicates
  (setq pts (ram:get 'points 'list))
  (if (= (length pts) 0)
    (setq issues (cons (list "WARN" "Survey Points" "No survey points imported yet.") issues))
    (progn
      (setq dupCount (ram:count-duplicate-pts pts))
      (if (> dupCount 0)
        (setq issues (cons (list "ERROR" "Survey Points"
                                 (strcat (itoa dupCount) " duplicate point number(s) detected.")) issues))
      )
    )
  )

  ;; 2. TIN surface
  (setq tris (ram:get 'surface 'triangles))
  (if (= (length tris) 0)
    (setq issues (cons (list "WARN" "TIN Surface" "Surface has no triangles. Build surface in Module 04.") issues))
  )

  ;; 3. Horizontal Alignment & Overlap Warnings
  (setq elems (ram:get 'halign 'elements))
  (if (= (length elems) 0)
    (setq issues (cons (list "WARN" "Horizontal Alignment" "No alignment geometry defined.") issues))
    (foreach el elems
      (if (and (= (cdr (assoc 'type el)) "Circular") (< (cdr (assoc 'length el)) 0.0))
        (setq issues
          (cons (list "ERROR" "Horizontal Curve"
                      (strcat "Element " (cdr (assoc 'id el)) ": transition too long (negative circular arc)."))
                issues))
      )
    )
  )
  (setq overlaps (ram:get 'halign 'overlapWarnings))
  (foreach ow overlaps
    (setq issues (cons (list "ERROR" "Curve Overlap" ow) issues))
  )

  ;; 4. Cant Limits & Runoff Gradient (1 in N)
  (setq cRecs (ram:get 'cant 'records))
  (foreach rec cRecs
    (if (and (cdr (assoc 'status rec)) (wcmatch (cdr (assoc 'status rec)) "FAIL*"))
      (setq issues
        (cons (list "ERROR" "Cant Design"
                    (strcat (cdr (assoc 'gauge rec)) " @ " (ram:fmt-chainage (cdr (assoc 'chainage rec)) 3)
                            " -> " (cdr (assoc 'status rec))))
              issues))
    )
  )

  ;; 5. Surface Coverage
  (setq missing (ram:get 'profile 'missingStations))
  (if (and missing (> (length missing) 0))
    (setq issues
      (cons (list "WARN" "Ground Profile"
                  (strcat (itoa (length missing)) " station(s) outside TIN surface coverage."))
            issues))
  )

  ;; 6. Vertical Curve Overlap & Zero-Length Guard
  (setq pvis (ram:get 'valign 'curves))
  (if (and pvis (> (length pvis) 0))
    (progn
      (setq prevEvc -1e12)
      (foreach vc pvis
        (if (< (cdr (assoc 'bvc vc)) prevEvc)
          (setq issues
            (cons (list "ERROR" "Vertical Alignment"
                        (strcat "Overlap detected at " (cdr (assoc 'id vc))))
                  issues))
        )
        (if (<= (cdr (assoc 'L vc)) 0.0)
          (setq issues
            (cons (list "WARN" "Vertical Alignment"
                        (strcat (cdr (assoc 'id vc)) " has zero vertical curve length."))
                  issues))
        )
        (setq prevEvc (cdr (assoc 'evc vc)))
      )
    )
  )

  (if (= (length issues) 0)
    (setq issues (list (list "OK" "System" "All engineering validations passed.")))
  )
  (reverse issues)
)

(defun ram:count-duplicate-pts (pts / seen dup id )
  (setq seen '() dup 0)
  (foreach p pts
    (setq id (ram:safe-str (car p)))
    (if (member id seen)
      (setq dup (1+ dup))
      (setq seen (cons id seen))
    )
  )
  dup
)

(defun ram:print-validation-report ( / issues )
  (setq issues (ram:run-validation))
  (princ "\n---------------- RAM v1.0 VALIDATION REPORT ----------------")
  (foreach row issues
    (princ (strcat "\n[" (nth 0 row) "] " (nth 1 row) ": " (nth 2 row)))
  )
  (princ "\n------------------------------------------------------------\n")
  issues
)

(princ)
