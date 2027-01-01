// RAM_Profile.dcl - Module 08: Ground Surface Profile Designer

ram_profile_designer : dialog {
  label = "Module 08 - Ground Surface Profile Designer";

  : boxed_column {
    label = "Profile References";
    : edit_box { key = "ed_align_name"; label = "Alignment:";      edit_width = 34; }
    : edit_box { key = "ed_srf_name";   label = "Ground Surface:"; edit_width = 34; }
  }

  : boxed_column {
    label = "Sampling, Datum & Scale";
    : edit_box { key = "ed_interval"; label = "Sampling Interval (m):"; edit_width = 12; }
    : row {
      : toggle   { key = "chk_auto_dat"; label = "Automatic Datum"; }
      : edit_box { key = "ed_datum";     label = "Manual Datum (m):"; edit_width = 12; }
    }
    : row {
      : edit_box { key = "ed_h_scale"; label = "Horizontal Scale 1:"; edit_width = 10; }
      : edit_box { key = "ed_v_scale"; label = "Vertical Scale 1:";   edit_width = 10; }
    }
  }

  : boxed_column {
    label = "Additional Surfaces on Profile (2-3+ Overlays)";
    : list_box { key = "lst_extra_srf"; height = 4; width = 46; }
    : row {
      : edit_box { key = "ed_xs_name"; label = "Name:"; edit_width = 16; }
      : edit_box { key = "ed_xs_val";  label = "Offset/Elev (m):"; edit_width = 8; }
    }
    : row {
      : button { key = "btn_add_off"; label = "+ Offset from EG"; }
      : button { key = "btn_add_lvl"; label = "+ Constant Level"; }
      : button { key = "btn_add_csv"; label = "+ Sta,Z CSV"; }
      : button { key = "btn_clr_srf"; label = "Clear Extras"; }
    }
  }

  ok_cancel;
}
