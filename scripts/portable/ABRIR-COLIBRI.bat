@echo off
title Colibri - Arranque
rem ABRIR-COLIBRI.bat — Doble clic para abrir Colibrí portable.
rem La primera ejecución tarda 1-2 minutos (prepara la base de datos solo).
rem No requiere instalar nada: Java y PostgreSQL van dentro del paquete.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Iniciar-Colibri.ps1"
