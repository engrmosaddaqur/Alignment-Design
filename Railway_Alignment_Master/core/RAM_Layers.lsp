;;; ===========================================================================
;;; RAM_Layers.lsp - AutoCAD Layer Creation & Entity Drawing Utilities (v1.0)
;;; Includes pure entmake fallbacks so layers & entities work cleanly even
;;; where ActiveX vla-* helpers are unavailable (e.g. AutoCAD LT).
;;; ===========================================================================

(defun ram:ensure-linetypes ( / ltList doc lts )
  (setq ltList '("DASHED" "DASHDOT"))
  (if (fboundp 'vlax-get-acad-object)
    (progn
      (setq doc (vl-catch-all-apply 'vla-get-ActiveDocument (list (vlax-get-acad-object))))
      (if (and doc (not (vl-catch-all-error-p doc)))
        (progn
          (setq lts (vla-get-Linetypes doc))
          (foreach lt ltList
            (if (not (tblsearch "LTYPE" lt))
              (vl-catch-all-apply 'vla-load (list lts lt "acadiso.lin"))
            )
          )
        )
      )
    )
  )
)

;; Pure entmake layer fallback (works in both full AutoCAD and AutoCAD LT)
(defun ram:ensure-layer (name color ltype lw / doc layers lay useLt )
  (setq useLt (if (tblsearch "LTYPE" ltype) ltype "CONTINUOUS"))
  (if (tblsearch "LAYER" name)
    name
    (progn
      (setq doc (if (fboundp 'vlax-get-acad-object)
                  (vl-catch-all-apply 'vla-get-ActiveDocument (list (vlax-get-acad-object)))
                  nil))
      (if (and doc (not (vl-catch-all-error-p doc)))
        (progn
          (setq layers (vla-get-Layers doc))
          (setq lay (vl-catch-all-apply 'vla-add (list layers name)))
          (if (and lay (not (vl-catch-all-error-p lay)))
            (progn
              (vl-catch-all-apply 'vla-put-Color (list lay color))
              (vl-catch-all-apply 'vla-put-Linetype (list lay useLt))
              (vl-catch-all-apply 'vla-put-Lineweight (list lay lw))
            )
          )
        )
        (entmakex
          (list
            (cons 0 "LAYER")
            (cons 100 "AcDbSymbolTableRecord")
            (cons 100 "AcDbLayerTableRecord")
            (cons 2 name)
            (cons 70 0)
            (cons 62 color)
            (cons 6 useLt)
          )
        )
      )
      name
    )
  )
)

(defun ram:create-project-layers ( / )
  (ram:ensure-linetypes)
  (foreach def *RAM:LAYER-DEFS*
    (ram:ensure-layer (nth 0 def) (nth 1 def) (nth 2 def) (nth 3 def))
  )
  T
)

(defun ram:clear-layer (layName / ss i ent )
  (setq ss (ssget "X" (list (cons 8 layName))))
  (if ss
    (progn
      (setq i 0)
      (while (< i (sslength ss))
        (setq ent (ssname ss i))
        (if (entget ent) (entdel ent))
        (setq i (1+ i))
      )
      (sslength ss)
    )
    0
  )
)

(defun ram:draw-text (pt str ht lay rot hJust vJust / )
  (entmakex
    (list
      (cons 0 "TEXT")
      (cons 8 lay)
      (cons 10 pt)
      (cons 11 pt)
      (cons 40 ht)
      (cons 1 str)
      (cons 50 rot)
      (cons 72 hJust)
      (cons 73 vJust)
    )
  )
)

(defun ram:draw-line (p1 p2 lay / )
  (entmakex
    (list
      (cons 0 "LINE")
      (cons 8 lay)
      (cons 10 p1)
      (cons 11 p2)
    )
  )
)

(defun ram:draw-lwpoly (pts lay closedFlag / elist )
  (if (>= (length pts) 2)
    (progn
      (setq elist
        (list
          (cons 0 "LWPOLYLINE")
          (cons 100 "AcDbEntity")
          (cons 8 lay)
          (cons 100 "AcDbPolyline")
          (cons 90 (length pts))
          (cons 70 (if closedFlag 1 0))
        )
      )
      (foreach p pts
        (setq elist (append elist (list (cons 10 (list (car p) (cadr p))))))
      )
      (entmakex elist)
    )
    nil
  )
)

(defun ram:draw-3dface (p1 p2 p3 lay / )
  (entmakex
    (list
      (cons 0 "3DFACE")
      (cons 8 lay)
      (cons 10 p1)
      (cons 11 p2)
      (cons 12 p3)
      (cons 13 p3)
    )
  )
)

;; Cross symbol marker for structures (bridges, culverts, crossings, turnouts)
(defun ram:draw-symbol-diamond (pt size lay / x y z )
  (setq x (car pt) y (cadr pt) z (if (>= (length pt) 3) (caddr pt) 0.0))
  (ram:draw-lwpoly
    (list
      (list x (+ y size) z)
      (list (+ x size) y z)
      (list x (- y size) z)
      (list (- x size) y z)
    )
    lay
    T
  )
)

(defun ram:draw-circle (center rad lay / )
  (entmakex
    (list
      '(0 . "CIRCLE")
      (cons 8 lay)
      (cons 10 (list (car center) (cadr center) (if (and (>= (length center) 3) (caddr center)) (caddr center) 0.0)))
      (cons 40 (max 0.01 (float rad)))
    )
  )
)

;; Create attributed AutoCAD block definition via pure entmake (LT safe)
(defun ram:ensure-struct-block (blkName strType / )
  (if (tblsearch "BLOCK" blkName)
    blkName
    (progn
      (entmake
        (list
          (cons 0 "BLOCK")
          (cons 2 blkName)
          (cons 70 2)
          (cons 10 '(0.0 0.0 0.0))
        )
      )
      (cond
        ((= strType "Bridge")
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-2.5 -1.2 0.0)) (cons 11 '(2.5 -1.2 0.0))))
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-2.5 1.2 0.0))  (cons 11 '(2.5 1.2 0.0))))
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-3.2 -1.9 0.0)) (cons 11 '(-2.5 -1.2 0.0))))
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(2.5 -1.2 0.0))  (cons 11 '(3.2 -1.9 0.0))))
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-3.2 1.9 0.0))  (cons 11 '(-2.5 1.2 0.0))))
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(2.5 1.2 0.0))   (cons 11 '(3.2 1.9 0.0))))
        )
        ((= strType "Culvert")
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-1.2 -1.8 0.0)) (cons 11 '(-1.2 1.8 0.0))))
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(1.2 -1.8 0.0))  (cons 11 '(1.2 1.8 0.0))))
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-1.2 -1.8 0.0)) (cons 11 '(1.2 -1.8 0.0))))
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-1.2 1.8 0.0))  (cons 11 '(1.2 1.8 0.0))))
        )
        ((= strType "Level Crossing")
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-1.8 -1.8 0.0)) (cons 11 '(1.8 1.8 0.0))))
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-1.8 1.8 0.0))  (cons 11 '(1.8 -1.8 0.0))))
        )
        ((= strType "Turnout")
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-2.5 0.0 0.0)) (cons 11 '(2.5 0.0 0.0))))
         (entmake (list (cons 0 "LINE") (cons 8 "0") (cons 10 '(-1.0 0.0 0.0)) (cons 11 '(2.5 1.5 0.0))))
        )
        (T
         (entmake (list (cons 0 "CIRCLE") (cons 8 "0") (cons 10 '(0.0 0.0 0.0)) (cons 40 1.4)))
        )
      )
      (entmake
        (list
          (cons 0 "ATTDEF") (cons 8 "0") (cons 10 '(2.0 2.0 0.0)) (cons 40 1.2)
          (cons 1 "ID") (cons 2 "STR_ID") (cons 3 "Structure ID") (cons 70 0)
        )
      )
      (entmake
        (list
          (cons 0 "ATTDEF") (cons 8 "0") (cons 10 '(2.0 0.4 0.0)) (cons 40 1.0)
          (cons 1 "0+000.0") (cons 2 "CHAINAGE") (cons 3 "Chainage") (cons 70 0)
        )
      )
      (entmake
        (list
          (cons 0 "ATTDEF") (cons 8 "0") (cons 10 '(2.0 -1.0 0.0)) (cons 40 0.9)
          (cons 1 "") (cons 2 "INFO") (cons 3 "Span / Invert") (cons 70 0)
        )
      )
      (entmake (list (cons 0 "ENDBLK")))
      blkName
    )
  )
)

(defun ram:draw-struct-block (blkName strType pt rotRad scale idVal chVal infoVal lay / )
  (ram:ensure-struct-block blkName strType)
  (entmake
    (list
      (cons 0 "INSERT")
      (cons 2 blkName)
      (cons 8 lay)
      (cons 10 pt)
      (cons 41 scale)
      (cons 42 scale)
      (cons 43 scale)
      (cons 50 rotRad)
      (cons 66 1)
    )
  )
  (entmake
    (list
      (cons 0 "ATTRIB") (cons 8 lay)
      (cons 10 (list (+ (car pt) (* 2.0 scale)) (+ (cadr pt) (* 2.0 scale)) 0.0))
      (cons 40 (* 1.2 scale)) (cons 1 idVal) (cons 2 "STR_ID") (cons 70 0)
    )
  )
  (entmake
    (list
      (cons 0 "ATTRIB") (cons 8 lay)
      (cons 10 (list (+ (car pt) (* 2.0 scale)) (+ (cadr pt) (* 0.4 scale)) 0.0))
      (cons 40 (* 1.0 scale)) (cons 1 chVal) (cons 2 "CHAINAGE") (cons 70 0)
    )
  )
  (entmake
    (list
      (cons 0 "ATTRIB") (cons 8 lay)
      (cons 10 (list (+ (car pt) (* 2.0 scale)) (- (cadr pt) (* 1.0 scale)) 0.0))
      (cons 40 (* 0.9 scale)) (cons 1 infoVal) (cons 2 "INFO") (cons 70 0)
    )
  )
  (entmake (list (cons 0 "SEQEND") (cons 8 lay)))
)

;; Draw match line perpendicular to alignment at sheet boundary
(defun ram:draw-match-line (pt azRad halfLen lbl lay / nx ny p1 p2 )
  (setq nx (- (sin azRad)) ny (cos azRad))
  (setq p1 (list (+ (car pt) (* nx halfLen)) (+ (cadr pt) (* ny halfLen)) 0.0))
  (setq p2 (list (- (car pt) (* nx halfLen)) (- (cadr pt) (* ny halfLen)) 0.0))
  (ram:draw-line p1 p2 lay)
  (ram:draw-text (list (+ (car p1) 1.0) (+ (cadr p1) 1.0) 0.0) lbl (ram:text-ht 1.6) lay (+ azRad (/ pi 2.0)) 0 0)
)

(princ)
