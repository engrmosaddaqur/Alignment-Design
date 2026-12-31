// RAM_XSecSheets.dcl - Module 12: Cross-Sections, Mass-Haul & Layouts (v1.0)

ram_xsec_sheets : dialog {
  label = "Module 12 - Cross-Sections, Mass-Haul & Paper-Space Layouts";

  : boxed_column {
    label = "Cross-Section Sampling & Railway Track Template";
    : row {
      : edit_box { key = "ed_hw";      label = "Half-Width (m):";   edit_width = 8; }
      : edit_box { key = "ed_step";    label = "Step (m):";         edit_width = 8; }
      : edit_box { key = "ed_fw";      label = "Formation W (m):";  edit_width = 8; }
    }
    : row {
      : edit_box { key = "ed_cut_slp";  label = "Cut Slope (1:H):";  edit_width = 8; }
      : edit_box { key = "ed_fill_slp"; label = "Fill Slope (1:H):"; edit_width = 8; }
      : edit_box { key = "ed_row_off";  label = "ROW Offset (m):";   edit_width = 8; }
    }
    : row {
      : edit_box { key = "ed_bal_t";    label = "Ballast Thk (m):";  edit_width = 8; }
      : edit_box { key = "ed_drain_d";  label = "Drain Depth (m):";  edit_width = 8; }
      : popup_list { key = "pop_vol_method"; label = "Volume Method:"; width = 12; }
    }
    : row {
      : edit_box { key = "ed_cut_fac";  label = "Cut Factor:";       edit_width = 8; }
      : edit_box { key = "ed_fill_fac"; label = "Fill Factor:";      edit_width = 8; }
    }
  }

  : boxed_column {
    label = "Paper-Space Layouts (Plan/Profile & Cross-Section Sheets)";
    : row {
      : popup_list { key = "pop_sheet_sz"; label = "Sheet Size:";        width = 14; }
      : edit_box   { key = "ed_span";      label = "Station Span (m):";  edit_width = 12; }
    }
  }

  : row {
    : button { key = "btn_calc";   label = "Calculate"; is_default = true; }
    : button { key = "btn_draw";   label = "Draw Sections"; }
    : button { key = "btn_mass";   label = "Mass-Haul"; }
    : button { key = "btn_sheets"; label = "P&P Layouts"; }
    : button { key = "btn_xsheet"; label = "XSec Layouts"; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
