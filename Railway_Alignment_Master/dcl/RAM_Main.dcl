// ===========================================================================
// RAM_Main.dcl - Railway Alignment Master v1.0 (Universal UI Architecture)
// Launched via AutoCAD command: RAM
// ===========================================================================

ram_main_panel : dialog {
  label = "Railway Alignment Master v1.0 - Developer: Mosaddaq";
  initial_focus = "btn_m01";

  : boxed_column {
    label = "Active Project Summary";
    : row {
      : text { label = "Project:"; width = 10; }
      : text { key = "txt_proj_name"; width = 34; }
      : text { label = "Alignment:"; width = 10; }
      : text { key = "txt_align_name"; width = 28; }
    }
    : text { key = "txt_scale_fmt"; width = 88; }
    : text { key = "txt_counts"; width = 88; }
    : text { key = "txt_dirty_state"; width = 88; }
    : row {
      : text   { key = "txt_next_step"; width = 66; }
      : button { key = "btn_next_step"; label = "Run Next Step"; width = 18; }
    }
  }

  : row {
    : boxed_column {
      label = "Survey, Surface & Horizontal";
      : button { key = "btn_m01"; label = "01  Project Manager (Scale / Units / Save)"; width = 45; }
      : button { key = "btn_m02"; label = "02  Survey Points (PENZD / Dedup / Pick & Edit)"; width = 45; }
      : button { key = "btn_m03"; label = "03  Point Groups (Filter / Manage)"; width = 45; }
      : button { key = "btn_m04"; label = "04  Surface Manager (TIN / Breaklines / Grid)"; width = 45; }
      : button { key = "btn_m05"; label = "05  Horizontal Align (Asymmetric Cubic / Preview)"; width = 45; }
      : button { key = "btn_m06"; label = "06  Geometry Editor (Edit PI / Move / Validate)"; width = 45; }
      : button { key = "btn_m13"; label = "13  Structures & Turnouts Register"; width = 45; }
    }
    : boxed_column {
      label = "Cant, Profile, Earthwork & Export";
      : button { key = "btn_m07";   label = "07  Chainage & Cant (BG/MG / Widening / ROW)"; width = 45; }
      : button { key = "btn_m08";   label = "08  Ground Profile & Rail Level"; width = 45; }
      : button { key = "btn_m09";   label = "09  Vertical Alignment (PVI / Pick on Profile)"; width = 45; }
      : button { key = "btn_bands"; label = "10  Profile Data Band Manager"; width = 45; }
      : button { key = "btn_m11";   label = "11  Tables & 18-Sheet Excel / CSV Export"; width = 45; }
      : button { key = "btn_m12";   label = "12  Cross-Sections, Mass-Haul & Layouts"; width = 45; }
    }
  }

  : boxed_row {
    label = "Quick Tools & Productivity";
    : button { key = "btn_demo";    label = "Load Demo"; }
    : button { key = "btn_spot";    label = "Spot Elev"; }
    : button { key = "btn_xml";     label = "LandXML"; }
    : button { key = "btn_find";    label = "Jump Sta"; }
    : button { key = "btn_info";    label = "Inquiry"; }
    : button { key = "btn_layers";  label = "Layers"; }
    : button { key = "btn_pdf";     label = "Batch PDF"; }
    : button { key = "btn_help";    label = "Help"; }
  }

  : boxed_row {
    label = "Dynamic Update & Validation (1-Step Undo Safe)";
    : button { key = "btn_upd_sel";   label = "Refresh Selected"; }
    : button { key = "btn_upd_align"; label = "Update Alignment"; }
    : button { key = "btn_upd_prof";  label = "Update Profile"; }
    : button { key = "btn_upd_all";   label = "Rebuild All"; }
    : button { key = "btn_validate";  label = "Validate"; }
  }

  : row {
    : spacer { width = 1; }
    : cancel_button { key = "cancel"; label = "Close Panel"; is_cancel = true; }
  }
}
