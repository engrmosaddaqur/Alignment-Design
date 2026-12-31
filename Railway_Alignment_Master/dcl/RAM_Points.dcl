// RAM_Points.dcl - Module 02: Survey Point Import & Point Manager (v1.0)

ram_survey_import : dialog {
  label = "Module 02 - Survey Point Import (PENZD)";

  : boxed_column {
    label = "Source Data";
    : row {
      : edit_box { key = "ed_src_file"; label = "Source File:"; edit_width = 36; }
      : button   { key = "btn_browse";  label = "Browse..."; }
      : button   { key = "btn_sample";  label = "Sample CSV"; }
    }
    : row {
      : popup_list { key = "pop_format"; label = "Format:";     width = 12; }
      : popup_list { key = "pop_delim";  label = "Delimiter:";  width = 12; }
      : popup_list { key = "pop_dup";    label = "Duplicates:"; width = 14; }
      : toggle     { key = "chk_header"; label = "Header row"; }
    }
  }

  : boxed_column {
    label = "Data Preview (P, E, N, Z, D)";
    : list_box { key = "lst_preview"; height = 10; width = 72; tabs = "10 24 38 50"; }
  }

  : boxed_row {
    label = "Point Display Options (Scale-Aware)";
    : toggle { key = "chk_marker"; label = "Marker"; }
    : toggle { key = "chk_num";    label = "Number"; }
    : toggle { key = "chk_east";   label = "Easting"; }
    : toggle { key = "chk_north";  label = "Northing"; }
    : toggle { key = "chk_elev";   label = "Elevation"; }
    : toggle { key = "chk_desc";   label = "Desc"; }
  }

  : text { key = "txt_status"; width = 72; }
  ok_cancel;
}

ram_point_manager : dialog {
  label = "Module 02 - Survey Point Manager";

  : row {
    : text     { key = "txt_pt_count"; width = 32; }
    : edit_box { key = "ed_find_pt"; label = "Find # :"; edit_width = 14; }
    : button   { key = "btn_find";   label = "Find & Zoom"; }
  }

  : list_box { key = "lst_points"; height = 14; width = 76; }

  : row {
    : button { key = "btn_import";    label = "Import CSV"; }
    : button { key = "btn_add";       label = "Add"; }
    : button { key = "btn_pick_edit"; label = "Pick & Edit"; }
    : button { key = "btn_del";       label = "Delete"; }
    : button { key = "btn_zoom";      label = "Zoom To"; }
    : button { key = "btn_redraw";    label = "Redraw"; }
    : button { key = "btn_export";    label = "Export CSV"; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
