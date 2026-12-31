; ============================================================================
; Railway Alignment Master v1.0 - Inno Setup Windows Installer Script
; Developer : Mosaddaq
; Target    : C:\CAD Tools\Alignment Design
; Built via : GitHub Actions (.github/workflows/build-exe.yml)
; ============================================================================

#define MyAppName "Railway Alignment Master"
#define MyAppVersion "1.0"
#define MyAppPublisher "Mosaddaq"
#define MyInstallDir "C:\CAD Tools\Alignment Design"

[Setup]
AppId={{8F6C2B41-9A7D-4E5B-B3C1-7D2E4F8A9C10}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} v{#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={#MyInstallDir}
DisableDirPage=no
DefaultGroupName=CAD Tools\Alignment Design
DisableProgramGroupPage=yes
PrivilegesRequired=admin
OutputDir=..\dist-installer
OutputBaseFilename=Railway_Alignment_Master_Setup_v1.0
SetupIconFile=RAM_Icon.ico
UninstallDisplayIcon={app}\RAM_Icon.ico
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
InfoAfterFile=POST_INSTALL_INFO.txt
UninstallDisplayName={#MyAppName} v{#MyAppVersion}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
; Extract ALL folders and files inside Railway_Alignment_Master directly into:
; C:\CAD Tools\Alignment Design\
Source: "..\Railway_Alignment_Master\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "Register_AutoCAD_Paths.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "POST_INSTALL_INFO.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "RAM_Icon.ico"; DestDir: "{app}"; Flags: ignoreversion

[Dirs]
Name: "{app}"; Permissions: users-modify

[Icons]
Name: "{group}\Open Alignment Design Folder"; Filename: "{app}"; IconFilename: "{app}\RAM_Icon.ico"
Name: "{group}\Installation Guide"; Filename: "{app}\docs\INSTALL_GUIDE.md"
Name: "{group}\Repair CAD Tools Menu & Paths"; Filename: "powershell.exe"; Parameters: "-ExecutionPolicy Bypass -File ""{app}\Register_AutoCAD_Paths.ps1"" -InstallDir ""{app}"""; IconFilename: "{app}\RAM_Icon.ico"
Name: "{group}\Uninstall {#MyAppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\CAD Tools - Alignment Design"; Filename: "{app}"; IconFilename: "{app}\RAM_Icon.ico"; Tasks: desktopicon

[Tasks]
Name: "registeracad"; Description: "Register install folder & AutoCAD auto-load (recommended)"; Flags: checkedonce
Name: "desktopicon"; Description: "Create a desktop shortcut to C:\CAD Tools\Alignment Design"; Flags: unchecked

[Run]
Filename: "powershell.exe"; Parameters: "-ExecutionPolicy Bypass -NoProfile -File ""{app}\Register_AutoCAD_Paths.ps1"" -InstallDir ""{app}"""; StatusMsg: "Registering AutoCAD Support/Trusted Paths and auto-load..."; Tasks: registeracad; Flags: runhidden
Filename: "{app}"; Description: "Open C:\CAD Tools\Alignment Design folder"; Flags: postinstall shellexec skipifsilent unchecked

[UninstallRun]
Filename: "powershell.exe"; Parameters: "-ExecutionPolicy Bypass -NoProfile -File ""{app}\Register_AutoCAD_Paths.ps1"" -InstallDir ""{app}"" -Unregister"; Flags: runhidden; RunOnceId: "RAM_Unregister_Paths"
