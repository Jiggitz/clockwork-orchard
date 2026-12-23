; Windows installer for Clockwork Orchard. Export build\ClockworkOrchard.exe from Godot first,
; then: ISCC.exe clockwork-orchard.iss   (the setup file lands in build\).
; The version is read from the .exe, so the two can never disagree.
; Installs for the current user only: no administrator prompt. Saves live in
; %APPDATA%\Clockwork Orchard and are never touched, not even by the uninstaller.

#define Exe SourcePath + "..\build\ClockworkOrchard.exe"
#define Version GetVersionNumbersString(Exe)

[Setup]
AppId={{6B0E3C1D-52A7-4F0B-9C38-7D1E0A94B2F5}
AppName=Clockwork Orchard
AppVersion={#Version}
AppVerName=Clockwork Orchard Beta {#Version}
VersionInfoVersion={#Version}
VersionInfoDescription=Clockwork Orchard Beta {#Version} Setup
DefaultDirName={autopf}\Clockwork Orchard
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\game\art\icon.ico
UninstallDisplayIcon={app}\ClockworkOrchard.exe
UninstallDisplayName=Clockwork Orchard Beta {#Version}
OutputDir=..\build
OutputBaseFilename=Clockwork Orchard Beta {#Version} Setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
#ifdef SIGN
; build-signed.bat passes /DSIGN and defines the "azure" sign tool
SignTool=azure
SignedUninstaller=yes
#endif

[Tasks]
Name: "desktopicon"; Description: "Put a shortcut on the desktop"

[Files]
Source: "{#Exe}"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Clockwork Orchard"; Filename: "{app}\ClockworkOrchard.exe"
Name: "{autodesktop}\Clockwork Orchard"; Filename: "{app}\ClockworkOrchard.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\ClockworkOrchard.exe"; Description: "Play Clockwork Orchard"; Flags: nowait postinstall skipifsilent
; The game's own updater runs this setup with /SILENT /UPDATE=1 (scripts/updater.gd), and the
; new version opens by itself when it is done.
Filename: "{app}\ClockworkOrchard.exe"; Flags: nowait; Check: IsUpdate

[Code]
function IsUpdate: Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:UPDATE|0}') = '1');
end;
