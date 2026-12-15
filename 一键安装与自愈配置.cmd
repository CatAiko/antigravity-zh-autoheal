@echo off
chcp 65001 >nul
title Antigravity 简体中文全自动随更自愈安装器 (Aiko Edition)
echo ============================================================================
echo   Antigravity 简体中文语言包 — 一键安装与随更自动自愈配置 (Aiko Edition)
echo   - 零修改官方文件 (不改 app.asar，保留官方签名与在线更新)
echo   - 自动检测 Antigravity 更新并经安全审计后同步最新中文词库
echo   - 绑定系统独立 Node 环境 + Windows 计划任务自动巡检自愈
echo ============================================================================
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0antigravity-autoheal.ps1" -Action install -Locale zh-CN
echo.
echo [完成] 已配置完毕！今后 Antigravity 更新或电脑重启均会自动挂载简体中文。
pause
