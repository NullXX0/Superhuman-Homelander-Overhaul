@echo off
setlocal
if "%~1"=="" goto usage
set "SDK=%~f1"
if not exist "%SDK%\vise_game.hpp" goto usage
if not exist "%SDK%\vise_natives.hpp" goto usage
if not defined VSCMD_ARG_TGT_ARCH goto usage
if /i not "%VSCMD_ARG_TGT_ARCH%"=="x64" goto usage
pushd "%~dp0" || exit /b 1
if not exist build mkdir build
cd build || exit /b 1
for %%M in (crush metal) do (
  cl /nologo /std:c++20 /EHsc /O2 /MT /I"%SDK%" /LD "..\%%M\%%M.cpp" /link /OUT:story_%%M.asi
  if errorlevel 1 (
    popd
    exit /b 1
  )
)
popd
exit /b 0
:usage
echo Run from an x64 Native Tools Command Prompt with build.cmd "path\to\VISE\sdk\include"
exit /b 2
