@echo off
rem Uploads the packaged game (content\Windows) to Steam as a new build on the "beta" branch.
rem Needs steamcmd (Steamworks SDK: tools\ContentBuilder\builder\steamcmd.exe) and your Steamworks builder account.
rem Usage:  upload.bat <steam username> [path to steamcmd.exe]
setlocal
set USER=%~1
set STEAMCMD=%~2
if "%USER%"=="" (
  echo Usage: upload.bat ^<steam username^> [path to steamcmd.exe]
  exit /b 1
)
if "%STEAMCMD%"=="" set STEAMCMD=steamcmd.exe
"%STEAMCMD%" +login %USER% +run_app_build "%~dp0scripts\app_build.vdf" +quit
