# AutoCAD Command Reference — Alignment Master v1.0

Developer: **Mosaddaq**  
Install Path: `C:\CAD Tools\Alignment Design\`  
Ribbon / Menu: **`CAD Tools`** (7 grouped panels, 60 commands)

> Note: Bangladesh Railway values from *Conventional Railway Track Construction* (2026) are typical illustrations. Project contract documents, latest BR circulars, BRWWM (2013), and BRLWRM (2013) govern in all cases.

| Command | Module / Action | Source File |
| :--- | :--- | :--- |
| `RAM` (`RM`) | Open Main Control Panel (v1.0 Universal UI) | `RAM_Loader.lsp` |
| `RAMPROJ` | 01 Project (Scale, Gauge, Criteria, Title Block, BTM/UTM Georef, Save) | `modules/01_ProjectManager.lsp` |
| `RAMIMP` | 02 Survey Point Import (Duplicate-Safe PENZD CSV / TXT) | `modules/02_SurveyPoints.lsp` |
| `RAMPTS` | 02 Survey Points (Find / Pick & Edit) | `modules/02_SurveyPoints.lsp` |
| `RAMEDITPT` | Pick and edit nearest survey point `Z` / Description directly | `modules/02_SurveyPoints.lsp` |
| `RAMGRP` | 03 Point Groups | `modules/03_PointGroups.lsp` |
| `RAMSRF` | 04 TIN Surface, Multi-Pass Breaklines, Spatial Grid & Contours | `modules/04_SurfaceManager.lsp` |
| `RAMSRFMGR` | 17 Multi-Surface (EG, Sub-Grade, Proposed FG) | `modules/17_MultiManager.lsp` |
| `RAMSPOT` | 04 Spot Elevation & Terrain Slope Grid Labels on TIN Surface | `modules/04_SurfaceManager.lsp` |
| `RAMHA` | 05 Horizontal Alignment (Clothoid / Cubic Transitions, Guided PI Pick) | `modules/05_HorizontalAlign.lsp` |
| `RAMALNMGR` | 17 Multi-Alignment (Main Line, Loop, Siding, Yard) | `modules/17_MultiManager.lsp` |
| `RAMCURVETBL` | 05 Place Curve Data Table (LH/RH, R & Deg, Ls1/Lc/Ls2, TS/SC/CS/ST) | `modules/05_HorizontalAlign.lsp` |
| `RAMPIMOVE` | 05 Interactive live PI pick-and-move in Plan View with full rebuild | `modules/05_HorizontalAlign.lsp` |
| `RAMTRACK2` | 05 Parallel Second-Line Track Centerline (Auto-Updates on Rebuild) | `modules/05_HorizontalAlign.lsp` |
| `RAMSTAEQ` | 05 Add Realignment Station Equation (Back = Ahead) | `modules/05_HorizontalAlign.lsp` |
| `RAMGEO` | 06 Geometry Editor (Ls In/Out, Insert/Move/Delete PI, Validate) | `modules/06_GeometryEditor.lsp` |
| `RAMCANT` | 07 Chainage, Cant, Gauge Widening & ROW Offset | `modules/07_ChainageCant.lsp` |
| `RAMCANTDIAG` | Draw Superelevation / Cant Runoff Diagram in Model Space | `modules/07_ChainageCant.lsp` |
| `RAMPROF` | 08 Ground Profile (Grid, Elev Labels, PVI Tangents, `1:N` GRAD, RL Band) | `modules/08_ProfileDesign.lsp` |
| `RAMVA` | 09 Vertical Alignment Designer (PVI / Pick on Profile) | `modules/09_VerticalAlign.lsp` |
| `RAMPVIMOVE` | 09 Interactive live PVI pick-and-move in Profile View | `modules/09_VerticalAlign.lsp` |
| `RAMBAND` | 10 Profile Data Bands (incl. BG/MG Rail Level, Undo-Safe) | `modules/10_DataBands.lsp` |
| `RAMTBL` | 11 Engineering Tables (LT-safe), 21-Sheet Excel, LandXML & KML | `modules/11_TablesReports.lsp` |
| `RAMXSEC` | 12 Cross-Sections (Auto-Ranged Axes, Cut/Fill Hatch, Ballast, Prismoidal) | `modules/12_CrossSectionSheets.lsp` |
| `RAMSHEET` | Framed, Rotated & Locked A1/A3 P&P Layouts + Earthwork Summary Box | `modules/12_CrossSectionSheets.lsp` |
| `RAMXSHEET` | Automated A1 / A3 Cross-Section Layouts (Synced Viewport Grid) | `modules/12_CrossSectionSheets.lsp` |
| `RAMMASS` | Draw Cumulative Mass-Haul Diagram in Model Space | `modules/12_CrossSectionSheets.lsp` |
| `RAMSTR` | 13 Structures, Turnouts (1:8.5 / 1:12, DG T/D, LH/RH), Trap & Static Switches | `modules/13_Structures.lsp` |
| `RAMCROSSOVER` | 13 Parametric S-curve crossover connecting Track-1 & Track-2 | `modules/13_Structures.lsp` |
| `RAMLWR` | 18 LWR Start/End, Breathing Lengths, SEJ/GIRJ flags & Destressing CSV | `modules/18_BRTrackTools.lsp` |
| `RAMSIGNS` | 18 KM/HM Posts, Gradient Posts, Curve Boards, 10m Ref Posts & Whistle Boards | `modules/18_BRTrackTools.lsp` |
| `RAMVERSINE` | 18 Export 10m/20m Versine Table & 50m/10m Setting-Out Field Stakes CSV | `modules/18_BRTrackTools.lsp` |
| `RAMGIBR` | 18 Export GIBR Form E-1606 Summary & Table 11.1 Track Geometry Register CSV | `modules/18_BRTrackTools.lsp` |
| `RAMCORR3D` | 18 Draw 4 True 3D Corridor Polylines (L/R Rails with cant + Formation Edges) | `modules/18_BRTrackTools.lsp` |
| `RAMDRAIN` | 18 Longitudinal 1:500 Side-Drain Check, Culvert Cover & Sub-Ballast/Blanket | `modules/18_BRTrackTools.lsp` |
| `RAMNOTES` | 18 Place Bilingual English / Bengali Standard Railway Notes Box | `modules/18_BRTrackTools.lsp` |
| `RAMTEST` | 18 In-CAD Automated Smoke Test (State, Layers, BR Eq. 4.2–6.4, Versine) | `modules/18_BRTrackTools.lsp` |
| `RAMBRCHECK` | Print BRWWM/BRLWRM Compliance Summary & 60E1 Thermal Force Check | `core/RAM_Validation.lsp` |
| `RAMLANDXML` | Export LandXML 1.2 (Deduped TIN, True Line/Spiral/Curve & Profile PVIs) | `core/RAM_Exchange.lsp` |
| `RAMXMLIN` | Import LandXML 1.2 (`<P>` Survey Points & `<PVI>`/`<ParaCurve>` Profile) | `core/RAM_Exchange.lsp` |
| `RAMKML` | Export Google Earth KML (BTM Everest 1830 / WGS84 UTM / Local Approx) | `core/RAM_Exchange.lsp` |
| `RAMDEMO` | Load one-click sample corridor (25 pts, TIN, PIs, PVIs, structures) | `modules/14_DemoLoader.lsp` |
| `RAMAUTO` | Toggle Auto-Sync Mode (`AUTO` live cascade vs `MANUAL` dirty flags) | `core/RAM_DynamicUpdate.lsp` |
| `RAMSYNC` | Incrementally sync only pending dirty modules & anchored tables/labels | `core/RAM_DynamicUpdate.lsp` |
| `RAMREFRESH` | Refresh only the selected RAM object layer | `core/RAM_DynamicUpdate.lsp` |
| `RAMUPDALIGN` | Rebuild horizontal alignment, chainage & cant only | `core/RAM_DynamicUpdate.lsp` |
| `RAMUPDPROF` | Rebuild ground profile, vertical curves & data bands only | `core/RAM_DynamicUpdate.lsp` |
| `RAMBUILD` | Rebuild All dynamic layers and data (1-Step Undo Safe) | `core/RAM_DynamicUpdate.lsp` |
| `RAMVALID` | Print v1.0 validation report (Vmax, Grade Comp, K, Overlaps + Fix hints) | `core/RAM_Validation.lsp` |
| `RAMLBL` | 16 Labels Control Panel (De-overlapped labels across all layers) | `modules/16_LabelManager.lsp` |
| `RAMLBLPT` | 16 Apply Survey Point Labels | `modules/16_LabelManager.lsp` |
| `RAMLBLAL` | 16 Apply Alignment Labels (Stations, TS/SC/CS/ST, Curve Data) | `modules/16_LabelManager.lsp` |
| `RAMLBLPR` | 16 Apply Profile Labels (PVI, Grade `1:N` / `%`, High/Low, Structures) | `modules/16_LabelManager.lsp` |
| `RAMLBLCLR` | 16 Clear Point, Alignment, Profile & Surface Label Layers | `modules/16_LabelManager.lsp` |
| `RAMFIND` | Jump/Zoom to Plan, Profile, or X-Section at entered Chainage | `modules/15_UserHelpers.lsp` |
| `RAMINFO` | Click in Plan View for live Chainage/Offset/GL/RL/Cant readout | `modules/15_UserHelpers.lsp` |
| `RAMLAY` | One-click show/hide Layer Visibility Toggle dialog | `modules/15_UserHelpers.lsp` |
| `RAMPLOT` | Batch export all `RAM_PP_*` / `RAM_XS_*` layouts to PDF | `modules/15_UserHelpers.lsp` |
| `RAMHELP` | Built-in Quick Reference & Command Cheat-Sheet dialog | `modules/15_UserHelpers.lsp` |
| `RAMMENU` | Reload `CAD Tools` Menu Bar pull-down & Ribbon tab (`.cuix`/`.mnu`) | `RAM_Loader.lsp` |
