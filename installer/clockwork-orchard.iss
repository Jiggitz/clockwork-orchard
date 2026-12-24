; Windows installer for Clockwork Orchard. Export build\ClockworkOrchard.exe from Godot first,
; then: ISCC.exe clockwork-orchard.iss   (the setup file lands in build\).
; The version is read from the .exe, so the two can never disagree.
; Installs for the current user only: no administrator prompt. Saves live in
; %APPDATA%\Clockwork Orchard and are never touched, not even by the uninstaller.

#define Exe SourcePath + "..\build\ClockworkOrchard.exe"
#define Beside "ClockworkOrchard.new.exe"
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
Source: "{#Exe}"; DestDir: "{app}"; Flags: ignoreversion; Check: not IsBeside
; The game is still open, so the new version goes beside it and is swapped in at the end.
; (The same file twice is packed only once.)
Source: "{#Exe}"; DestDir: "{app}"; DestName: "{#Beside}"; Flags: ignoreversion; Check: IsBeside

[Icons]
Name: "{autoprograms}\Clockwork Orchard"; Filename: "{app}\ClockworkOrchard.exe"
Name: "{autodesktop}\Clockwork Orchard"; Filename: "{app}\ClockworkOrchard.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\ClockworkOrchard.exe"; Description: "Play Clockwork Orchard"; Flags: nowait postinstall skipifsilent
; The updater of 0.0.1.15 to 0.0.1.17 closes the game and runs this setup with /SILENT /UPDATE=1.
; The new version opens by itself when it is done.
Filename: "{app}\ClockworkOrchard.exe"; Flags: nowait; Check: IsUpdate

[Code]
function IsUpdate: Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:UPDATE|0}') = '1');
end;

// From 0.0.1.18 the updater runs this setup with /VERYSILENT /UPDATE=2 and the game stays open
// meanwhile. The two speak through small files in the folder this setup was started from;
// what each one means is told in game/scripts/updater.gd.

function MoveFileEx(OldName, NewName: String; Flags: LongWord): BOOL;
  external 'MoveFileExW@kernel32.dll stdcall';

var
  Told: Integer;

function IsBeside: Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:UPDATE|0}') = '2');
end;

function Slip(Name: String): String;
begin
  Result := ExpandConstant('{srcexe}');
  Result := ExtractFilePath(Result) + Name;
end;

procedure CurInstallProgressChanged(CurProgress, MaxProgress: Integer);
var
  Now: Integer;
begin
  if not IsBeside or (MaxProgress <= 0) then
    exit;
  Now := Round(100.0 * CurProgress / MaxProgress);
  // The game may be reading it, and then the next one gets through.
  if (Now <> Told) and SaveStringToFile(Slip('progress'), IntToStr(Now), False) then
    Told := Now;
end;

// Windows lets nobody replace a program that is running, so this goes through only once the
// game has closed. The old version is replaced in one move or not at all.
function SwapIn: Boolean;
var
  Tries: Integer;
begin
  Result := False;
  for Tries := 1 to 300 do
  begin
    if not FileExists(Slip('asked')) then
      exit;
    // 1 or 8: replace what is there, and return only when it is on the disk
    Result := MoveFileEx(ExpandConstant('{app}\{#Beside}'), ExpandConstant('{app}\ClockworkOrchard.exe'), 1 or 8);
    if Result then
      exit;
    Sleep(100);
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Swapped: Boolean;
  Tries, Code: Integer;
begin
  if not IsBeside or (CurStep <> ssPostInstall) then
    exit;
  SaveStringToFile(Slip('ready'), '', False);
  Swapped := SwapIn;
  if not Swapped then
  begin
    DeleteFile(ExpandConstant('{app}\{#Beside}'));
    SaveStringToFile(Slip('failed'), '', False);
  end;
  // A game that was open from another folder does not hold the swap up, so it may still be
  // about to say that it is leaving. One the player closed never says so, and stays closed.
  for Tries := 1 to 30 do
    if not FileExists(Slip('leaving')) then
      Sleep(100);
  if FileExists(Slip('leaving')) then
    Exec(ExpandConstant('{app}\ClockworkOrchard.exe'), '', ExpandConstant('{app}'), SW_SHOWNORMAL, ewNoWait, Code);
end;
