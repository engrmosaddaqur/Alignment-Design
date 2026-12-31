# AutoCAD Command Reference — Railway Alignment Master v1.0

| Command | Module / Action | Source File |
| :--- | :--- | :--- |
| `RAM` | Open Main Control Panel (v1.0 Universal UI) | `RAM_Loader.lsp` |
| `RAMPROJ` | 01 Project Manager (Scale, Units, Format, Slopes, Save) | `modules/01_ProjectManager.lsp` |
| `RAMIMP` | 02 Survey Point Import (Duplicate-Safe PENZD CSV / TXT) | `modules/02_SurveyPoints.lsp` |
| `RAMPTS` | 02 Survey Point Manager (Find / Pick & Edit) | `modules/02_SurveyPoints.lsp` |
| `RAMEDITPT` | Pick and edit nearest survey point `Z` / Description directly | `modules/02_SurveyPoints.lsp` |
| `RAMGRP` | 03 Point Group Manager | `modules/03_PointGroups.lsp` |
| `RAMSRF` | 04 TIN Surface, Breaklines, Spatial Grid & Continuous Contours | `modules/04_SurfaceManager.lsp` |
| `RAMHA` | 05 Horizontal Alignment (Asymmetric Cubic / Ghost Preview) | `modules/05_HorizontalAlign.lsp` |
| `RAMGEO` | 06 Geometry Editor (Ls In/Out, Move PI, Validate) | `modules/06_GeometryEditor.lsp` |
| `RAMCANT` | 07 Chainage, Cant, Gauge Widening & ROW Offset Manager | `modules/07_ChainageCant.lsp` |
| `RAMCANTDIAG` | Draw Superelevation / Cant Runoff Diagram in Model Space | `modules/07_ChainageCant.lsp` |
| `RAMPROF` | 08 Ground Surface Profile & Auto Structure Markers | `modules/08_ProfileDesign.lsp` |
| `RAMVA` | 09 Vertical Alignment Designer (PVI / Pick on Profile) | `modules/09_VerticalAlign.lsp` |
| `RAMBAND` | 10 Profile Data Band Manager (incl. Rail Level) | `modules/10_DataBands.lsp` |
| `RAMTBL` | 11 Engineering Tables & 18-Sheet Excel / `.xlsx` Bridge | `modules/11_TablesReports.lsp` |
| `RAMXSEC` | 12 Cross-Sections, Catch Points, Earthwork Volumes (`m³`) & Mass-Haul | `modules/12_CrossSectionSheets.lsp` |
| `RAMSHEET` | Generate Paper-Space A1 / A3 Dual-Viewport Layout Tabs | `modules/12_CrossSectionSheets.lsp` |
| `RAMMASS` | Draw Cumulative Mass-Haul Diagram in Model Space | `modules/12_CrossSectionSheets.lsp` |
| `RAMSTR` | 13 Structures & Turnouts Register (Plan Diamond Markers) | `modules/13_Structures.lsp` |
| `RAMBUILD` | Rebuild All dynamic layers and data (1-Step Undo Safe) | `core/RAM_DynamicUpdate.lsp` |
| `RAMVALID` | Print full v1.0 engineering validation report | `core/RAM_Validation.lsp` |
