// RAM_HAlign.dcl - Module 05: Horizontal Alignment Designer (v1.0)

ram_halign_designer : dialog {
  label = "Module 05 - Horizontal Alignment Designer";

  : boxed_column {
    label = "Alignment Parameters";
    : edit_box   { key = "ed_ha_name";  label = "Alignment Name:";      edit_width = 36; }
    : popup_list { key = "pop_method";  label = "Design Method:";       width = 34; }
    : edit_box   { key = "ed_start_ch"; label = "Start Chainage:";      edit_width = 16; }
    : edit_box   { key = "ed_speed";    label = "Design Speed (km/h):"; edit_width = 12; }
  }

  : boxed_column {
    label = "Curve & Asymmetric Transition (Clothoid / Cubic Parabola)";
    : edit_box   { key = "ed_radius"; label = "Curve Radius (m):";      edit_width = 14; }
    : row {
      : edit_box { key = "ed_ls_in";  label = "Entry Ls In (m):"; edit_width = 12; }
      : edit_box { key = "ed_ls_out"; label = "Exit Ls Out (m):"; edit_width = 12; }
    }
    : popup_list { key = "pop_trans"; label = "Transition Type:"; width = 34; }
    : text { label = "Note: Example values only. Use approved railway standards."; }
  }

  : row {
    : button { key = "btn_pick_pis"; label = "Pick PIs"; is_default = true; }
    : button { key = "btn_from_pl";  label = "From Polyline"; }
    : button { key = "btn_preview";  label = "Ghost Preview"; }
    : button { key = "btn_create";   label = "Redraw"; }
    : button { key = "btn_curvetbl"; label = "Curve Table"; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
