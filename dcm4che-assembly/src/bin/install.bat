@echo off
rem -------------------------------------------------------------------------
rem install.bat - DCM4CHE Installer for Windows
rem -------------------------------------------------------------------------
rem Sets up DCM4CHE_HOME and optionally adds the bin directory to the
rem current user's PATH environment variable.
rem
rem Usage: bin\install.bat [--prefix <dir>] [--no-env]
rem   --prefix <dir>    Install to <dir> instead of the current distribution
rem                     directory (performs a copy)
rem   --no-env          Skip updating the user environment variables
rem -------------------------------------------------------------------------

setlocal enabledelayedexpansion

set "DIRNAME=%~dp0"
for %%i in ("%DIRNAME%..") do set "DCM4CHE_DIST=%%~fi"

set "PREFIX="
set "UPDATE_ENV=true"

:parse_args
if "%~1"=="" goto :done_args
if /i "%~1"=="--prefix" (
    set "PREFIX=%~2"
    shift
    shift
    goto :parse_args
)
if /i "%~1"=="--no-env" (
    set "UPDATE_ENV=false"
    shift
    goto :parse_args
)
echo Unknown option: %~1
echo Usage: %~nx0 [--prefix ^<dir^>] [--no-env]
exit /b 1

:done_args

rem -------------------------------------------------------------------------
rem Check Java requirement (Java 17+)
rem -------------------------------------------------------------------------
if not "%JAVA_HOME%"=="" (
    set "JAVA=%JAVA_HOME%\bin\java.exe"
) else (
    set "JAVA=java"
)

"%JAVA%" -version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Java not found. Please install Java 17 or newer and set JAVA_HOME.
    exit /b 1
)

for /f "tokens=3" %%v in ('"%JAVA%" -version 2^>^&1 ^| findstr /i "version"') do (
    set "JAVA_VER_STR=%%~v"
)
rem Extract major version number (handles both "17.x.x" and "1.8.x" styles)
for /f "tokens=1 delims=." %%m in ("!JAVA_VER_STR!") do set "JAVA_MAJOR=%%m"
if "!JAVA_MAJOR!"=="1" (
    for /f "tokens=2 delims=." %%m in ("!JAVA_VER_STR!") do set "JAVA_MAJOR=%%m"
)

if !JAVA_MAJOR! LSS 17 (
    echo ERROR: Java 17 or newer is required. Found version: !JAVA_VER_STR!
    exit /b 1
)

echo Java !JAVA_MAJOR! detected.

rem -------------------------------------------------------------------------
rem Determine installation directory
rem -------------------------------------------------------------------------
if not "%PREFIX%"=="" (
    set "DCM4CHE_HOME=%PREFIX%"
    if /i "!DCM4CHE_HOME!" NEQ "!DCM4CHE_DIST!" (
        echo Copying distribution to !DCM4CHE_HOME! ...
        if not exist "!DCM4CHE_HOME!" mkdir "!DCM4CHE_HOME!"
        xcopy /E /I /Y "%DCM4CHE_DIST%\*" "!DCM4CHE_HOME!\" >nul
        if errorlevel 1 (
            echo ERROR: Failed to copy distribution to !DCM4CHE_HOME!
            exit /b 1
        )
    )
) else (
    set "DCM4CHE_HOME=%DCM4CHE_DIST%"
)

echo DCM4CHE_HOME set to !DCM4CHE_HOME!

rem -------------------------------------------------------------------------
rem Update user environment variables
rem -------------------------------------------------------------------------
if "!UPDATE_ENV!"=="true" (
    rem Check if DCM4CHE_HOME is already set
    reg query "HKCU\Environment" /v "DCM4CHE_HOME" >nul 2>&1
    if not errorlevel 1 (
        echo WARNING: DCM4CHE_HOME already defined in user environment. Skipping update.
        echo   To update manually, run:
        echo     setx DCM4CHE_HOME "!DCM4CHE_HOME!"
        echo     setx PATH "%%PATH%%;!DCM4CHE_HOME!\bin"
    ) else (
        setx DCM4CHE_HOME "!DCM4CHE_HOME!"
        if errorlevel 1 (
            echo ERROR: Failed to set DCM4CHE_HOME in user environment.
            exit /b 1
        )

        rem Append bin directory to user PATH
        for /f "tokens=2*" %%a in ('reg query "HKCU\Environment" /v Path 2^>nul') do set "USER_PATH=%%b"
        setx PATH "!USER_PATH!;!DCM4CHE_HOME!\bin"
        if errorlevel 1 (
            echo ERROR: Failed to update PATH in user environment.
            exit /b 1
        )

        echo User environment updated:
        echo   DCM4CHE_HOME = !DCM4CHE_HOME!
        echo   PATH updated to include !DCM4CHE_HOME!\bin
        echo   Please open a new command prompt for the changes to take effect.
    )
) else (
    echo Skipping environment update (--no-env specified).
    echo   To configure manually, run in a new command prompt:
    echo     setx DCM4CHE_HOME "!DCM4CHE_HOME!"
    echo     setx PATH "%%PATH%%;!DCM4CHE_HOME!\bin"
)

echo.
echo DCM4CHE ${project.version} installation complete.
echo   Home directory : !DCM4CHE_HOME!
echo   Bin directory  : !DCM4CHE_HOME!\bin
echo.
echo Run 'dcmdump --help' to verify the installation.

endlocal
