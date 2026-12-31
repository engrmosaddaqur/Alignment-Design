// RAM_Groups.dcl - Module 03: Point Group Manager

ram_point_groups : dialog {
  label = "Module 03 - Point Group Manager";

  : row {
    : boxed_column {
      label = "Point Groups";
      : list_box { key = "lst_groups"; height = 12; width = 34; }
    }
    : boxed_column {
      label = "Group Filter Settings";
      : edit_box { key = "ed_grp_name";  label = "Group Name:";         edit_width = 24; }
      : edit_box { key = "ed_desc_filt"; label = "Description Filter:"; edit_width = 24; }
      : text     { label = "Example: GL*, TOP*, TOE*, BR*, CULV*"; }
      : text     { key = "txt_match_cnt"; width = 32; }
    }
  }

  : row {
    : button { key = "btn_new";   label = "New Group"; }
    : button { key = "btn_del";   label = "Delete"; }
    : button { key = "btn_apply"; label = "Apply Changes"; is_default = true; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
