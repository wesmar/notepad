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
