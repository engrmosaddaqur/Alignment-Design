// RAM_MultiMgr.dcl - Multi-Alignment & Multi-Surface (v1.0)

ram_multi_align_mgr : dialog {
  label = "Alignment Master v1.0 - Multi-Alignment (RAMALNMGR)";
  : boxed_column {
    label = "Saved Alignments (Main Line / Loop / Siding / Yard)";
    : list_box { key = "lst_alns"; height = 8; width = 62; }
    : edit_box { key = "ed_aln_name"; label = "Name:"; edit_width = 36; }
  }
  : row {
    : button { key = "btn_save_cur"; label = "Save Active"; }
    : button { key = "btn_new";      label = "New / Clone"; }
    : button { key = "btn_switch";   label = "Set Active"; is_default = true; }
    : button { key = "btn_del";      label = "Delete"; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}

ram_multi_srf_mgr : dialog {
  label = "Alignment Master v1.0 - Multi-Surface (RAMSRFMGR)";
  : boxed_column {
    label = "Saved Surfaces (EG / Sub-Grade / Proposed FG)";
    : list_box { key = "lst_srfs"; height = 8; width = 62; }
    : edit_box { key = "ed_srf_name"; label = "Name:"; edit_width = 36; }
  }
  : row {
    : button { key = "btn_save_cur"; label = "Save Active"; }
    : button { key = "btn_new";      label = "New / Clone"; }
    : button { key = "btn_switch";   label = "Set Active"; is_default = true; }
    : button { key = "btn_del";      label = "Delete"; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
