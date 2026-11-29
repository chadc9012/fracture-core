@echo off
rem Packages World Fracture for Steam (Windows, Shipping) into unreal\steam\content\ — the folder the Steam depot uploads.
rem Usage:  package-windows.bat  [path to Unreal Engine 5.8, default C:\Program Files\Epic Games\UE_5.8]
setlocal
set UE=%~1
if "%UE%"=="" set UE=C:\Program Files\Epic Games\UE_5.8
set PROJECT=%~dp0..\WorldFracture.uproject
set OUT=%~dp0content
if not exist "%UE%\Engine\Build\BatchFiles\RunUAT.bat" (
  echo Unreal Engine 5.8 not found at "%UE%". Pass its folder:  package-windows.bat "D:\Epic\UE_5.8"
  exit /b 1
)
if exist "%OUT%" rmdir /s /q "%OUT%"
call "%UE%\Engine\Build\BatchFiles\RunUAT.bat" BuildCookRun ^
  -project="%PROJECT%" -noP4 -platform=Win64 -clientconfig=Shipping ^
  -build -cook -stage -pak -iostore -package -archive -archivedirectory="%OUT%" ^
  -prereqs -nodebuginfo -utf8output
if errorlevel 1 (
  echo Packaging failed - see the log above.
  exit /b 1
)
echo.
echo Packaged to %OUT%\Windows. Test it, then upload with upload.bat.
