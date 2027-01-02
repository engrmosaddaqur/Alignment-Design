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
        (cons 'rulingGradDen 150.0)
        (cons 'minVerticalK 120.0)
        (cons 'minReverseStraight 50.0)
        (cons 'doubleTrackSpacing 4.725)
        (cons 'ballastThickness 0.30)
        (cons 'ballastTopWidth 3.50)
        (cons 'subBallastThickness 0.20)
        (cons 'blanketThickness 0.30)
        (cons 'drainConcreteArea 0.42)
        (cons 'sleeperSpacing 0.60)
        (cons 'cessWidth 0.90)
        (cons 'drainDepth 0.60)
        (cons 'drainWidth 0.80)
        (cons 'benchHeight 6.0)
        (cons 'benchWidth 2.0)
        (cons 'templateFile "")
        (cons 'volMethod "Prismoidal")
        (cons 'elevPrec 3)
        (cons 'chainPrec 3)
        (cons 'drawnBy "Mosaddaq")
        (cons 'checkedBy "")
        (cons 'approvedDate "")
        (cons 'utmZone "46N")
        (cons 'originLat 23.8103)
        (cons 'originLon 90.4125)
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
        (cons 'style "Standard 1m/5m (Topographic)")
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
        ;; Each: (rawBackSta aheadSta label)
        (cons 'stationEquations '())
        (cons 'autoTrack2 nil)
        (cons 'track2Side "Left")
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
        (cons 'mgEffGauge 1072.0)
        (cons 'bgActualCant 85.0)
        (cons 'mgActualCant 55.0)
        (cons 'bgMaxCant 165.0)
        (cons 'mgMaxCant 90.0)
        (cons 'bgMaxCd 75.0)
        (cons 'mgMaxCd 50.0)
        (cons 'bgMaxCx 75.0)
        (cons 'mgMaxCx 50.0)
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
        ;; Each extra surface: (name kind valueOrSamples colorAci)
        ;; kind = "OFFSET" (relative to EG) | "LEVEL" (constant datum) | "CSV" ((sta z)...)
        (cons 'extraSurfaces '())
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
        (cons 'gridOrigin nil)
        (cons 'gridCols 4)
        (cons 'gridDx 70.4)
        (cons 'gridDy 38.0)
        (cons 'sections '()) ;; (sta gl dl cutArea fillArea leftCatch rightCatch pts)
        (cons 'volumes '())  ;; (staFrom staTo dist cutVol fillVol adjCut adjFill massOrd)
        ;; Each assembly: (name staFrom staTo formW cutSlp fillSlp balT subBalT blanketT drainD)
        (cons 'assemblies '())
        ;; Computed structural materials BOQ alist
        (cons 'materials '())
      )
    )
    (cons 'layouts
      (list
        (cons 'sheetSize "A1")
        (cons 'spanLength 500.0)
        (cons 'xsecCols 2)
        (cons 'xsecRows 2)
      )
    )
    (cons 'bands
      (list
        (cons 'list *RAM:DEFAULT-BANDS*)
        (cons 'elevPrec 3)
        (cons 'chainPrec 3)
      )
    )
    (cons 'alignments '())
    (cons 'surfaces '())
    (cons 'dynamic
      (list
        (cons 'autoSync T)
        (cons 'liveLabels T)
        (cons 'liveReactors T)
        (cons 'curveTablePts '())
        (cons 'boqTablePt nil)
        (cons 'cantDiagPt nil)
        (cons 'massHaulPt nil)
        (cons 'freeHaulDist 300.0)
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
        (cons 'structures nil)
        (cons 'labels nil)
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

(defun ram:recent-file ( / root )
  (setq root (if (and (boundp '*RAM:ROOT*) *RAM:ROOT*) (vl-string-right-trim "\\/" *RAM:ROOT*) (vl-string-right-trim "\\/" (getvar "DWGPREFIX"))))
  (strcat root "\\recent_projects.txt")
)

(defun ram:recent-load ( / rf fp line out )
  (setq rf (ram:recent-file) out '())
  (if (findfile rf)
    (progn
      (setq fp (open rf "r"))
      (if fp
        (progn
          (while (setq line (read-line fp))
            (setq line (vl-string-trim " \t\r" line))
            (if (and (> (strlen line) 0) (not (member line out)))
              (setq out (cons line out))
            )
          )
          (close fp)
        )
      )
    )
  )
  (reverse out)
)

(defun ram:recent-add (filePath / items out cnt fp rf )
  (if (and filePath (> (strlen filePath) 0))
    (progn
      (setq items (cons filePath (vl-remove filePath (ram:recent-load))))
      (setq out '() cnt 0)
      (foreach p items
        (if (< cnt 5)
          (progn
            (setq out (cons p out))
            (setq cnt (1+ cnt))
          )
        )
      )
      (setq out (reverse out))
      (setq rf (ram:recent-file))
      (setq fp (open rf "w"))
      (if fp
        (progn
          (foreach p out (write-line p fp))
          (close fp)
        )
      )
    )
  )
  (princ)
)

(defun ram:backup-project ( / fPath bakPath )
  (setq fPath (ram:get 'project 'filePath))
  (if (and fPath (> (strlen fPath) 0) (findfile fPath))
    (progn
      (setq bakPath (strcat fPath ".bak"))
      (if (findfile bakPath) (vl-file-delete bakPath))
      (vl-file-copy fPath bakPath)
      T
    )
    nil
  )
)

(defun ram:save-ram-file (filePath / fp )
  (if (and filePath (> (strlen filePath) 0))
    (progn
      (if (findfile filePath)
        (ram:backup-project)
      )
      (setq fp (open filePath "w"))
      (if fp
        (progn
          (write-line ";;; Alignment Master Project Data File (.ram)" fp)
          (write-line (strcat ";;; Saved Version: " *RAM:VERSION*) fp)
          (prin1 *RAM:DATA* fp)
          (write-line "" fp)
          (close fp)
          (ram:set 'project 'filePath filePath)
          (ram:recent-add filePath)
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
              (ram:recent-add filePath)
              (if (fboundp 'ram:nod-save-link) (ram:nod-save-link filePath))
              (if (fboundp 'ram:reattach-all-reactors) (ram:reattach-all-reactors))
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
