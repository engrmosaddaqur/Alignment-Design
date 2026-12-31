// RAM_DataBands.dcl - Module 10: Profile Data Band Manager

ram_data_bands : dialog {
  label = "Module 10 - Profile Data Band Manager";

  : row {
    : boxed_column {
      label = "Data Band Rows (Top to Bottom Order)";
      : list_box { key = "lst_bands"; height = 14; width = 46; }
    }
    : column {
      : spacer { height = 2; }
      : button { key = "btn_up";     label = "Move Up"; width = 16; }
      : button { key = "btn_down";   label = "Move Down"; width = 16; }
      : button { key = "btn_toggle"; label = "Toggle ON/OFF"; width = 16; }
      : spacer { height = 4; }
    }
  }

  : boxed_row {
    label = "Numeric Precision";
    : edit_box { key = "ed_elev_prec";  label = "Elevation Decimals:"; edit_width = 6; }
    : edit_box { key = "ed_chain_prec"; label = "Chainage Decimals:";  edit_width = 6; }
  }

  : row {
    : button { key = "accept"; label = "Apply Data Bands"; is_default = true; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
