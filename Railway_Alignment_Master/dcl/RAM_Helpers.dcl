// RAM_Helpers.dcl - User-Friendly Utilities (RAMFIND, RAMLAY, RAMHELP) v1.0

ram_find_chainage : dialog {
  label = "Jump to Chainage (RAMFIND)";
  initial_focus = "ed_jump_sta";

  : boxed_column {
    label = "Target Chainage & View";
    : edit_box { key = "ed_jump_sta"; label = "Chainage (e.g. 1+250 or 1250):"; edit_width = 20; }
    : popup_list { key = "pop_jump_view"; label = "Jump To View:"; width = 28; }
  }

  : text { key = "txt_jump_hint"; width = 56; }

  : row {
    : button { key = "accept"; label = "Zoom To"; is_default = true; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}

ram_layer_toggle : dialog {
  label = "Quick Layer Visibility Toggle (RAMLAY)";

  : boxed_column {
    label = "Show / Hide RAM Layer Groups";
    : toggle { key = "tg_pts";      label = "Survey Points & Labels (RAM-PT-*)"; }
    : toggle { key = "tg_tin";      label = "TIN Surface Triangles (RAM-SRF-TIN)"; }
    : toggle { key = "tg_contours"; label = "Contours & Labels (RAM-SRF-CONTOUR*)"; }
    : toggle { key = "tg_halign";   label = "Horizontal Alignment & ROW (RAM-HAL-*)"; }
    : toggle { key = "tg_cant";     label = "Cant & Runoff Diagram (RAM-CANT-*)"; }
    : toggle { key = "tg_prof";     label = "Profile, Bands & Grid (RAM-PROF-*)"; }
    : toggle { key = "tg_xsec";     label = "Cross-Sections & Hatch (RAM-XSEC-*)"; }
    : toggle { key = "tg_str";      label = "Structures & Turnouts (RAM-STR-*)"; }
  }

  : row {
    : button { key = "btn_all_on";  label = "Show All"; }
    : button { key = "btn_all_off"; label = "Hide Optional"; }
    : button { key = "accept";      label = "Apply"; is_default = true; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}

ram_quick_help : dialog {
  label = "Railway Alignment Master v1.0 - Quick Help (RAMHELP)";

  : boxed_column {
    label = "Recommended Workflow & Shortcuts";
    : list_box { key = "lst_help"; height = 18; width = 78; }
  }

  : row {
    : button { key = "btn_demo"; label = "Load Demo Corridor"; }
    : button { key = "btn_menu"; label = "Reload CAD Tools Menu"; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; is_default = true; }
  }
}
