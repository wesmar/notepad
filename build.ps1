#=============================================================================
# BUILD SCRIPT FOR NOTEPAD x86, x64 AND ARM64
#=============================================================================
# This PowerShell script automates the build process for both 32-bit and 64-bit
# versions of the Notepad application, including native Windows on ARM.
#
# BUILD PROCESS OVERVIEW:
# 1. Resource Compilation (rc.exe) - Compiles .rc files into .res binary resources
# 2. Assembly (ml.exe/ml64.exe) - Assembles .asm files into .obj object files
# 3. Linking (link.exe) - Links .obj files with .res and libraries into .exe
#
# REQUIRED TOOLS:
# - Visual Studio Build Tools (MSVC)
# - Windows SDK (for rc.exe, libraries)
#
# OUTPUT:
# - bin\Notepad_x86.exe (32-bit)
# - bin\Notepad_x64.exe (64-bit)
# - bin\Notepad_arm64.exe (native ARM64)
#=============================================================================

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Building Notepad x86, x64 and ARM64" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

#-----------------------------------------------------------------------------
# TOOL DISCOVERY
#-----------------------------------------------------------------------------
# Nothing here is hardcoded. The newest installed Visual Studio toolset is
# located through vswhere.exe, and the newest Windows SDK that actually ships
# rc.exe together with matching Include and Lib trees is chosen from the kit
# root. The script therefore keeps working after a Visual Studio or SDK update,
# and on a machine whose versions differ from the author's.
#-----------------------------------------------------------------------------

# --- Visual Studio / MSVC ---
# ml.exe    = 32-bit MASM assembler (for x86)
# ml64.exe  = 64-bit MASM assembler (for x64)
# link.exe  = Microsoft Linker
# Every Visual Studio-shell product answers vswhere, including ones that ship
# no C++ compiler at all (SQL Server Management Studio, for instance). So all
# candidate installations are collected and the choice is made on evidence:
# the newest toolset directory that actually contains ml64.exe wins.
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vsPaths = @()
if (Test-Path $vswhere) {
    $vsPaths += @(& $vswhere -all -products * -property installationPath) | Where-Object { $_ }
}
$vsPaths += @(Get-ChildItem "$env:ProgramFiles\Microsoft Visual Studio\*\*" -Directory -ErrorAction SilentlyContinue |
              Select-Object -ExpandProperty FullName)
$vsPaths += @(Get-ChildItem "${env:ProgramFiles(x86)}\Microsoft Visual Studio\*\*" -Directory -ErrorAction SilentlyContinue |
              Select-Object -ExpandProperty FullName)
$vsPaths = $vsPaths | Select-Object -Unique

$msvcAll = foreach ($vp in $vsPaths) {
    $toolsDir = Join-Path $vp "VC\Tools\MSVC"
    if (Test-Path $toolsDir) {
        Get-ChildItem $toolsDir -Directory -ErrorAction SilentlyContinue |
            Where-Object { Test-Path (Join-Path $_.FullName "bin\Hostx64\x64\ml64.exe") }
    }
}
$msvc = $msvcAll | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (-not $msvc) {
    Write-Host "ERROR: No MSVC toolset with ml64.exe found. Install the Desktop development with C++ workload." -ForegroundColor Red
    exit 1
}

$VSBASE = Join-Path $msvc.FullName "bin\Hostx64"
$ML64   = "$VSBASE\x64\ml64.exe"    # 64-bit assembler
$LINK64 = "$VSBASE\x64\link.exe"    # Linker (x64 host)
$ML32   = "$VSBASE\x86\ml.exe"      # 32-bit assembler
$LINK32 = "$VSBASE\x86\link.exe"    # Linker (x86 host)
$ARMASM64 = "$VSBASE\arm64\armasm64.exe"
$LINKARM64 = "$VSBASE\arm64\link.exe"
if (-not (Test-Path $ARMASM64)) {
    Write-Host "ERROR: ARM64 build tools are not installed in this MSVC toolset." -ForegroundColor Red
    exit 1
}

# --- Windows SDK ---
# rc.exe = Resource Compiler - compiles .rc resource scripts
$kitRoot = "${env:ProgramFiles(x86)}\Windows Kits\10"
$sdk = Get-ChildItem (Join-Path $kitRoot "bin") -Directory -ErrorAction SilentlyContinue |
       Where-Object {
           $_.Name -like "10.*" -and
           (Test-Path (Join-Path $_.FullName "x64\rc.exe")) -and
           (Test-Path (Join-Path $kitRoot "Include\$($_.Name)\um")) -and
           (Test-Path (Join-Path $kitRoot "Lib\$($_.Name)\um\x64"))
       } |
       Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (-not $sdk) {
    Write-Host "ERROR: No Windows SDK with rc.exe and matching Include/Lib trees was found under $kitRoot." -ForegroundColor Red
    exit 1
}

$SDKBIN     = Join-Path $sdk.FullName "x64"
$SDKINCLUDE = Join-Path $kitRoot "Include\$($sdk.Name)"
$SDKBASE    = Join-Path $kitRoot "Lib\$($sdk.Name)"
$RC         = Join-Path $SDKBIN "rc.exe"

Write-Host "  MSVC toolset  : $($msvc.FullName)" -ForegroundColor DarkGray
Write-Host "  MSVC version  : $($msvc.Name)"     -ForegroundColor DarkGray
Write-Host "  Windows SDK   : $($sdk.Name)"      -ForegroundColor DarkGray
Write-Host ""

# Put the located tools first on PATH for this process only
$env:PATH = "$VSBASE\x64;$VSBASE\x86;$SDKBIN;$env:PATH"

# Windows SDK library paths
# um   = User Mode libraries (kernel32, user32, gdi32, etc.)
# ucrt = Universal C Runtime libraries
$LIBPATH64_UM   = "$SDKBASE\um\x64"
$LIBPATH64_UCRT = "$SDKBASE\ucrt\x64"
$LIBPATH32_UM   = "$SDKBASE\um\x86"
$LIBPATH32_UCRT = "$SDKBASE\ucrt\x86"
$LIBPATHARM64_UM   = "$SDKBASE\um\arm64"
$LIBPATHARM64_UCRT = "$SDKBASE\ucrt\arm64"

#=============================================================================
# BUILD x86 (32-bit) VERSION
#=============================================================================
Write-Host "[1/3] Building x86 version..." -ForegroundColor Yellow
Push-Location x86  # Change to x86 directory

# Set include paths for resource compiler (needed for windows.h, etc.)
$env:INCLUDE = "$SDKINCLUDE\um;$SDKINCLUDE\shared;$SDKINCLUDE\ucrt"

#-----------------------------------------------------------------------------
# Step 1: Compile Resources (.rc -> .res)
# rc.exe converts resource scripts (dialogs, icons, strings, etc.) into
# binary resource files that can be linked into the executable.
#
# /c65001 = Use UTF-8 codepage for source file encoding
#-----------------------------------------------------------------------------
Write-Host "  - Compiling resources..." -ForegroundColor Cyan
& $RC /c65001 notepad.rc
if ($LASTEXITCODE -ne 0) {
    Pop-Location
    Write-Host "ERROR: Resource compilation failed!" -ForegroundColor Red
    exit 1
}

#-----------------------------------------------------------------------------
# Step 2: Assemble Source Files (.asm -> .obj)
# ml.exe (Microsoft Macro Assembler) converts assembly source to object files
#
# MASM OPTIONS:
#   /c    = Compile only (don't link)
#   /coff = Generate COFF (Common Object File Format) output
#   /Cp   = Preserve case of user identifiers (important for Win32 API)
#   /Cx   = Preserve case in public/extern symbols
#   /Zd   = Generate line number debug info
#   /Zf   = Make all symbols public (for debugging)
#   /Zi   = Generate complete debugging information
#-----------------------------------------------------------------------------
Write-Host "  - Assembling main.asm..." -ForegroundColor Cyan
& $ML32 /c /coff /Cp /Cx /Zd /Zf /Zi main.asm
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x86 build failed!" -ForegroundColor Red; exit 1 }

Write-Host "  - Assembling file.asm..." -ForegroundColor Cyan
& $ML32 /c /coff /Cp /Cx /Zd /Zf /Zi file.asm
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x86 build failed!" -ForegroundColor Red; exit 1 }

Write-Host "  - Assembling edit.asm..." -ForegroundColor Cyan
& $ML32 /c /coff /Cp /Cx /Zd /Zf /Zi edit.asm
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x86 build failed!" -ForegroundColor Red; exit 1 }

Write-Host "  - Assembling theme.asm..." -ForegroundColor Cyan
& $ML32 /c /coff /Cp /Cx /Zd /Zf /Zi theme.asm
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x86 build failed!" -ForegroundColor Red; exit 1 }

Write-Host "  - Assembling tray.asm..." -ForegroundColor Cyan
& $ML32 /c /coff /Cp /Cx /Zd /Zf /Zi tray.asm
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x86 build failed!" -ForegroundColor Red; exit 1 }

#-----------------------------------------------------------------------------
# Step 3: Link Object Files into Executable (.obj + .res + .lib -> .exe)
#
# LINKER OPTIONS:
#   /subsystem:windows = Create GUI application (no console window)
#   /entry:start       = Entry point is 'start' label (not main/WinMain)
#   /out:filename      = Output filename
#   /MANIFEST:EMBED    = Embed application manifest in executable
#   /MANIFESTINPUT:    = Specify manifest file to embed
#   /LIBPATH:          = Additional library search paths
#
# LIBRARIES LINKED:
#   kernel32.lib  = Core Windows API (process, memory, file I/O)
#   user32.lib    = User interface (windows, messages, menus)
#   gdi32.lib     = Graphics Device Interface (drawing, fonts)
#   comdlg32.lib  = Common dialogs (Open, Save, Print, Find)
#   shell32.lib   = Shell functions (file operations)
#   shlwapi.lib   = Shell Lightweight API (path manipulation)
#   comctl32.lib  = Common controls (status bar, toolbar)
#-----------------------------------------------------------------------------
Write-Host "  - Linking..." -ForegroundColor Cyan
& $LINK32 main.obj file.obj edit.obj theme.obj tray.obj notepad.res `
    /subsystem:windows `
    /entry:start `
    /out:Notepad_x86.exe `
    /MANIFEST:EMBED `
    /MANIFESTINPUT:notepad.manifest `
    "/LIBPATH:$LIBPATH32_UM" `
    "/LIBPATH:$LIBPATH32_UCRT" `
    kernel32.lib user32.lib gdi32.lib comdlg32.lib shell32.lib shlwapi.lib comctl32.lib

if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x86 linking failed!" -ForegroundColor Red; exit 1 }

Write-Host "[x86] Build successful!" -ForegroundColor Green
Pop-Location  # Return to original directory

#=============================================================================
# BUILD x64 (64-bit) VERSION
#=============================================================================
Write-Host "[2/3] Building x64 version..." -ForegroundColor Yellow
Push-Location x64  # Change to x64 directory

# Set include paths for resource compiler
$env:INCLUDE = "$SDKINCLUDE\um;$SDKINCLUDE\shared;$SDKINCLUDE\ucrt"

#-----------------------------------------------------------------------------
# Step 1: Compile Resources
#-----------------------------------------------------------------------------
Write-Host "  - Compiling resources..." -ForegroundColor Cyan
& $RC /c65001 notepad.rc
if ($LASTEXITCODE -ne 0) {
    Pop-Location
    Write-Host "ERROR: Resource compilation failed!" -ForegroundColor Red
    exit 1
}

#-----------------------------------------------------------------------------
# Step 2: Assemble Source Files
# ml64.exe is the 64-bit MASM assembler
#
# Note: /coff is not needed for ml64.exe (it outputs COFF by default)
# The x64 assembler has slightly different default options than x86
#-----------------------------------------------------------------------------
Write-Host "  - Assembling main.asm..." -ForegroundColor Cyan
& $ML64 /c /Cp /Cx /Zd /Zf /Zi main.asm
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x64 build failed!" -ForegroundColor Red; exit 1 }

Write-Host "  - Assembling file.asm..." -ForegroundColor Cyan
& $ML64 /c /Cp /Cx /Zd /Zf /Zi file.asm
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x64 build failed!" -ForegroundColor Red; exit 1 }

Write-Host "  - Assembling edit.asm..." -ForegroundColor Cyan
& $ML64 /c /Cp /Cx /Zd /Zf /Zi edit.asm
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x64 build failed!" -ForegroundColor Red; exit 1 }

Write-Host "  - Assembling theme.asm..." -ForegroundColor Cyan
& $ML64 /c /Cp /Cx /Zd /Zf /Zi theme.asm
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x64 build failed!" -ForegroundColor Red; exit 1 }

Write-Host "  - Assembling tray.asm..." -ForegroundColor Cyan
& $ML64 /c /Cp /Cx /Zd /Zf /Zi tray.asm
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x64 build failed!" -ForegroundColor Red; exit 1 }

#-----------------------------------------------------------------------------
# Step 3: Link Object Files
# Same libraries as x86, but using x64 versions from SDK
#-----------------------------------------------------------------------------
Write-Host "  - Linking..." -ForegroundColor Cyan
& $LINK64 main.obj file.obj edit.obj theme.obj tray.obj notepad.res `
    /subsystem:windows `
    /entry:start `
    /out:Notepad_x64.exe `
    /MANIFEST:EMBED `
    /MANIFESTINPUT:notepad.manifest `
    "/LIBPATH:$LIBPATH64_UM" `
    "/LIBPATH:$LIBPATH64_UCRT" `
    kernel32.lib user32.lib gdi32.lib comdlg32.lib shell32.lib shlwapi.lib comctl32.lib

if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: x64 linking failed!" -ForegroundColor Red; exit 1 }

Write-Host "[x64] Build successful!" -ForegroundColor Green
Pop-Location  # Return to original directory

#=============================================================================
# BUILD ARM64 (native Windows on ARM) VERSION
#=============================================================================
Write-Host "[3/3] Building ARM64 version..." -ForegroundColor Yellow
Push-Location arm64

$env:INCLUDE = "$SDKINCLUDE\um;$SDKINCLUDE\shared;$SDKINCLUDE\ucrt"
Write-Host "  - Compiling resources..." -ForegroundColor Cyan
& $RC /c65001 /fo notepad.res ..\x64\notepad.rc
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: ARM64 resources failed!" -ForegroundColor Red; exit 1 }

$arm64Files = @("main", "file", "edit", "theme", "tray")
foreach ($module in $arm64Files) {
    Write-Host "  - Assembling $module.asm..." -ForegroundColor Cyan
    & $ARMASM64 -nologo -g -i . "$module.asm" "$module.obj"
    if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: ARM64 assembly failed!" -ForegroundColor Red; exit 1 }
}

Write-Host "  - Linking..." -ForegroundColor Cyan
& $LINKARM64 main.obj file.obj edit.obj theme.obj tray.obj notepad.res `
    /machine:arm64 `
    /subsystem:windows `
    /entry:start `
    /out:Notepad_arm64.exe `
    /MANIFEST:EMBED `
    /MANIFESTINPUT:..\x64\notepad.manifest `
    "/LIBPATH:$LIBPATHARM64_UM" `
    "/LIBPATH:$LIBPATHARM64_UCRT" `
    kernel32.lib user32.lib gdi32.lib comdlg32.lib shell32.lib shlwapi.lib comctl32.lib dwmapi.lib uxtheme.lib advapi32.lib
if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Host "ERROR: ARM64 linking failed!" -ForegroundColor Red; exit 1 }

Write-Host "[ARM64] Build successful!" -ForegroundColor Green
Pop-Location

#=============================================================================
# POST-BUILD: Move Binaries and Clean Up
#=============================================================================
Write-Host ""
Write-Host "Moving binaries to bin folder..." -ForegroundColor Yellow

# Create bin directory if it doesn't exist
if (!(Test-Path "bin")) { New-Item -ItemType Directory -Path "bin" | Out-Null }

# Move compiled executables to bin folder
Move-Item -Path "x86\Notepad_x86.exe" -Destination "bin\Notepad_x86.exe" -Force
Move-Item -Path "x64\Notepad_x64.exe" -Destination "bin\Notepad_x64.exe" -Force
Move-Item -Path "arm64\Notepad_arm64.exe" -Destination "bin\Notepad_arm64.exe" -Force

#-----------------------------------------------------------------------------
# Clean up intermediate files
# .obj = Object files (compiled assembly)
# .res = Compiled resource files
# These are only needed during build and can be regenerated
#-----------------------------------------------------------------------------
Write-Host "Cleaning up intermediate files..." -ForegroundColor Yellow
Remove-Item -Path "x86\*.obj" -ErrorAction SilentlyContinue
Remove-Item -Path "x86\*.res" -ErrorAction SilentlyContinue
Remove-Item -Path "x64\*.obj" -ErrorAction SilentlyContinue
Remove-Item -Path "x64\*.res" -ErrorAction SilentlyContinue
Remove-Item -Path "arm64\*.obj" -ErrorAction SilentlyContinue
Remove-Item -Path "arm64\*.res" -ErrorAction SilentlyContinue

#=============================================================================
# BUILD COMPLETE
#=============================================================================
Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "Build completed successfully!" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host "Binary locations:"
Write-Host "  - bin\Notepad_x86.exe (x86)"
Write-Host "  - bin\Notepad_x64.exe (x64)"
Write-Host "  - bin\Notepad_arm64.exe (ARM64 native)"
Write-Host "============================================" -ForegroundColor Green
