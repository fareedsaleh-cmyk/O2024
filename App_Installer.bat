@echo off
set "KEY=HKLM\SOFTWARE\Policies\Microsoft\Windows\AppInstaller"
reg add "%KEY%" /v EnableAppInstaller /t REG_DWORD /d 1 /f >nul
gpupdate /target:computer /force >nul
reg query "%KEY%" /v EnableAppInstaller
