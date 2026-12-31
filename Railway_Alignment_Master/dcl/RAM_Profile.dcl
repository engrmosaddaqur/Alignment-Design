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

  ok_cancel;
}
