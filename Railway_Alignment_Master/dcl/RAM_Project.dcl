// RAM_Project.dcl - Module 01: Project Manager (v1.0 Universal UI)

ram_project_manager : dialog {
  label = "Module 01 - Project Manager & Design Standards";

  : boxed_column {
    label = "Project Information";
    : edit_box { key = "ed_proj_name";  label = "Project Name:";    edit_width = 42; }
    : edit_box { key = "ed_sec_name";   label = "Section Name:";    edit_width = 42; }
    : row {
      : edit_box { key = "ed_start_sta"; label = "Start Station:"; edit_width = 15; }
      : edit_box { key = "ed_end_sta";   label = "End Station:";   edit_width = 15; }
    }
    : edit_box { key = "ed_align_name"; label = "Alignment Name:";  edit_width = 42; }
    : edit_box { key = "ed_folder";     label = "Project Folder:";  edit_width = 42; }
    : row {
      : popup_list { key = "pop_recent"; label = "Recent:"; width = 46; }
      : button     { key = "btn_open_recent"; label = "Open Recent"; }
    }
  }

  : boxed_column {
    label = "Units, Scale, Railway Gauge & Earthwork Template";
    : row {
      : edit_box   { key = "ed_h_unit";   label = "Horiz Unit:"; edit_width = 10; }
      : edit_box   { key = "ed_v_unit";   label = "Vert Unit:";  edit_width = 10; }
      : popup_list { key = "pop_scale";   label = "Plot Scale:"; width = 14; }
      : popup_list { key = "pop_stafmt";  label = "Station Fmt:"; width = 14; }
    }
    : row {
      : popup_list { key = "pop_gauge";    label = "Gauge Mode:";         width = 18; }
      : edit_box   { key = "ed_speed";     label = "Speed (km/h):";       edit_width = 8; }
      : edit_box   { key = "ed_cant_grad"; label = "Cant Grad (1:N):";    edit_width = 8; }
    }
    : row {
      : edit_box { key = "ed_form_w";   label = "Formation W (m):"; edit_width = 8; }
      : edit_box { key = "ed_cut_slp";  label = "Cut Slope (1:H):"; edit_width = 8; }
      : edit_box { key = "ed_fill_slp"; label = "Fill Slope (1:H):"; edit_width = 8; }
    }
    : row {
      : edit_box { key = "ed_ruling_grad"; label = "Ruling Grad (1:N):"; edit_width = 8; }
      : edit_box { key = "ed_min_k";       label = "Min Vert K:";        edit_width = 8; }
      : edit_box { key = "ed_min_rev";     label = "Min Rev Str (m):";   edit_width = 8; }
    }
    : row {
      : edit_box { key = "ed_dbl_space"; label = "Track-2 Space (m):"; edit_width = 8; }
      : edit_box { key = "ed_bg_roff";   label = "BG Rail Off (m):";   edit_width = 8; }
      : edit_box { key = "ed_mg_roff";   label = "MG Rail Off (m):";   edit_width = 8; }
    }
    : row {
      : edit_box { key = "ed_cess_w";  label = "Cess W (m):";   edit_width = 8; }
      : edit_box { key = "ed_bench_h"; label = "Bench H (m):";  edit_width = 8; }
      : edit_box { key = "ed_bench_w"; label = "Bench W (m):";  edit_width = 8; }
    }
  }

  : boxed_column {
    label = "Title Block & Georeference (Optional)";
    : row {
      : edit_box { key = "ed_drawn_by";   label = "Drawn By:";   edit_width = 14; }
      : edit_box { key = "ed_checked_by"; label = "Checked By:"; edit_width = 14; }
      : edit_box { key = "ed_app_date";   label = "Date:";       edit_width = 12; }
    }
    : row {
      : edit_box { key = "ed_origin_lat"; label = "Origin Lat:"; edit_width = 12; }
      : edit_box { key = "ed_origin_lon"; label = "Origin Lon:"; edit_width = 12; }
      : edit_box { key = "ed_utm_zone";   label = "UTM Zone:";   edit_width = 8; }
    }
    : row {
      : edit_box { key = "ed_tpl_file";   label = "DWT/DWG Tpl:"; edit_width = 36; }
      : button   { key = "btn_browse_tpl"; label = "Browse..."; }
    }
  }

  : text { key = "txt_status"; width = 76; }

  : row {
    : button { key = "btn_new";     label = "New Project"; }
    : button { key = "btn_open";    label = "Open"; }
    : button { key = "btn_save";    label = "Save"; }
    : button { key = "btn_save_as"; label = "Save As"; }
    : button { key = "btn_apply";   label = "Apply Settings"; is_default = true; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
