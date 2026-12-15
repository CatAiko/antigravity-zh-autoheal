@echo off
chcp 65001 >nul
title Antigravity 简体中文语言包 — 一键卸载与恢复原版
echo ============================================================================
echo   正在停止后台守护进程、移除自愈计划任务并恢复 Antigravity 英文原版...
echo ============================================================================
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0antigravity-autoheal.ps1" -Action uninstall
echo.
echo [完成] 已恢复为英文原版！
pause
