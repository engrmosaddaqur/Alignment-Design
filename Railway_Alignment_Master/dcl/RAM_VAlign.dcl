// RAM_VAlign.dcl - Module 09: PVI Vertical Alignment Designer (v1.0)

ram_valign_designer : dialog {
  label = "Module 09 - Vertical Alignment Designer (PVI & Parabolic Curves)";

  : boxed_column {
    label = "PVI Data Table";
    : list_box { key = "lst_pvis"; height = 9; width = 72; }
  }

  : boxed_column {
    label = "Selected / New PVI Properties";
    : row {
      : edit_box { key = "ed_pvi_id";   label = "PVI ID:";           edit_width = 10; }
      : edit_box { key = "ed_pvi_sta";  label = "Chainage:";         edit_width = 14; }
    }
    : row {
      : edit_box { key = "ed_pvi_elev"; label = "Elevation (m):";    edit_width = 12; }
      : edit_box { key = "ed_pvi_len";  label = "Curve Length (m):"; edit_width = 12; }
    }
  }

  : text { key = "txt_status"; width = 72; }

  : row {
    : button { key = "btn_add";    label = "Add PVI"; }
    : button { key = "btn_pick";   label = "Pick on Profile"; }
    : button { key = "btn_update"; label = "Update PVI"; }
    : button { key = "btn_del";    label = "Delete PVI"; }
    : button { key = "btn_apply";  label = "Apply & Redraw"; is_default = true; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
