# 18-Sheet Excel Workbook Specification — v1.0

Generated natively from AutoLISP (`core/RAM_Export.lsp` -> `ram:export-excel-18sheets`) as Excel SpreadsheetML XML (`.xls`), with an optional Windows VBScript bridge (`ram:write-xlsx-converter-vbs`) for saving directly as native `.xlsx`.

| Sheet # | Worksheet Name | Columns / Contents |
| :--- | :--- | :--- |
| 01 | `01_Project_Info` | Project Name, Section, Alignment, Version (`1.0.0`), Plot Scale, Format, Gauge, Speed, Formation Width, BG/MG Rail Offsets, ROW Offset, Cut/Fill Factors, Developer |
| 02 | `02_Survey_Points` | P, E, N, Z, D |
| 03 | `03_Point_Groups` | Group Name, Description Filter, Point Filter, Min Elev, Max Elev |
| 04 | `04_Surface_Stats` | Surface Name, Triangle Count, Breaklines, Major/Minor Intervals, Max Triangle Length |
| 05 | `05_Horiz_Alignment` | ID, Element, Start Sta, End Sta, Length (m), Radius (m), Direction, Transition |
| 06 | `06_Curve_Geometry` | PI ID, Station Type (`TS`/`SC`/`CS`/`ST`), Chainage, Easting, Northing |
| 07 | `07_Setting_Out` | Chainage, CL Easting, CL Northing, Azimuth (deg), L-Form E/N, R-Form E/N, L-ROW E/N, R-ROW E/N |
| 08 | `08_Chainage` | Chainage, Station (m), Element Type, Note |
| 09 | `09_Cant_Calc` | Chainage, Gauge (`BG`/`MG`), Radius (m), Speed (km/h), `Vmax` (km/h), `Ce`, `Ca`, `Cd`, `Cx`, Widening (mm), `Grad (1:N)`, Status |
| 10 | `10_Ground_Profile` | Chainage, Ground Level (m) |
| 11 | `11_Design_Profile` | Chainage, Ground Z, Formation Z, BG Rail Z, MG Rail Z, Grad (%), VCurve, Structure |
| 12 | `12_Vertical_Align` | PVI ID, Chainage, Elevation, Curve Len (m), `g1%`, `g2%`, `A%`, `K`, Type, BVC, EVC |
| 13 | `13_Cut_and_Fill` | Chainage, Ground Z, Formation Z, Cut Depth (m), Fill Height (m) |
| 14 | `14_Validation` | Severity (`OK`/`WARN`/`ERROR`), Module, Message |
| 15 | `15_Cross_Sections` | Chainage, Ground Z, Formation Z, Cut Area (`m²`), Fill Area (`m²`), L-Catch (m), L-Catch Z, R-Catch (m), R-Catch Z |
| 16 | `16_Earthwork_Vol` | From Sta, To Sta, Interval (m), Raw Cut (`m³`), Raw Fill (`m³`), Adj Cut (`m³`), Adj Fill (`m³`), Method (`Prismoidal` / `EndArea`) |
| 17 | `17_Structures` | ID, Type, Chainage, Span (m), Invert Z (m), Skew (deg), Remarks |
| 18 | `18_Mass_Haul` | From Sta, To Sta, Adj Cut (`m³`), Adj Fill (`m³`), Mass Ordinate (`m³`) |
