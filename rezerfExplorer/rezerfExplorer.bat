@echo off
chcp 65001 >nul
title rezerfExplorer - Explorer Backup Utility
color 0A
setlocal enabledelayedexpansion

:: ==============================================
::         rezerfExplorer v1.0
::         Developer: ExEintel
:: ==============================================

echo ================================================
echo        rezerfExplorer v1.0
echo        Developer: ExEintel
echo ================================================
echo.
echo Creating backup of system explorer.exe...
echo.

:: ==============================================
:: ADMINISTRATOR PRIVILEGES CHECK
:: ==============================================

echo Checking administrator privileges...
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Administrator rights required!
    echo Please run this program as Administrator.
    echo.
    pause
    exit /b 1
)
echo Administrator privileges confirmed.
echo.

:: ==============================================
:: SYSTEM INFORMATION
:: ==============================================

echo Reading Windows version information...
for /f "tokens=*" %%i in ('ver') do set WINVER_FULL=%%i
set "WINVER=%WINVER_FULL:*Version =%"
echo Windows Version: %WINVER%
echo.

if "%PROCESSOR_ARCHITECTURE%"=="AMD64" (
    set ARCHITECTURE=64-bit
) else (
    set ARCHITECTURE=32-bit
)
echo Architecture: %ARCHITECTURE%
echo.

:: ==============================================
:: CHECK EXISTING BACKUPS
:: ==============================================

echo Checking for existing backups...
dir "C:\Windows\explorer_backup_*.zip" /b >nul 2>&1
if %errorlevel% equ 0 (
    echo Found existing backup archives:
    for /f "tokens=*" %%f in ('dir "C:\Windows\explorer_backup_*.zip" /b 2^>nul') do (
        echo   %%f
    )
) else (
    echo No existing backups found.
)
echo.

:: ==============================================
:: CREATE TIMESTAMP AND FOLDER
:: ==============================================

set TIMESTAMP=%date:~-4%%date:~3,2%%date:~0,2%_%time:~0,2%%time:~3,2%%time:~6,2%
set TIMESTAMP=%TIMESTAMP: =0%
set TIMESTAMP=%TIMESTAMP::=%
set BACKUP_FOLDER=explorerdump_%TIMESTAMP%

echo Creating backup folder: %BACKUP_FOLDER%
mkdir "%TEMP%\%BACKUP_FOLDER%" 2>nul
if not exist "%TEMP%\%BACKUP_FOLDER%" (
    echo ERROR: Failed to create backup folder.
    goto error_cleanup
)
echo Backup folder created successfully.
echo.

:: ==============================================
:: COPY EXPLORER.EXE
:: ==============================================

echo Copying explorer.exe from system directory...
if exist "%SystemRoot%\explorer.exe" (
    copy "%SystemRoot%\explorer.exe" "%TEMP%\%BACKUP_FOLDER%\explorer.exe" >nul
    if %errorlevel% neq 0 (
        echo ERROR: Failed to copy explorer.exe.
        goto error_cleanup
    )
    echo explorer.exe copied successfully.
) else (
    echo ERROR: explorer.exe not found in system directory.
    goto error_cleanup
)
echo.

:: ==============================================
:: VERIFY FILE INTEGRITY
:: ==============================================

echo Verifying explorer.exe integrity...
if exist "%SystemRoot%\explorer.exe" (
    for %%F in ("%SystemRoot%\explorer.exe") do set ORIG_SIZE=%%~zF
    for %%F in ("%TEMP%\%BACKUP_FOLDER%\explorer.exe") do set BACKUP_SIZE=%%~zF
    
    if "!ORIG_SIZE!"=="!BACKUP_SIZE!" (
        echo Integrity check: PASSED ^(Size: !ORIG_SIZE! bytes^)
    ) else (
        echo WARNING: File size mismatch!
        echo   Original: !ORIG_SIZE! bytes
        echo   Backup: !BACKUP_SIZE! bytes
    )
)
echo.

:: ==============================================
:: CREATE SYSTEM INFO FILE
:: ==============================================

echo Creating system information file...
(
echo ================================================
echo        System Information
echo        rezerfExplorer Backup
echo ================================================
echo.
echo Backup created on: %date% %time%
echo Windows Version: %WINVER%
echo System Architecture: %ARCHITECTURE%
echo Computer Name: %COMPUTERNAME%
echo Username: %USERNAME%
echo.
echo explorer.exe Details:
echo Location: %SystemRoot%\explorer.exe
echo Original Size: %ORIG_SIZE% bytes
echo Backup Size: %BACKUP_SIZE% bytes
echo.
echo ================================================
) > "%TEMP%\%BACKUP_FOLDER%\info.txt"

echo System information saved to info.txt.
echo.

:: ==============================================
:: MOVE TO C:\WINDOWS
:: ==============================================

echo Moving backup folder to C:\Windows...
if exist "C:\Windows\%BACKUP_FOLDER%" (
    echo WARNING: Folder already exists in C:\Windows.
    echo Creating alternative name...
    set BACKUP_FOLDER=%BACKUP_FOLDER%_alt
    mkdir "%TEMP%\%BACKUP_FOLDER%" 2>nul
    move "%TEMP%\explorerdump_%TIMESTAMP%\*" "%TEMP%\%BACKUP_FOLDER%\" >nul
    rmdir "%TEMP%\explorerdump_%TIMESTAMP%" 2>nul
)

move "%TEMP%\%BACKUP_FOLDER%" "C:\Windows\" >nul
if %errorlevel% neq 0 (
    echo ERROR: Failed to move folder to C:\Windows.
    echo Trying alternative location...
    move "%TEMP%\%BACKUP_FOLDER%" "%USERPROFILE%\Desktop\" >nul
    if %errorlevel% equ 0 (
        set BACKUP_PATH=%USERPROFILE%\Desktop\%BACKUP_FOLDER%
        echo Folder moved to Desktop.
    ) else (
        echo CRITICAL ERROR: Cannot move backup folder.
        goto error_cleanup
    )
) else (
    set BACKUP_PATH=C:\Windows\%BACKUP_FOLDER%
    echo Folder successfully moved to C:\Windows.
)
echo.

:: ==============================================
:: CREATE ZIP ARCHIVE
:: ==============================================

echo Creating ZIP archive...
set ZIP_NAME=explorer_backup_%TIMESTAMP%.zip
set ZIP_PATH=C:\Windows\%ZIP_NAME%

echo Creating archive: %ZIP_NAME%

:: Method 1: PowerShell (preferred)
powershell -Command "& {Add-Type -Assembly 'System.IO.Compression.FileSystem'; [IO.Compression.ZipFile]::CreateFromDirectory('%BACKUP_PATH%', '%ZIP_PATH%');}" >nul 2>&1

if exist "%ZIP_PATH%" (
    echo ZIP archive created successfully: %ZIP_PATH%
    for %%F in ("%ZIP_PATH%") do (
        set ZIP_SIZE=%%~zF
        echo Archive size: !ZIP_SIZE! bytes
    )
) else (
    echo WARNING: Failed to create ZIP archive using PowerShell.
    echo Trying alternative method...
    
    :: Method 2: Using compact command
    echo Creating compressed folder...
    compact /c "%BACKUP_PATH%" >nul
    if %errorlevel% equ 0 (
        echo Folder compressed using Windows compression.
        set ZIP_PATH=%BACKUP_PATH%
    ) else (
        echo NOTE: Backup folder created but not compressed.
        echo Location: %BACKUP_PATH%
        set ZIP_PATH=
    )
)
echo.

:: ==============================================
:: CLEANUP TEMPORARY FILES
:: ==============================================

echo Cleaning up temporary files...
if exist "%BACKUP_PATH%" (
    if "%BACKUP_PATH%" NEQ "%ZIP_PATH%" (
        if defined ZIP_PATH (
            if exist "%ZIP_PATH%" (
                rmdir /s /q "%BACKUP_PATH%" >nul 2>&1
                if not exist "%BACKUP_PATH%" (
                    echo Temporary files cleaned up.
                ) else (
                    echo WARNING: Could not delete temporary folder.
                    echo You may need to manually delete: %BACKUP_PATH%
                )
            )
        )
    )
)
echo.

:: ==============================================
:: CREATE LOG FILE
:: ==============================================

echo Creating operation log...
(
echo rezerfExplorer Operation Log
echo ===========================
echo Date: %date%
echo Time: %time%
echo User: %USERNAME%
echo Computer: %COMPUTERNAME%
echo Windows: %WINVER%
echo Architecture: %ARCHITECTURE%
echo Backup Folder: %BACKUP_FOLDER%
echo.
if defined ZIP_NAME echo ZIP Archive: %ZIP_NAME%
if defined ZIP_SIZE echo Archive Size: %ZIP_SIZE% bytes
echo Original explorer.exe: %ORIG_SIZE% bytes
echo Backup explorer.exe: %BACKUP_SIZE% bytes
echo.
if defined ZIP_PATH (
    if exist "%ZIP_PATH%" (
        echo Status: SUCCESS - ZIP archive created
        echo Location: %ZIP_PATH%
    ) else (
        echo Status: PARTIAL - Folder created, no ZIP
        echo Location: %BACKUP_PATH%
    )
) else (
    echo Status: PARTIAL - Only folder created
    echo Location: %BACKUP_PATH%
)
echo ===========================
) > "%USERPROFILE%\Desktop\rezerfExplorer_log.txt"

echo Log file created: %USERPROFILE%\Desktop\rezerfExplorer_log.txt
echo.

:: ==============================================
:: COMPLETION MESSAGE
:: ==============================================

echo ================================================
echo        BACKUP COMPLETED SUCCESSFULLY
echo ================================================
echo.

if defined ZIP_PATH (
    if exist "%ZIP_PATH%" (
        echo Backup archive created:
        echo   Location: %ZIP_PATH%
        echo   Size: %ZIP_SIZE% bytes
        echo   Contains: explorer.exe + system info
    ) else if exist "%BACKUP_PATH%" (
        echo Backup folder created:
        echo   Location: %BACKUP_PATH%
        echo   Contains: explorer.exe + system info
    )
)

echo.
echo Summary:
echo - Windows Version: %WINVER%
echo - Architecture: %ARCHITECTURE%
echo - explorer.exe Size: %ORIG_SIZE% bytes
echo - Backup completed: %date% %time%
echo - Log file: %USERPROFILE%\Desktop\rezerfExplorer_log.txt
echo.
echo Press any key to exit...
pause >nul
exit /b 0

:: ==============================================
:: ERROR CLEANUP ROUTINE
:: ==============================================

:error_cleanup
echo.
echo ================================================
echo        ERROR CLEANUP
echo ================================================
echo.
echo Removing temporary files...
if exist "%TEMP%\explorerdump_*" rmdir /s /q "%TEMP%\explorerdump_*" 2>nul
if exist "%TEMP%\%BACKUP_FOLDER%" rmdir /s /q "%TEMP%\%BACKUP_FOLDER%" 2>nul
if exist "%BACKUP_PATH%" rmdir /s /q "%BACKUP_PATH%" 2>nul
echo Cleanup completed.
echo Press any key to exit...
pause >nul
exit /b 1