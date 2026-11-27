; =====================================================================
; PlanIt - Inno Setup 6 Script
; =====================================================================
;
; How to compile this script:
; 1. Build the Flutter Windows release bundle first:
;      flutter build windows --release
; 2. Open this script in Inno Setup 6 Compiler and click "Compile",
;    or run from the command line:
;      "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer.iss
; 3. The compiled installer executable will be generated at:
;      build\installer\PlanIt-Setup-1.0.0.exe
;
; =====================================================================

#define MyAppName "PlanIt"
#define MyAppVersion "1.1.0"
#define MyAppPublisher "PlanIt Contributors"
#define MyAppURL "https://github.com/auren0/PlanIt"
#define MyAppExeName "tasks_scheduler.exe"
#define MyAppBuildDir "build\windows\x64\runner\Release"

[Setup]
; Unique, stable GUID for PlanIt across upgrades
AppId={{8B1A2C3D-4E5F-6A7B-8C9D-0E1F2A3B4C5D}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}

; Per-user installation without administrative elevation requirement
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog

; Output configuration
OutputDir=build\installer
OutputBaseFilename=PlanIt-Setup
SetupIconFile=windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}

; Modern look and high-ratio LZMA2 compression
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes

; 64-bit Windows architecture targeting
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

; Clean upgrades and process handling
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "german"; MessagesFile: "compiler:Languages\German.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
; Complete Flutter release bundle: executable, DLLs, plugins, and data folder
Source: "{#MyAppBuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
; Note: User databases (Hive), settings, and backups are stored outside {app}
; in standard user profile folders (Documents / AppData), so they are preserved
; during updates and uninstallation.

[Icons]
Name: "{autoprograms}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
