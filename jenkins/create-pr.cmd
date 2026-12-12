@echo off
REM ============================================================================
REM  Lab4 Jenkins DevOps CI：在 Maven 测试通过后，为 dev -> main 创建 Pull Request
REM
REM  认证：脚本不保存任何 Token，只从 Jenkins Credentials Binding 注入的
REM        GH_TOKEN 环境变量读取（GitHub Personal Access Token classic）。
REM  幂等：先查询是否已存在 dev -> main 的开放 PR，存在则直接返回 0，
REM        避免 Poll SCM 每次轮询都重复创建 PR。
REM ============================================================================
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

REM --- 定位 gh CLI：优先使用安装目录，其次依赖 PATH（实验手册允许使用绝对路径）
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

REM --- 查询已存在的开放 PR（gh pr list 输出 JSON，用 --jq 取第一个编号）
if exist "%PRNUM_FILE%" del /q "%PRNUM_FILE%" >nul 2>&1
"%GH_CMD%" pr list --repo %REPO% --base %BASE% --head %HEAD% --state open --json number --jq ".[0].number" > "%PRNUM_FILE%" 2>nul
set "PRNUM="
if exist "%PRNUM_FILE%" set /p PRNUM=<"%PRNUM_FILE%"

if not "%PRNUM%"=="" (
  echo [INFO] An open pull request %BASE% ^<- %HEAD% already exists: #%PRNUM%
  echo [INFO] Skip creating a duplicate pull request.
  exit /b 0
)

REM --- 不存在则创建
"%GH_CMD%" pr create --title "%PR_TITLE%" --body "%PR_BODY%" --base %BASE% --head %HEAD% --repo %REPO%
if errorlevel 1 (
  echo [ERROR] gh pr create failed.
  exit /b 1
)

echo [OK] Pull request %BASE% ^<- %HEAD% created.
exit /b 0
