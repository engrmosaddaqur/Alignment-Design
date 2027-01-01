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
    : column {
      : boxed_column {
        label = "File Manager";
        : button { key = "btn_m01"; label = "Project Manager (Scale / Units / Save)"; width = 44; }
      }
      : boxed_column {
        label = "Point Manager";
        : button { key = "btn_m02"; label = "Survey Points (Import / Edit / Export)"; width = 44; }
        : button { key = "btn_m03"; label = "Point Group Manager (Filters)"; width = 44; }
      }
      : boxed_column {
        label = "Surface Manager";
        : button { key = "btn_m04"; label = "TIN Surface & Contours (Breaklines)"; width = 44; }
      }
      : boxed_column {
        label = "Alignment Manager";
        : button { key = "btn_m05"; label = "Horizontal Alignment (Cubic / Preview)"; width = 44; }
        : button { key = "btn_m06"; label = "Geometry Editor (Edit PI / Validate)"; width = 44; }
        : button { key = "btn_m07"; label = "Chainage & Cant (Widening / ROW)"; width = 44; }
        : button { key = "btn_m13"; label = "Structures & Turnouts Register"; width = 44; }
      }
    }
    : column {
      : boxed_column {
        label = "Profile Manager";
        : button { key = "btn_m08";   label = "Ground Profile & View (RL / Grid)"; width = 44; }
        : button { key = "btn_m09";   label = "Vertical Alignment (PVI / Pick)"; width = 44; }
        : button { key = "btn_bands"; label = "Profile Data Bands Manager"; width = 44; }
      }
      : boxed_column {
        label = "Section Manager";
        : button { key = "btn_m12"; label = "Cross-Sections, Mass-Haul & Layouts"; width = 44; }
      }
      : boxed_column {
        label = "Label Manager";
        : button { key = "btn_lbl"; label = "Label Manager (Points / Align / Prof)"; width = 44; }
        : button { key = "btn_m11"; label = "Tables & 18-Sheet Excel / CSV"; width = 44; }
      }
      : spacer { height = 2; }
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
    : button { key = "btn_toggle_auto"; label = "Auto-Sync: ON/OFF"; }
    : button { key = "btn_sync_dirty";  label = "Sync Pending"; }
    : button { key = "btn_upd_sel";     label = "Refresh Selected"; }
    : button { key = "btn_upd_align";   label = "Update Alignment"; }
    : button { key = "btn_upd_prof";    label = "Update Profile"; }
    : button { key = "btn_upd_all";     label = "Rebuild All"; }
    : button { key = "btn_validate";    label = "Validate"; }
  }

  : row {
    : spacer { width = 1; }
    : cancel_button { key = "cancel"; label = "Close Panel"; is_cancel = true; }
  }
}
