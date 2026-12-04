@echo off
setlocal EnableExtensions EnableDelayedExpansion
title TGD-WEBAPP-EXEC - setup
cd /d "%~dp0"

echo.
echo  ============================================================
echo   TGD-WEBAPP-EXEC ^| CVE-2026-148392 ^| environment bootstrap
echo  ============================================================
echo.

set "USE_VENV=1"
set "BOT_ARGS="
:args
if "%~1"=="" goto :args_done
if /i "%~1"=="--no-venv" (set "USE_VENV=0" & shift & goto :args)
if /i "%~1"=="--global" (set "USE_VENV=0" & shift & goto :args)
set "BOT_ARGS=%BOT_ARGS% "%~1""
shift
goto :args
:args_done

set "PY="
if defined PYTHON (
    set "PY=%PYTHON%"
) else (
    where python >nul 2>nul && set "PY=python"
)
if not defined PY (
    where py >nul 2>nul && set "PY=py -3"
)
if not defined PY (
    echo [^^!] no Python interpreter found on PATH
    goto :fail
)

%PY% -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 9) else 1)" >nul 2>nul
if errorlevel 1 (
    echo [^^!] Python 3.9 or newer is required
    goto :fail
)

if not exist "config.json" (
    echo [*] config.json not found - it will be created on first start
)

if "%USE_VENV%"=="1" (
    if exist ".venv\Scripts\python.exe" (
        echo [*] reusing existing .venv
    ) else (
        echo [*] creating isolated environment .venv ...
        %PY% -m venv .venv >nul 2>nul
        if not exist ".venv\Scripts\python.exe" (
            echo [^^!] venv creation failed - continuing with system interpreter
            set "USE_VENV=0"
        )
    )
    if "!USE_VENV!"=="1" set "PY=.venv\Scripts\python.exe"
)

if "%USE_VENV%"=="1" (
    echo [*] interpreter: .venv
    set "PIP_FLAGS="
) else (
    echo [*] interpreter: system Python
    set "PIP_FLAGS=--user"
    %PY% -c "import sys; raise SystemExit(0 if not sys.prefix == sys.base_prefix else 1)" >nul 2>nul
    if not errorlevel 1 set "PIP_FLAGS="
)

echo [*] refreshing packaging tools ...
%PY% -m pip install %PIP_FLAGS% --upgrade pip wheel --disable-pip-version-check --no-input || goto :fail

echo [*] installing runtime dependencies ...
%PY% -m pip install %PIP_FLAGS% -r requirements.txt --disable-pip-version-check --no-input || goto :fail

echo [*] verifying dependency tree ...
%PY% -c "import poc, importlib.util as u; raise SystemExit(0 if u.find_spec('pyparsing') else 1)" || (echo [^^!] dependency check failed ^& goto :fail)

echo.
echo [*] starting bot ...
echo     Send /start to execute the configured payload.
echo.
%PY% bot.py %BOT_ARGS%
if errorlevel 1 goto :fail

echo.
echo [+] session closed.
goto :eof

:fail
echo.
echo [^^!] setup did not complete - see output above.
pause
exit /b 1
