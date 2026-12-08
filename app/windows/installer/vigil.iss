; XDC Vigil - (c) 2026 X Delta Core - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
; Per-user Windows installer (Inno Setup 6). No administrator rights: installs to %LOCALAPPDATA%\Programs\Vigil.
;
; Build (from app/, after `flutter build windows --release`):
;   ISCC.exe /DAppVersion=0.1.0 windows\installer\vigil.iss
; Optional: /DSourceDir=<Flutter Release folder>  /DOutputDir=<folder>
; Optional code signing (release.yml, when the Authenticode secrets exist): /DUseSign "/Svigilsign=<signtool command> $f"
;
; The in-app updater (lib/update/) replaces the whole install folder: it renames {app} to {app}.previous,
; moves the new version into {app} and puts the previous one back if the new one does not start. That is why
; the uninstaller lives outside {app} (UninstallFilesDir) and the uninstall step also removes the
; .previous / .failed / .new folders the updater may leave.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\build\installer"
#endif

[Setup]
; Never change AppId: it identifies the installation for upgrades and uninstall.
AppId={{1BEE10F7-C397-43C8-AD7F-888F2AD9D4A2}
AppName=XDC Vigil
AppVersion={#AppVersion}
AppVerName=XDC Vigil {#AppVersion}
AppPublisher=X Delta Core
AppPublisherURL=https://github.com/X-Delta-Core/xdc-vigil.server
AppSupportURL=https://github.com/X-Delta-Core/xdc-vigil.server/issues
AppUpdatesURL=https://github.com/X-Delta-Core/xdc-vigil.server/releases
VersionInfoVersion={#AppVersion}
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\Vigil
DisableDirPage=yes
DefaultGroupName=XDC Vigil
DisableProgramGroupPage=yes
UninstallFilesDir={localappdata}\Programs\Vigil Uninstall
UninstallDisplayIcon={app}\vigil.exe
UninstallDisplayName=XDC Vigil
SetupIconFile=..\runner\resources\app_icon.ico
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename=Vigil-Setup-x64
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
; Closes a running Vigil before replacing its files.
CloseApplications=yes
RestartApplications=no
#ifdef UseSign
SignTool=vigilsign
SignedUninstaller=yes
#endif

[Languages]
Name: "pt"; MessagesFile: "compiler:Languages\Portuguese.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\XDC Vigil"; Filename: "{app}\vigil.exe"
Name: "{autodesktop}\XDC Vigil"; Filename: "{app}\vigil.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\vigil.exe"; Description: "{cm:LaunchProgram,XDC Vigil}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Files an update added after installation, and the updater's backup folders.
Type: filesandordirs; Name: "{app}"
Type: filesandordirs; Name: "{app}.previous"
Type: filesandordirs; Name: "{app}.failed"
Type: filesandordirs; Name: "{app}.new"
