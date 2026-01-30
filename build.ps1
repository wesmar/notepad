#=============================================================================
# BUILD SCRIPT FOR NOTEPAD x86 AND x64
#=============================================================================
# This PowerShell script automates the build process for both 32-bit and 64-bit
# versions of the Notepad application.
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
#=============================================================================

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Building Notepad x86 and x64" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

#-----------------------------------------------------------------------------
# TOOL PATHS CONFIGURATION
# Adjust these paths to match your Visual Studio installation
#-----------------------------------------------------------------------------

# MSVC compiler/assembler/linker paths
# ml.exe    = 32-bit MASM assembler (for x86)
# ml64.exe  = 64-bit MASM assembler (for x64)
# link.exe  = Microsoft Linker
$VSBASE = "C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Tools\MSVC\14.50.35717\bin\Hostx64"
$ML64 = "$VSBASE\x64\ml64.exe"    # 64-bit assembler
$LINK64 = "$VSBASE\x64\link.exe"  # Linker (x64 host)
$ML32 = "$VSBASE\x86\ml.exe"      # 32-bit assembler
$LINK32 = "$VSBASE\x86\link.exe"  # Linker (x86 host)

# Windows SDK paths (for resource compiler and header files)
# rc.exe = Resource Compiler - compiles .rc resource scripts
$SDKBIN = "C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64"
$SDKINCLUDE = "C:\Program Files (x86)\Windows Kits\10\Include\10.0.26100.0"

# Add tools to PATH so they can be found
$env:PATH += ";$VSBASE\x64;$VSBASE\x86;$SDKBIN"

# Windows SDK library paths
# um = User Mode libraries (kernel32, user32, gdi32, etc.)
# ucrt = Universal C Runtime libraries
$SDKBASE = "C:\Program Files (x86)\Windows Kits\10\Lib\10.0.26100.0"
$LIBPATH64_UM = "$SDKBASE\um\x64"
$LIBPATH64_UCRT = "$SDKBASE\ucrt\x64"
$LIBPATH32_UM = "$SDKBASE\um\x86"
$LIBPATH32_UCRT = "$SDKBASE\ucrt\x86"

#=============================================================================
# BUILD x86 (32-bit) VERSION
#=============================================================================
Write-Host "[1/2] Building x86 version..." -ForegroundColor Yellow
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
& rc /c65001 notepad.rc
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
& $LINK32 main.obj file.obj edit.obj notepad.res `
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
Write-Host "[2/2] Building x64 version..." -ForegroundColor Yellow
Push-Location x64  # Change to x64 directory

# Set include paths for resource compiler
$env:INCLUDE = "$SDKINCLUDE\um;$SDKINCLUDE\shared;$SDKINCLUDE\ucrt"

#-----------------------------------------------------------------------------
# Step 1: Compile Resources
#-----------------------------------------------------------------------------
Write-Host "  - Compiling resources..." -ForegroundColor Cyan
& rc /c65001 notepad.rc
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

#-----------------------------------------------------------------------------
# Step 3: Link Object Files
# Same libraries as x86, but using x64 versions from SDK
#-----------------------------------------------------------------------------
Write-Host "  - Linking..." -ForegroundColor Cyan
& $LINK64 main.obj file.obj edit.obj notepad.res `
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
# POST-BUILD: Move Binaries and Clean Up
#=============================================================================
Write-Host ""
Write-Host "Moving binaries to bin folder..." -ForegroundColor Yellow

# Create bin directory if it doesn't exist
if (!(Test-Path "bin")) { New-Item -ItemType Directory -Path "bin" | Out-Null }

# Move compiled executables to bin folder
Move-Item -Path "x86\Notepad_x86.exe" -Destination "bin\Notepad_x86.exe" -Force
Move-Item -Path "x64\Notepad_x64.exe" -Destination "bin\Notepad_x64.exe" -Force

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
Write-Host "============================================" -ForegroundColor Green
