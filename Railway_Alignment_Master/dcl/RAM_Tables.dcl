// RAM_Tables.dcl - Engineering Tables & 18-Sheet Excel/CSV Export (v1.0)

ram_tables_export : dialog {
  label = "Module 11 - Engineering Tables & 18-Sheet Excel Export";

  : boxed_column {
    label = "Select Table Type";
    : list_box { key = "lst_table_type"; height = 12; width = 58; }
  }

  : row {
    : button { key = "btn_acad";    label = "Insert Table"; }
    : button { key = "btn_csv";     label = "CSV"; }
    : button { key = "btn_excel";   label = "18-Sheet Excel"; is_default = true; }
    : button { key = "btn_xlsx";    label = ".xlsx Bridge"; }
    : button { key = "btn_landxml"; label = "LandXML"; }
    : button { key = "btn_kml";     label = "KML"; }
    : button { key = "btn_valid";   label = "Validate"; }
    : cancel_button { key = "cancel"; label = "Close"; is_cancel = true; }
  }
}
