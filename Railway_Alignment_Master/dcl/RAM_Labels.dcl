// ===========================================================================
// RAM_Labels.dcl - Label Manager Dialog (v1.0)
// Controls display of labels for Points, Surface, Alignment, Profile,
// Structures & Layer Visibility (AutoCAD LT-safe).
// ===========================================================================

ram_label_manager : dialog {
  label = "Label Manager - RAMLBL";

  : boxed_row {
    label = "Quick Presets (1-Click)";
    : button { key = "btn_pre_all";    label = "All Labels";    width = 14; }
    : button { key = "btn_pre_print";  label = "Print Minimal"; width = 15; }
    : button { key = "btn_pre_survey"; label = "Field Survey";  width = 14; }
    : button { key = "btn_autoscale";  label = "Auto-Scale";    width = 14; }
  }

  : boxed_column {
    label = "1. Point Labels (RAM-PT-LABEL)";
    : row {
      : toggle { key = "lbl_pt_num";  label = "Point No. (P)"; }
      : toggle { key = "lbl_pt_elev"; label = "Elevation (Z)"; }
      : toggle { key = "lbl_pt_desc"; label = "Description (D)"; }
    }
    : row {
      : toggle { key = "lbl_pt_east";  label = "Easting (E)"; }
      : toggle { key = "lbl_pt_north"; label = "Northing (N)"; }
      : toggle { key = "lbl_pt_lead";  label = "Leader Tick"; }
    }
  }

  : boxed_column {
    label = "2. Alignment Labels (RAM-HAL-LBL)";
    : row {
      : toggle { key = "lbl_al_sta";  label = "Major Stations"; }
      : toggle { key = "lbl_al_geom"; label = "Geom Pts (TS/SC/CS/ST)"; }
    }
    : row {
      : toggle { key = "lbl_al_curv"; label = "Curve Data (R, Ls, T, L)"; }
      : toggle { key = "lbl_al_row";  label = "ROW Offset Callouts"; }
    }
  }

  : boxed_column {
    label = "3. Profile Labels (RAM-PROF-PVI)";
    : row {
      : toggle { key = "lbl_pr_pvi";  label = "PVI Sta / Elev / L / K"; }
      : toggle { key = "lbl_pr_grad"; label = "Grade Slope (1:N & %)"; }
    }
    : row {
      : toggle { key = "lbl_pr_hl";   label = "High / Low Crest-Sag"; }
      : toggle { key = "lbl_pr_str";  label = "Projected Structures"; }
    }
  }

  : boxed_column {
    label = "4. Surface & Structure Labels";
    : row {
      : toggle { key = "lbl_sf_spot"; label = "Surface Grid Elevations"; }
      : toggle { key = "lbl_st_plan"; label = "Structure Plan Callouts"; }
    }
  }

  : boxed_row {
    label = "Label Style & Precision";
    : edit_box { key = "lbl_ht";   label = "Text Height (mm):"; edit_width = 7; }
    : edit_box { key = "lbl_step"; label = "Station Step (m):"; edit_width = 7; }
    : edit_box { key = "lbl_prec"; label = "Decimals:";         edit_width = 5; }
  }

  : text { key = "lbl_status"; label = "Ready - choose a preset or configure toggles, then Apply Labels."; }

  : row {
    : button { key = "btn_apply"; label = "Apply Labels"; is_default = true; width = 18; }
    : button { key = "btn_clear"; label = "Clear Labels"; width = 16; }
    : button { key = "cancel";    label = "Close"; is_cancel = true; width = 12; }
  }
}
