@echo off
rem Makes one slot of your Lovers in a Dangerous Spacetime save a "prepared save" (intro watched, nothing else).
rem Shows your three slots and asks which one. Backups go to the "backups" folder here.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0reset-run-slot.ps1" %*
pause
