// RAM_GeomEditor.dcl - Module 06: Alignment Geometry Editor (v1.0)

ram_geom_editor : dialog {
  label = "Module 06 - Alignment Geometry Editor";

  : boxed_column {
    label = "Computed Alignment Elements";
    : list_box { key = "lst_elements"; height = 8; width = 80; }
  }

  : boxed_column {
    label = "PI Control Points (Asymmetric Entry / Exit Transitions)";
    : list_box { key = "lst_pis"; height = 6; width = 80; }
    : row {
      : edit_box { key = "ed_pi_radius"; label = "Radius (m):"; edit_width = 10; }
      : edit_box { key = "ed_pi_lsin";   label = "Ls In (m):";  edit_width = 10; }
      : edit_box { key = "ed_pi_lsout";  label = "Ls Out (m):"; edit_width = 10; }
      : button   { key = "btn_apply_pi"; label = "Apply Changes"; is_default = true; }
    }
  }

  : text { key = "txt_status"; width = 80; }

  : row {
    : button { key = "btn_zoom";      label = "Zoom PI"; }
    : button { key = "btn_insert_pi"; label = "Insert PI"; }
    : button { key = "btn_move_pi";   label = "Move PI"; }
    : button { key = "btn_del_pi";    label = "Delete PI"; }
    : button { key = "btn_preview";   label = "Ghost Preview"; }
    : button { key = "btn_reverse";   label = "Reverse"; }
    : button { key = "btn_recalc";    label = "Recalculate"; }
    : button { key = "btn_validate";  label = "Validate"; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
