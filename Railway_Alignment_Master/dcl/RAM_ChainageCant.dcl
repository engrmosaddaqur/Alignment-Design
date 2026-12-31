// RAM_ChainageCant.dcl - Module 07: Chainage & Cant Manager (v1.0)

ram_chainage_cant : dialog {
  label = "Module 07 - Chainage, Cant & Runoff Gradient (BG / MG / Dual Gauge)";

  : boxed_row {
    label = "Chainage Settings";
    : popup_list { key = "pop_interval"; label = "Interval (m):"; width = 14; }
    : toggle     { key = "chk_key_sta";  label = "Include TS / SC / CS / ST"; }
  }

  : boxed_column {
    label = "Cant & Runoff Gradient Settings";
    : row {
      : popup_list { key = "pop_gauge";   label = "Gauge Mode:";        width = 18; }
      : edit_box   { key = "ed_speed";    label = "Speed (km/h):";      edit_width = 8; }
      : edit_box   { key = "ed_grad_lim"; label = "Max Grad (1:N):";    edit_width = 8; }
    }
    : row {
      : edit_box { key = "ed_bg_gauge"; label = "BG Eff. Gauge (mm):";  edit_width = 10; }
      : edit_box { key = "ed_bg_ca";    label = "BG Actual Cant (mm):"; edit_width = 10; }
    }
    : row {
      : edit_box { key = "ed_mg_gauge"; label = "MG Eff. Gauge (mm):";  edit_width = 10; }
      : edit_box { key = "ed_mg_ca";    label = "MG Actual Cant (mm):"; edit_width = 10; }
    }
  }

  : boxed_column {
    label = "Calculated Cant & Runoff Gradient Summary";
    : list_box { key = "lst_cant"; height = 8; width = 82; }
  }

  : row {
    : button { key = "btn_diag"; label = "Draw Cant Diagram"; }
    : button { key = "accept";   label = "Apply & Update"; is_default = true; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
