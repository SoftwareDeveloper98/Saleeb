@echo off
rem Runs the ASP.NET Core API on http://0.0.0.0:5299 (reachable from the emulator and from a phone on the same Wi-Fi)
rem against SQL Server "." -> database OsretSaleeb, with the demo data synchronised on every start.
rem   run_backend.bat              Development (launch profile "http", Swagger on)
rem   run_backend.bat production   Production environment (launch profile "production-local", Swagger off)
rem Secrets (JWT key, bootstrap admin, demo password) come from the saleeb-api user-secrets store; see env\README.md.
if "%BACKEND_DIR%"=="" set BACKEND_DIR=%~dp0..\..\Saleeb Backend
set PROFILE=http
if /i "%1"=="production" set PROFILE=production-local
cd /d "%BACKEND_DIR%"
dotnet run --project src\Saleeb.Api --launch-profile %PROFILE% --urls http://0.0.0.0:5299
