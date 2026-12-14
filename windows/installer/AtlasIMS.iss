; Inno Setup script for the AtlasIMS Windows installer.
; Built by .github/workflows/release.yml:
;   iscc /DAppVersion=1.0.0 /DSourceDir=<Release folder> AtlasIMS.iss

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\build\windows\x64\runner\Release"
#endif

[Setup]
AppId={{6F0E7A52-3B7C-4C7E-9B2A-A71A5C1E2D40}
AppName=AtlasIMS
AppVersion={#AppVersion}
AppPublisher=Atlas Software Nepal
DefaultDirName={autopf}\AtlasIMS
DefaultGroupName=AtlasIMS
DisableProgramGroupPage=yes
OutputBaseFilename=AtlasIMS-Windows-Setup
OutputDir=..\..\dist
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\atlasims.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequiredOverridesAllowed=dialog
; In-app updates run this installer with /VERYSILENT while AtlasIMS is open:
; close it, replace the files, then start it again.
CloseApplications=yes
RestartApplications=no

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Shortcuts:"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\AtlasIMS"; Filename: "{app}\atlasims.exe"
Name: "{autodesktop}\AtlasIMS"; Filename: "{app}\atlasims.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\atlasims.exe"; Description: "Open AtlasIMS"; Flags: nowait postinstall skipifsilent
Filename: "{app}\atlasims.exe"; Flags: nowait; Check: WizardSilent
