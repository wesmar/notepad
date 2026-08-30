;=============================================================================
; NOTEPAD x86 - Function Prototypes (proto.inc)
;=============================================================================
; This file declares function prototypes for the Notepad application.
; In MASM, prototypes enable type checking and simplified INVOKE syntax.
;
; Architecture: x86 (32-bit)
; Calling Convention: stdcall (callee cleans stack)
;=============================================================================

;-----------------------------------------------------------------------------
; Common Dialog API Functions (comdlg32.dll)
; These are used for Find/Replace dialog functionality
;-----------------------------------------------------------------------------
RegisterWindowMessageW proto :DWORD   ; Register a custom window message
FindTextW proto :DWORD                ; Display Find dialog (modeless)
ReplaceTextW proto :DWORD             ; Display Replace dialog (modeless)
IsDialogMessageW proto :DWORD, :DWORD ; Check if message is for a dialog

; Unicode/ANSI text equates - map generic names to Unicode versions
RegisterWindowMessage TEXTEQU <RegisterWindowMessageW>
FindText TEXTEQU <FindTextW>
ReplaceText TEXTEQU <ReplaceTextW>
IsDialogMessage TEXTEQU <IsDialogMessageW>

;-----------------------------------------------------------------------------
; Application Entry Points and Window Procedure
;-----------------------------------------------------------------------------
WinMain proto :DWORD, :DWORD, :DWORD, :DWORD  ; hInstance, hPrevInstance, lpCmdLine, nCmdShow
WndProc proto :DWORD, :DWORD, :DWORD, :DWORD  ; hwnd, uMsg, wParam, lParam
;-----------------------------------------------------------------------------
; Theme, DPI and owner-drawn status bar (theme.asm)
;-----------------------------------------------------------------------------
ThemeApply proto                ; Resolve the mode and repaint everything
ThemeApplyEditor proto          ; Editor colours only - after the control is remade
ThemeApplyDwm proto             ; Title bar colour and Mica backdrop
ThemeResolve proto              ; Selected mode -> effective dark/light flag
ThemeReadSystem proto           ; Read the Windows app theme setting
ThemeEnsureSbBrush proto        ; Status bar brush for the current mode
ThemeSetMode proto :DWORD       ; THEME_MODE_SYSTEM / _LIGHT / _DARK
ThemeOnSettingChange proto      ; WM_SETTINGCHANGE arrived
ThemeUpdateMenu proto           ; Put the bullet next to the mode in force
ThemeGetDpi proto               ; DPI of the monitor the main window is on
ThemeInitFont proto             ; First editor font, before the window exists
ThemeSyncFont proto             ; Rebuild the font if the window DPI moved
CreateEditorFont proto :DWORD   ; Build hFont for a given DPI
ThemeOnDpiChanged proto :DWORD, :DWORD  ; wParam, lParam of WM_DPICHANGED
ThemeSetStatusText proto :DWORD ; Wide string for the status bar
ThemeDrawStatusBar proto :DWORD ; DRAWITEMSTRUCT* from WM_DRAWITEM
ThemeCleanup proto              ; Release module resources, from WM_DESTROY

;-----------------------------------------------------------------------------
; System tray (tray.asm)
;-----------------------------------------------------------------------------
TrayAdd proto                   ; Show the tray icon and hide the window
TrayRemove proto                ; Remove the icon and bring the window back
TrayOnSysCommand proto :DWORD   ; wParam; EAX = 1 when the message was consumed
TrayOnMessage proto :DWORD      ; lParam of WM_TRAY
TrayCleanup proto               ; Remove a leftover icon, from WM_DESTROY
ApplyMica proto                              ; Enable Mica backdrop if available

;-----------------------------------------------------------------------------
; File Operations (file.asm)
;-----------------------------------------------------------------------------
FileNew proto           ; Create new document (Ctrl+N)
FileOpen proto          ; Open file dialog (Ctrl+O)
FileSave proto          ; Save current file (Ctrl+S)
FileSaveAs proto        ; Save As dialog (Ctrl+Shift+S)
FilePrint proto         ; Print document (Ctrl+P)

;-----------------------------------------------------------------------------
; Edit Operations (edit.asm)
;-----------------------------------------------------------------------------
EditSelectAll proto     ; Select all text (Ctrl+A)
EditWordWrap proto      ; Toggle word wrap
EditFind proto          ; Open Find dialog (Ctrl+F)
EditFindNext proto      ; Find next occurrence (F3)
EditFindPrev proto      ; Find previous occurrence (Shift+F3)
EditReplace proto       ; Open Replace dialog (Ctrl+H)
EditReplaceOne proto    ; Replace single occurrence
EditReplaceAll proto    ; Replace all occurrences
InitFindReplace proto   ; Initialize FINDREPLACE structure

;-----------------------------------------------------------------------------
; UI Update Functions (edit.asm)
;-----------------------------------------------------------------------------
UpdateStatusBar proto   ; Update status bar with line/col/word/char counts
UpdateMenuState proto   ; Enable/disable menu items based on editor state
UpdateWindowTitle proto ; Update window title with filename and modified indicator
ViewStatusBar proto     ; Toggle status bar visibility
ShowAbout proto         ; Display About dialog
