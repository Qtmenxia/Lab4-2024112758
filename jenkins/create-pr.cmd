@echo off
REM ===========================================================================
REM Lab4 Jenkins DevOps CI - create the Pull Request dev -> main
REM
REM Auth  : no token is stored in this script. The GitHub Personal Access Token
REM         (classic) is injected by the Jenkins Credentials Binding plugin into
REM         the GH_TOKEN environment variable.
REM Idempotent: the script first looks for an open dev -> main pull request and
REM         exits with 0 when one already exists, so that the Poll SCM trigger
REM         never creates duplicate pull requests.
REM
REM NOTE: this file is intentionally pure ASCII so that it is parsed correctly
REM       by cmd.exe regardless of the active console code page.
REM ===========================================================================
setlocal EnableExtensions

if "%GH_TOKEN%"=="" (
  echo [ERROR] GH_TOKEN is not set.
  echo [ERROR] Bind the Jenkins credential "github-token" to GH_TOKEN in the job configuration.
  exit /b 1
)

set "REPO=Qtmenxia/Lab4-2024112758"
set "BASE=main"
set "HEAD=dev"
set "PR_TITLE=Auto PR from dev-Jenkins to main"
set "PR_BODY=This is an auto PR from Jenkins."
set "PRNUM_FILE=%TEMP%\lab4_jenkins_prnum.txt"

REM --- locate the GitHub CLI: prefer the installed folder, fall back to PATH
REM     (the lab handbook allows using an absolute path when PATH is missing)
set "GH_CMD=gh"
if exist "E:\tools\gh\bin\gh.exe" set "GH_CMD=E:\tools\gh\bin\gh.exe"

echo ==========================
echo GitHub CLI Pull Request
echo ==========================
"%GH_CMD%" --version
if errorlevel 1 (
  echo [ERROR] GitHub CLI is not available.
  exit /b 1
)
echo Repository : %REPO%
echo Base branch: %BASE%
echo Head branch: %HEAD%

REM --- query the already open dev -> main pull request (if any)
if exist "%PRNUM_FILE%" del /q "%PRNUM_FILE%" >nul 2>&1
"%GH_CMD%" pr list --repo %REPO% --base %BASE% --head %HEAD% --state open --json number --jq ".[0].number" > "%PRNUM_FILE%" 2>nul
set "PRNUM="
if exist "%PRNUM_FILE%" set /p PRNUM=<"%PRNUM_FILE%"

if not "%PRNUM%"=="" (
  echo [INFO] An open pull request %BASE% ^<- %HEAD% already exists: #%PRNUM%
  echo [INFO] Skip creating a duplicate pull request.
  exit /b 0
)

REM --- create it when there is none
"%GH_CMD%" pr create --title "%PR_TITLE%" --body "%PR_BODY%" --base %BASE% --head %HEAD% --repo %REPO%
if errorlevel 1 (
  echo [ERROR] gh pr create failed.
  exit /b 1
)

echo [OK] Pull request %BASE% ^<- %HEAD% created.
exit /b 0
