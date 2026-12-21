@echo off
REM Signs build\ClockworkOrchard.exe, then builds the signed installer (and its uninstaller).
REM Export the .exe from Godot first. Uses the same Azure Artifact Signing setup as Collagrafy;
REM the account details stay in that project and are never copied here.
REM If it reports a sign-in error: run  az login  once, then try again.
setlocal
if not defined SIGNBAT set "SIGNBAT=Z:\Collagrafy\tools\sign.bat"
if not exist "%SIGNBAT%" (
  echo Can't find %SIGNBAT%, so nothing was signed.
  exit /b 1
)
set "ISCC=%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe"
if not exist "%ISCC%" set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
call "%SIGNBAT%" "%~dp0..\build\ClockworkOrchard.exe" || exit /b 1
"%ISCC%" "/Sazure=cmd /c call $q%SIGNBAT%$q $f" /DSIGN "%~dp0clockwork-orchard.iss" || exit /b 1
echo Done: the signed installer is in build\
