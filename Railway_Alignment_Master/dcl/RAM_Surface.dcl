// RAM_Surface.dcl - Module 04: TIN Surface Manager (v1.0)

ram_surface_manager : dialog {
  label = "Module 04 - TIN Surface, Breaklines & Contours";

  : boxed_column {
    label = "Surface Definition";
    : edit_box   { key = "ed_srf_name"; label = "Surface Name:"; edit_width = 38; }
    : popup_list { key = "pop_grp";     label = "Point Group:";  width = 30; }
    : edit_box   { key = "ed_max_len";  label = "Max Triangle Length (m):"; edit_width = 12; }
    : row {
      : button { key = "btn_brk";  label = "Add Breakline"; }
      : button { key = "btn_bnd";  label = "Outer Boundary"; }
      : button { key = "btn_hide"; label = "Hide Boundary"; }
    }
    : text { key = "txt_tri_count"; width = 52; }
  }

  : boxed_column {
    label = "Surface Display & Contour Surface Styles";
    : popup_list { key = "pop_srf_style"; label = "Contour Style:"; width = 36; }
    : row {
      : toggle { key = "chk_tin";   label = "TIN Triangles"; }
      : toggle { key = "chk_major"; label = "Major Contour"; }
      : toggle { key = "chk_minor"; label = "Minor Contour"; }
    }
    : row {
      : toggle { key = "chk_clbl"; label = "Rotated Contour Labels"; }
      : toggle { key = "chk_bnd";  label = "Draw Outer Boundary"; }
    }
    : row {
      : edit_box { key = "ed_maj_int"; label = "Major Interval (m):"; edit_width = 10; }
      : edit_box { key = "ed_min_int"; label = "Minor Interval (m):"; edit_width = 10; }
    }
  }

  : row {
    : button { key = "btn_create";  label = "Create Surface"; is_default = true; }
    : button { key = "btn_rebuild"; label = "Rebuild"; }
    : button { key = "btn_query";   label = "Query Elevation"; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
