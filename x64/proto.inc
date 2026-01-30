;=============================================================================
; NOTEPAD x64 - Function Prototypes (proto.inc)
;=============================================================================
; This file declares function prototypes for the 64-bit Notepad application.
;
; KEY DIFFERENCE FROM x86:
;   In x64 MASM, PROTO declarations don't specify parameters because the
;   Microsoft x64 calling convention passes first 4 args in registers
;   (RCX, RDX, R8, R9), not on the stack like stdcall.
;
; Architecture: x86-64 (AMD64)
; Calling Convention: Microsoft x64 ABI (fastcall variant)
;=============================================================================

;-----------------------------------------------------------------------------
; Application Entry Points and Window Procedure
;-----------------------------------------------------------------------------
WinMain PROTO           ; Application main function
WndProc PROTO           ; Window procedure callback

;-----------------------------------------------------------------------------
; File Operations (file.asm)
;-----------------------------------------------------------------------------
FileNew PROTO           ; Create new document (Ctrl+N)
FileOpen PROTO          ; Open file dialog (Ctrl+O)
FileSave PROTO          ; Save current file (Ctrl+S)
FileSaveAs PROTO        ; Save As dialog (Ctrl+Shift+S)
FilePrint PROTO         ; Print document (Ctrl+P)

;-----------------------------------------------------------------------------
; Edit Operations (edit.asm)
;-----------------------------------------------------------------------------
EditSelectAll PROTO     ; Select all text (Ctrl+A)
EditWordWrap PROTO      ; Toggle word wrap (recreates RichEdit control)
EditFind PROTO          ; Open Find dialog (Ctrl+F)
EditFindNext PROTO      ; Find next occurrence (F3)
EditFindPrev PROTO      ; Find previous occurrence (Shift+F3)
EditReplace PROTO       ; Open Replace dialog (Ctrl+H)
EditReplaceOne PROTO    ; Replace single occurrence
EditReplaceAll PROTO    ; Replace all occurrences
InitFindReplace PROTO   ; Initialize FINDREPLACE structure

;-----------------------------------------------------------------------------
; UI Update Functions (edit.asm)
;-----------------------------------------------------------------------------
UpdateStatusBar PROTO   ; Update status bar with line/col/word/char counts
UpdateMenuState PROTO   ; Enable/disable menu items based on editor state
UpdateWindowTitle PROTO ; Update window title with filename and modified indicator
ViewStatusBar PROTO     ; Toggle status bar visibility
ShowAbout PROTO         ; Display About dialog
