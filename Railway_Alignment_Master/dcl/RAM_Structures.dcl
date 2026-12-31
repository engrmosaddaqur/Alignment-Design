// RAM_Structures.dcl - Module 13: Bridges, Culverts, Crossings & Turnouts

ram_structures : dialog {
  label = "Module 13 - Structures & Turnouts Register";

  : boxed_column {
    label = "Registered Structures";
    : list_box { key = "lst_structs"; height = 8; width = 76; }
  }

  : boxed_column {
    label = "Structure Properties";
    : row {
      : edit_box   { key = "ed_str_id";    label = "ID:";        edit_width = 12; }
      : popup_list { key = "pop_str_type"; label = "Type:";      width = 18; }
      : edit_box   { key = "ed_str_sta";   label = "Chainage:";  edit_width = 14; }
    }
    : row {
      : edit_box { key = "ed_str_span"; label = "Span (m):";      edit_width = 10; }
      : edit_box { key = "ed_str_inv";  label = "Invert Z (m):";  edit_width = 10; }
      : edit_box { key = "ed_str_skew"; label = "Skew (deg):";    edit_width = 10; }
    }
    : edit_box { key = "ed_str_rem"; label = "Remarks:"; edit_width = 52; }
  }

  : row {
    : button { key = "btn_add";    label = "Add"; }
    : button { key = "btn_update"; label = "Update"; }
    : button { key = "btn_del";    label = "Delete"; }
    : button { key = "btn_plot";   label = "Plot on Plan"; is_default = true; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
