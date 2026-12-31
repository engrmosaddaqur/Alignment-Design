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
