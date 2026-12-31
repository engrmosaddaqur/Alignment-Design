;;; ===========================================================================
;;; RAM_DataStore.lsp - Centralized Engineering State & .ram Project Persistence
;;; Version: 1.0
;;; Stores Project, Superstructure, Points, Groups, Surface + Spatial Grid,
;;; Alignment, Cant, Profile, Cross-Sections, Mass-Haul, Structures & Layouts.
;;; ===========================================================================

(setq *RAM:DATA* nil)

(defun ram:default-state ( / )
  (list
    (cons 'project
      (list
        (cons 'name "Railway Alignment Project")
        (cons 'sectionName "Section A-B")
        (cons 'startStation 0.0)
        (cons 'endStation 2500.0)
        (cons 'alignName "Main Line Alignment")
        (cons 'horizUnit "Meter")
        (cons 'vertUnit "Meter")
        (cons 'folder (vl-string-right-trim "\\/" (getvar "DWGPREFIX")))
        (cons 'filePath "")
        (cons 'gaugeMode "Dual Gauge")
        (cons 'designSpeed 120.0)
        (cons 'plotScale 1000.0)
        (cons 'stationFormat "PLUS")
        (cons 'cantGradLimit 720.0)
        (cons 'formationWidth 6.85)
        (cons 'bgRailOffset 0.65)
        (cons 'mgRailOffset 0.55)
        (cons 'sideSlopeCut 1.5)
        (cons 'sideSlopeFill 2.0)
        (cons 'rowOffset 15.0)
        (cons 'cutFactor 0.90)
        (cons 'fillFactor 1.10)
        (cons 'elevPrec 3)
        (cons 'chainPrec 3)
      )
    )
    (cons 'points
      (list
        (cons 'list '())
        (cons 'dupPolicy "Renumber") ;; Skip | Renumber | Replace
        (cons 'importErrors '())
        (cons 'showMarker T)
        (cons 'showNum T)
        (cons 'showEast nil)
        (cons 'showNorth nil)
        (cons 'showElev T)
        (cons 'showDesc T)
        (cons 'textHeight 1.2)
      )
    )
    (cons 'groups
      (list
        (cons 'list
          (list
            (list "Ground Surface"     "GL*,TOP*,TOE*" "" nil nil)
            (list "All Points"         "*"             "" nil nil)
            (list "Railway Centerline" "CL*"           "" nil nil)
            (list "Top of Bank"        "TOP*"          "" nil nil)
            (list "Toe of Bank"        "TOE*"          "" nil nil)
            (list "Drainage"           "DRAIN*"        "" nil nil)
            (list "Structures"         "BR*,CULV*,LC*,TO*" "" nil nil)
          )
        )
      )
    )
    (cons 'surface
      (list
        (cons 'name "Existing Ground Surface")
        (cons 'type "TIN Surface")
        (cons 'pointGroup "Ground Surface")
        (cons 'breaklines '())
        (cons 'breaklineHandles '())
        (cons 'outerBoundary '())
        (cons 'outerBoundaryHandle nil)
        (cons 'hideBoundary '())
        (cons 'triangles '())
        (cons 'spatialGrid '())
        (cons 'contours '())
        (cons 'majorInt 1.0)
        (cons 'minorInt 0.2)
        (cons 'maxTriLen 150.0)
        (cons 'showTin T)
        (cons 'showMajor T)
        (cons 'showMinor T)
        (cons 'showLabels T)
        (cons 'showBoundary T)
      )
    )
    (cons 'halign
      (list
        (cons 'name "Main Line Alignment")
        (cons 'method "PI Based Alignment")
        (cons 'startChainage 0.0)
        (cons 'designSpeed 120.0)
        (cons 'pis '())
        (cons 'elements '())
        (cons 'keyStations '())
        (cons 'sourceHandle nil)
        (cons 'overlapWarnings '())
      )
    )
    (cons 'chainage
      (list
        (cons 'interval 25.0)
        (cons 'includeKeyStations T)
        (cons 'stations '())
      )
    )
    (cons 'cant
      (list
        (cons 'gaugeMode "Dual Gauge")
        (cons 'bgEffGauge 1750.0)
        (cons 'mgEffGauge 1058.0)
        (cons 'bgActualCant 85.0)
        (cons 'mgActualCant 55.0)
        (cons 'bgMaxCant 165.0)
        (cons 'mgMaxCant 100.0)
        (cons 'bgMaxCd 100.0)
        (cons 'mgMaxCd 50.0)
        (cons 'bgMaxCx 75.0)
        (cons 'mgMaxCx 65.0)
        (cons 'cantGradLimit 720.0)
        (cons 'records '())
      )
    )
    (cons 'profile
      (list
        (cons 'alignName "Main Line Alignment")
        (cons 'surfaceName "Existing Ground Surface")
        (cons 'sampleInterval 25.0)
        (cons 'datumMode "Automatic")
        (cons 'datumValue 0.0)
        (cons 'hScale 1000.0)
        (cons 'vScale 100.0)
        (cons 'samples '())
        (cons 'insertPt '(0.0 0.0 0.0))
        (cons 'missingStations '())
      )
    )
    (cons 'valign
      (list
        (cons 'pvis '())
        (cons 'curves '())
      )
    )
    (cons 'structures
      (list
        ;; Each: (id type station span invertElev skewDeg remarks)
        (cons 'list '())
      )
    )
    (cons 'xsec
      (list
        (cons 'halfWidth 20.0)
        (cons 'step 2.0)
        (cons 'sections '()) ;; (sta gl dl cutArea fillArea leftCatch rightCatch pts)
        (cons 'volumes '())  ;; (staFrom staTo dist cutVol fillVol adjCut adjFill massOrd)
      )
    )
    (cons 'layouts
      (list
        (cons 'sheetSize "A1")
        (cons 'spanLength 500.0)
      )
    )
    (cons 'bands
      (list
        (cons 'list *RAM:DEFAULT-BANDS*)
        (cons 'elevPrec 3)
        (cons 'chainPrec 3)
      )
    )
    (cons 'dirty
      (list
        (cons 'surface nil)
        (cons 'contours nil)
        (cons 'halign nil)
        (cons 'chainage nil)
        (cons 'cant nil)
        (cons 'groundProfile nil)
        (cons 'designProfile nil)
        (cons 'dataBands nil)
        (cons 'xsec nil)
        (cons 'tables nil)
      )
    )
  )
)

(defun ram:init-state ( / )
  (if (not *RAM:DATA*)
    (setq *RAM:DATA* (ram:default-state))
  )
  *RAM:DATA*
)

(defun ram:get (section key / sec )
  (ram:init-state)
  (setq sec (cdr (assoc section *RAM:DATA*)))
  (if sec (cdr (assoc key sec)) nil)
)

(defun ram:set (section key val / sec oldPair newSec )
  (ram:init-state)
  (setq sec (cdr (assoc section *RAM:DATA*)))
  (if sec
    (progn
      (setq oldPair (assoc key sec))
      (if oldPair
        (setq newSec (subst (cons key val) oldPair sec))
        (setq newSec (append sec (list (cons key val))))
      )
      (setq *RAM:DATA* (subst (cons section newSec) (assoc section *RAM:DATA*) *RAM:DATA*))
    )
    (setq *RAM:DATA* (append *RAM:DATA* (list (cons section (list (cons key val))))))
  )
  val
)

(defun ram:save-ram-file (filePath / fp bakPath )
  (if (and filePath (> (strlen filePath) 0))
    (progn
      (if (findfile filePath)
        (progn
          (setq bakPath (strcat filePath ".bak"))
          (if (findfile bakPath) (vl-file-delete bakPath))
          (vl-file-copy filePath bakPath)
        )
      )
      (setq fp (open filePath "w"))
      (if fp
        (progn
          (write-line ";;; Railway Alignment Master Project Data File (.ram)" fp)
          (write-line (strcat ";;; Saved Version: " *RAM:VERSION*) fp)
          (prin1 *RAM:DATA* fp)
          (write-line "" fp)
          (close fp)
          (ram:set 'project 'filePath filePath)
          (if (fboundp 'ram:nod-save-link) (ram:nod-save-link filePath))
          T
        )
        nil
      )
    )
    nil
  )
)

(defun ram:load-ram-file (filePath / fp loaded )
  (if (and filePath (findfile filePath))
    (progn
      (setq fp (open filePath "r"))
      (if fp
        (progn
          (setq loaded (vl-catch-all-apply 'read (list fp)))
          (close fp)
          (if (and (not (vl-catch-all-error-p loaded)) (listp loaded) (assoc 'project loaded))
            (progn
              (setq *RAM:DATA* loaded)
              (ram:set 'project 'filePath filePath)
              (if (fboundp 'ram:nod-save-link) (ram:nod-save-link filePath))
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

(princ)
