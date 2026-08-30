;=============================================================================
; NOTEPAD x64 - Edit Module
;=============================================================================
; This module contains edit-related functions for the 64-bit version.
; See x86\edit.asm for detailed algorithm comments - this file focuses on
; x64-specific calling convention differences.
;
; MICROSOFT x64 CALLING CONVENTION SUMMARY:
;   - Parameters 1-4: RCX, RDX, R8, R9
;   - Parameters 5+: Stack (after 32-byte shadow space)
;   - Return value: RAX
;   - Volatile (caller-saved): RAX, RCX, RDX, R8-R11, XMM0-XMM5
;   - Non-volatile (callee-saved): RBX, RBP, RDI, RSI, RSP, R12-R15
;   - Must align stack to 16 bytes before CALL
;   - Must reserve 32-byte "shadow space" for callee to save RCX,RDX,R8,R9
;
; Architecture: x86-64 (AMD64)
;=============================================================================

INCLUDE data.inc                ; Data definitions
INCLUDE proto.inc               ; Function prototypes

.CODE                           ; Begin code section

;-----------------------------------------------------------------------------
; EditSelectAll - Select All Text (Ctrl+A)
; Demonstrates basic x64 function structure
;-----------------------------------------------------------------------------
EditSelectAll PROC
    ; x64 function prologue
    push rbp                    ; Save caller's base pointer
    mov rbp, rsp                ; Establish frame pointer
    and rsp, -16                ; Align to 16 bytes
    sub rsp, 20h                ; Reserve 32 bytes shadow space

    ; SetFocus(hEdit) - single parameter in RCX
    mov rcx, hEdit              ; RCX = window handle (64-bit)
    call SetFocus

    ; SendMessage(hEdit, EM_SETSEL, 0, -1)
    ; Select from position 0 to end (-1 = entire text)
    mov rcx, hEdit              ; RCX = hWnd
    mov edx, EM_SETSEL          ; RDX = Msg (32-bit, zero-extended)
    xor r8d, r8d                ; R8 = wParam = 0 (start position)
    mov r9, -1                  ; R9 = lParam = -1 (end position = all)
    call SendMessage

    ; x64 epilogue
    mov rsp, rbp
    pop rbp
    ret
EditSelectAll ENDP

;-----------------------------------------------------------------------------
; EditWordWrap - Toggle Word Wrap
; RichEdit doesn't support dynamic word wrap toggle, so we must:
; 1. Save current text and formatting
; 2. Destroy the old control
; 3. Create new control with/without horizontal scroll
; 4. Restore text and formatting
;-----------------------------------------------------------------------------
EditWordWrap PROC
    LOCAL style:DWORD           ; Window style for new RichEdit
    LOCAL txt:QWORD             ; 64-bit pointer to text buffer
    LOCAL len:DWORD             ; Text length in characters
    LOCAL charCount:DWORD       ; Character count + null terminator
    LOCAL hHeap:QWORD           ; 64-bit process heap handle
    LOCAL byteCount:DWORD       ; Buffer size in bytes
    LOCAL wrap:DWORD            ; New word wrap state
    LOCAL modified:DWORD        ; Document modified flag (to restore)
    LOCAL cf:CHARFORMAT2        ; Character formatting (to restore)

    ; x64 prologue
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 300h

    ; Save modified state (we'll restore it after recreating control)
    mov rcx, hEdit
    mov edx, EM_GETMODIFY
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov modified, eax

    mov rcx, hEdit
    mov edx, WM_GETTEXTLENGTH
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov len, eax
    inc eax
    mov charCount, eax
    shl eax, 1
    mov byteCount, eax

    call GetProcessHeap
    mov hHeap, rax
    mov rcx, rax
    mov edx, HEAP_ZERO_MEMORY
    mov r8d, byteCount
    call HeapAlloc
    test rax, rax
    jz EditWordWrap_OutOfMemory
    mov txt, rax

    mov cf.cbSize, sizeof CHARFORMAT2
    mov cf.dwMask, CFM_FACE or CFM_SIZE or CFM_CHARSET or CFM_BOLD or CFM_ITALIC or CFM_UNDERLINE or CFM_STRIKEOUT
    mov rcx, hEdit
    mov edx, EM_GETCHARFORMAT
    mov r8d, SCF_SELECTION
    lea r9, cf
    call SendMessage

    mov rcx, hEdit
    mov edx, WM_GETTEXT
    mov r8d, charCount
    mov r9, txt
    call SendMessage

    mov rcx, hEdit
    call DestroyWindow

    mov eax, WordWrap
    xor eax, 1
    mov WordWrap, eax
    mov wrap, eax

    mov rcx, hWnd
    call GetMenu
    mov hMenu, rax

    cmp wrap, 0
    jne @@SetChecked
    mov rcx, hMenu
    mov edx, IDM_FORMATWORDWRAP
    mov r8d, MF_BYCOMMAND or MF_UNCHECKED
    call CheckMenuItem
    jmp @@DrawMenu
@@SetChecked:
    mov rcx, hMenu
    mov edx, IDM_FORMATWORDWRAP
    mov r8d, MF_BYCOMMAND or MF_CHECKED
    call CheckMenuItem
@@DrawMenu:
    mov rcx, hWnd
    call DrawMenuBar

    mov style, WS_CHILD or WS_VISIBLE or WS_VSCROLL or ES_MULTILINE or ES_AUTOVSCROLL or ES_NOHIDESEL
    cmp wrap, 0
    jne CreateEdit
    or style, WS_HSCROLL or ES_AUTOHSCROLL

CreateEdit:
    mov ecx, WS_EX_CLIENTEDGE
    lea rdx, RichEditClassName
    xor r8d, r8d
    mov r9d, style
    mov DWORD PTR [rsp+20h], 0
    mov DWORD PTR [rsp+28h], 0
    mov eax, winWidth
    mov DWORD PTR [rsp+30h], eax
    mov eax, winHeight
    mov DWORD PTR [rsp+38h], eax
    mov rax, hWnd
    mov QWORD PTR [rsp+40h], rax
    mov QWORD PTR [rsp+48h], IDC_EDITTEXT
    mov rax, hInstance
    mov QWORD PTR [rsp+50h], rax
    mov QWORD PTR [rsp+58h], NULL
    call CreateWindowEx
    mov hEdit, rax

    mov rcx, hEdit
    mov edx, WM_SETFONT
    mov r8, hFont
    mov r9d, TRUE
    call SendMessage

    mov rcx, hEdit
    mov edx, EM_SETEVENTMASK
    xor r8d, r8d
    mov r9d, ENM_CHANGE
    call SendMessage
    mov rcx, hEdit
    mov edx, EM_SETCHARFORMAT
    mov r8d, SCF_ALL
    lea r9, cf
    call SendMessage

    mov rcx, hEdit
    mov edx, WM_SETTEXT
    xor r8d, r8d
    mov r9, txt
    call SendMessage

    ; The control above is a brand new window with default colours, so the
    ; theme has to be laid on again - otherwise toggling word wrap drops the
    ; editor back to white while the rest of the frame stays dark.
    call ThemeApplyEditor

    mov rcx, hEdit
    mov edx, EM_SETMODIFY
    mov r8d, modified
    xor r9d, r9d
    call SendMessage
    mov rcx, hEdit
    call SetFocus

    mov rcx, hHeap
    xor edx, edx
    mov r8, txt
    call HeapFree

    mov rsp, rbp
    pop rbp
    ret

EditWordWrap_OutOfMemory:
    mov rcx, hWnd
    lea rdx, OutOfMemoryText
    lea r8, OutOfMemoryTitle
    mov r9d, MB_OK or MB_ICONERROR
    call MessageBox
    mov rsp, rbp
    pop rbp
    ret
EditWordWrap ENDP

;-----------------------------------------------------------------------------
; InitFindReplace - Initialize FINDREPLACE Structure
; Called before showing Find or Replace dialog
;-----------------------------------------------------------------------------
InitFindReplace PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 20h                ; 32 bytes shadow space

    ; Zero out and initialize the FINDREPLACE structure
    lea rcx, FindReplaceStruct
    mov edx, sizeof FINDREPLACE
    call RtlZeroMemory

    ; Set structure fields
    mov FindReplaceStruct.lStructSize, sizeof FINDREPLACE
    mov rax, hWnd
    mov FindReplaceStruct.hwndOwner, rax  ; 64-bit window handle
    mov FindReplaceStruct.hInstance, NULL
    mov FindReplaceStruct.Flags, FR_DOWN  ; Default: search forward
    lea rax, FindBuffer
    mov FindReplaceStruct.lpstrFindWhat, rax      ; 64-bit pointer
    lea rax, ReplaceBuffer
    mov FindReplaceStruct.lpstrReplaceWith, rax   ; 64-bit pointer
    mov FindReplaceStruct.wFindWhatLen, 255       ; Buffer size in chars
    mov FindReplaceStruct.wReplaceWithLen, 255

    mov rsp, rbp
    pop rbp
    ret
InitFindReplace ENDP

;-----------------------------------------------------------------------------
; EditFind - Show Find Dialog (Ctrl+F)
; Creates a modeless Find dialog
;-----------------------------------------------------------------------------
EditFind PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 20h

    ; If dialog already open, just bring it to front
    mov rax, hFindReplaceDlg    ; 64-bit handle
    test rax, rax
    jz @@CreateDialog           ; NULL = not open
    mov rcx, hFindReplaceDlg
    call SetFocus               ; Bring to front
    jmp @@Exit

@@CreateDialog:
    call InitFindReplace        ; Initialize FINDREPLACE structure
    lea rcx, FindReplaceStruct  ; RCX = pointer to structure
    call FindText               ; Show modeless Find dialog
    mov hFindReplaceDlg, rax    ; Store 64-bit dialog handle

@@Exit:
    mov rsp, rbp
    pop rbp
    ret
EditFind ENDP

;-----------------------------------------------------------------------------
; EditReplace - Show Replace Dialog (Ctrl+H)
; Creates a modeless Replace dialog
;-----------------------------------------------------------------------------
EditReplace PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 20h

    ; If dialog already open, just bring it to front
    mov rax, hFindReplaceDlg
    test rax, rax
    jz @@CreateDialog
    mov rcx, hFindReplaceDlg
    call SetFocus
    jmp @@Exit

@@CreateDialog:
    call InitFindReplace        ; Initialize FINDREPLACE structure
    lea rcx, FindReplaceStruct
    call ReplaceText            ; Show modeless Replace dialog
    mov hFindReplaceDlg, rax    ; Store 64-bit dialog handle

@@Exit:
    mov rsp, rbp
    pop rbp
    ret
EditReplace ENDP

;-----------------------------------------------------------------------------
; EditFindNext - Find Next Occurrence (F3)
; Searches forward or backward based on FR_DOWN flag
; Wraps around if not found
;-----------------------------------------------------------------------------
EditFindNext PROC
    LOCAL ft:FINDTEXTEX         ; Find text structure
    LOCAL flags:DWORD           ; Search flags
    LOCAL textLen:DWORD         ; Text length (unused)

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 100h

    ; Check if search buffer is empty
    lea rax, FindBuffer
    mov ax, [rax]               ; Load first WCHAR
    test ax, ax
    jz EditFindNext_Exit        ; Nothing to search for

    ; Initialize FINDTEXTEX structure
    lea rcx, ft
    mov edx, sizeof FINDTEXTEX
    call RtlZeroMemory

    ; Build search flags from FINDREPLACE flags
    mov eax, FindReplaceStruct.Flags
    mov flags, 0
    test eax, FR_DOWN           ; Search forward?
    jz CheckUp
    or flags, FR_DOWN
CheckUp:
    test eax, FR_MATCHCASE
    jz CheckWhole
    or flags, FR_MATCHCASE
CheckWhole:
    test eax, FR_WHOLEWORD
    jz SetupRange
    or flags, FR_WHOLEWORD

SetupRange:
    mov ecx, flags
    test ecx, FR_DOWN
    jz SearchUp

    mov rcx, hEdit
    mov edx, EM_GETSEL
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    shr eax, 16
    mov ft.chrg.cpMin, eax
    mov ft.chrg.cpMax, -1
    jmp DoSearch

SearchUp:
    mov rcx, hEdit
    mov edx, EM_GETSEL
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    and eax, 0FFFFh
    mov ft.chrg.cpMin, eax
    mov ft.chrg.cpMax, 0

DoSearch:
    lea rax, FindBuffer
    mov ft.lpstrText, rax

    mov rcx, hEdit
    mov edx, EM_FINDTEXTEX
    mov r8d, flags
    lea r9, ft
    call SendMessage
    cmp eax, -1
    je NotFound

    mov rcx, hEdit
    mov edx, EM_EXSETSEL
    xor r8d, r8d
    lea r9, ft.chrgText
    call SendMessage
    mov rcx, hEdit
    mov edx, EM_SCROLLCARET
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    jmp EditFindNext_Exit

NotFound:
    mov ecx, flags
    test ecx, FR_DOWN
    jz WrapUp

    mov ft.chrg.cpMin, 0
    mov rcx, hEdit
    mov edx, WM_GETTEXTLENGTH
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov ft.chrg.cpMax, eax

    lea rax, FindBuffer
    mov ft.lpstrText, rax

    mov rcx, hEdit
    mov edx, EM_FINDTEXTEX
    mov r8d, flags
    lea r9, ft
    call SendMessage
    cmp eax, -1
    je ShowNotFound

    mov rcx, hEdit
    mov edx, EM_EXSETSEL
    xor r8d, r8d
    lea r9, ft.chrgText
    call SendMessage
    mov rcx, hEdit
    mov edx, EM_SCROLLCARET
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    jmp EditFindNext_Exit

WrapUp:
    mov rcx, hEdit
    mov edx, WM_GETTEXTLENGTH
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov ft.chrg.cpMin, eax
    mov ft.chrg.cpMax, 0

    lea rax, FindBuffer
    mov ft.lpstrText, rax

    mov rcx, hEdit
    mov edx, EM_FINDTEXTEX
    mov r8d, flags
    lea r9, ft
    call SendMessage
    cmp eax, -1
    je ShowNotFound

    mov rcx, hEdit
    mov edx, EM_EXSETSEL
    xor r8d, r8d
    lea r9, ft.chrgText
    call SendMessage
    mov rcx, hEdit
    mov edx, EM_SCROLLCARET
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    jmp EditFindNext_Exit

ShowNotFound:
    xor ecx, ecx
    call MessageBeep

EditFindNext_Exit:
    mov rsp, rbp
    pop rbp
    ret
EditFindNext ENDP

;-----------------------------------------------------------------------------
; EditFindPrev - Find Previous Occurrence (Shift+F3)
; Temporarily clears FR_DOWN flag and calls EditFindNext
;-----------------------------------------------------------------------------
EditFindPrev PROC
    LOCAL oldFlags:DWORD        ; Save original flags

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 20h

    ; Save current flags and clear FR_DOWN (search backward)
    mov eax, FindReplaceStruct.Flags
    mov oldFlags, eax
    and FindReplaceStruct.Flags, not FR_DOWN  ; Clear FR_DOWN bit

    call EditFindNext           ; Use FindNext logic (now searches up)

    ; Restore original flags
    mov eax, oldFlags
    mov FindReplaceStruct.Flags, eax

    mov rsp, rbp
    pop rbp
    ret
EditFindPrev ENDP

;-----------------------------------------------------------------------------
; EditReplaceOne - Replace Single Occurrence
; If current selection matches search text, replace it
; Then find next occurrence
;-----------------------------------------------------------------------------
EditReplaceOne PROC
    LOCAL cr:CHARRANGE          ; Current selection range
    LOCAL ft:FINDTEXTEX         ; Find text structure
    LOCAL flags:DWORD           ; Search flags

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 100h

    ; Get current selection
    mov rcx, hEdit
    mov edx, EM_EXGETSEL
    xor r8d, r8d
    lea r9, cr
    call SendMessage

    ; Check if there's a selection
    mov eax, cr.cpMax
    sub eax, cr.cpMin           ; Selection length
    test eax, eax
    jz JustFind                 ; No selection, just find

    lea rcx, ft
    mov edx, sizeof FINDTEXTEX
    call RtlZeroMemory

    mov eax, cr.cpMin
    mov ft.chrg.cpMin, eax
    mov ft.chrg.cpMax, -1

    lea rax, FindBuffer
    mov ft.lpstrText, rax

    mov eax, FindReplaceStruct.Flags
    mov flags, FR_DOWN
    test eax, FR_MATCHCASE
    jz CheckWholeWord
    or flags, FR_MATCHCASE
CheckWholeWord:
    test eax, FR_WHOLEWORD
    jz DoFind
    or flags, FR_WHOLEWORD

DoFind:
    mov rcx, hEdit
    mov edx, EM_FINDTEXTEX
    mov r8d, flags
    lea r9, ft
    call SendMessage

    cmp eax, -1
    je JustFind

    mov eax, ft.chrgText.cpMin
    cmp eax, cr.cpMin
    jne JustFind
    mov eax, ft.chrgText.cpMax
    cmp eax, cr.cpMax
    jne JustFind

    mov rcx, hEdit
    mov edx, EM_REPLACESEL
    mov r8d, TRUE
    lea r9, ReplaceBuffer
    call SendMessage

JustFind:
    call EditFindNext

    mov rsp, rbp
    pop rbp
    ret
EditReplaceOne ENDP

;-----------------------------------------------------------------------------
; EditReplaceAll - Replace All Occurrences
; Returns count of replacements made in EAX
;-----------------------------------------------------------------------------
EditReplaceAll PROC
    LOCAL count:DWORD           ; Replacement counter
    LOCAL cr:CHARRANGE          ; Current position
    LOCAL ft:FINDTEXTEX         ; Find text structure
    LOCAL flags:DWORD           ; Search flags

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 100h

    mov count, 0                ; Initialize counter

    ; Move cursor to beginning
    mov rcx, hEdit
    mov edx, EM_SETSEL
    xor r8d, r8d                ; Start = 0
    xor r9d, r9d                ; End = 0
    call SendMessage

    ; Build search flags (always search forward for Replace All)
    mov eax, FindReplaceStruct.Flags
    mov flags, FR_DOWN          ; Always search forward
    test eax, FR_MATCHCASE
    jz CheckWholeWord
    or flags, FR_MATCHCASE
CheckWholeWord:
    test eax, FR_WHOLEWORD
    jz ReplaceLoop
    or flags, FR_WHOLEWORD

    ;-------------------------------------------------------------------------
    ; Main Replace Loop
    ; Find and replace each occurrence until no more found
    ;-------------------------------------------------------------------------
ReplaceLoop:
    mov rcx, hEdit
    mov edx, EM_EXGETSEL
    xor r8d, r8d
    lea r9, cr
    call SendMessage

    lea rcx, ft
    mov edx, sizeof FINDTEXTEX
    call RtlZeroMemory
    mov eax, cr.cpMin
    mov ft.chrg.cpMin, eax
    mov ft.chrg.cpMax, -1
    lea rax, FindBuffer
    mov ft.lpstrText, rax

    mov rcx, hEdit
    mov edx, EM_FINDTEXTEX
    mov r8d, flags
    lea r9, ft
    call SendMessage
    cmp eax, -1
    je ReplaceAllDone

    mov rcx, hEdit
    mov edx, EM_EXSETSEL
    xor r8d, r8d
    lea r9, ft.chrgText
    call SendMessage
    mov rcx, hEdit
    mov edx, EM_REPLACESEL
    mov r8d, TRUE
    lea r9, ReplaceBuffer
    call SendMessage
    inc count

    jmp ReplaceLoop

ReplaceAllDone:
    mov eax, count
    mov rsp, rbp
    pop rbp
    ret
EditReplaceAll ENDP

;-----------------------------------------------------------------------------
; ViewStatusBar - Toggle Status Bar Visibility
; Hides or shows status bar and resizes edit control to fill space
;-----------------------------------------------------------------------------
ViewStatusBar PROC
    LOCAL rect:RECTSTRUCT       ; Client area rectangle
    LOCAL statusHeight:DWORD    ; Status bar height

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 80h

    ; Toggle status bar visibility state
    mov eax, StatusBarVisible
    xor eax, 1                  ; Toggle (0->1 or 1->0)
    mov StatusBarVisible, eax

    ; Get menu handle for check/uncheck
    mov rcx, hWnd
    call GetMenu
    mov hMenu, rax              ; 64-bit menu handle

    cmp StatusBarVisible, 0
    jne @@ShowStatusBar
    mov rcx, hMenu
    mov edx, IDM_VIEWSTATUSBAR
    mov r8d, MF_BYCOMMAND or MF_UNCHECKED
    call CheckMenuItem
    mov rcx, hStatusBar
    mov edx, SW_HIDE
    call ShowWindow
    mov statusHeight, 0
    jmp @@Resize
@@ShowStatusBar:
    mov rcx, hMenu
    mov edx, IDM_VIEWSTATUSBAR
    mov r8d, MF_BYCOMMAND or MF_CHECKED
    call CheckMenuItem
    mov rcx, hStatusBar
    mov edx, SW_SHOW
    call ShowWindow
    mov rcx, hStatusBar
    lea rdx, rect
    call GetClientRect
    mov eax, rect.bottom
    sub eax, rect.top
    mov statusHeight, eax
    call UpdateStatusBar

@@Resize:
    mov rcx, hWnd
    lea rdx, rect
    call GetClientRect
    mov eax, rect.right
    sub eax, rect.left
    mov winWidth, eax

    mov eax, rect.bottom
    sub eax, rect.top
    sub eax, statusHeight
    mov winHeight, eax

    mov rcx, hEdit
    xor edx, edx
    xor r8d, r8d
    mov r9d, winWidth
    mov eax, winHeight
    mov DWORD PTR [rsp+20h], eax
    mov DWORD PTR [rsp+28h], TRUE
    call MoveWindow

    mov rsp, rbp
    pop rbp
    ret
ViewStatusBar ENDP

;-----------------------------------------------------------------------------
; UIntToStr - Convert Unsigned Integer to Unicode String
; Converts a DWORD value to a Unicode decimal string
;
; Parameters (x64 calling convention):
;   RCX (value) = number to convert
;   RDX (pBuffer) = 64-bit pointer to output buffer
;
; Returns: RAX = pointer to buffer
;
; Algorithm:
;   1. Divide by 10 repeatedly, collecting remainders (digits)
;   2. Digits come out in reverse order, so we build string backwards
;   3. Copy to output buffer, converting each digit to Unicode
;-----------------------------------------------------------------------------
UIntToStr PROC uses rsi rdi value:DWORD, pBuffer:QWORD
    LOCAL temp[32]:BYTE         ; Temporary buffer for ASCII digits
    LOCAL count:DWORD           ; Digit count
    LOCAL pBufferLocal:QWORD    ; Preserve original buffer pointer

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 60h

    ; Save buffer pointer (RCX=value, RDX=pBuffer)
    mov pBufferLocal, rdx

    ; Point RSI to end of temp buffer
    lea rsi, temp
    add rsi, 31                 ; Point to last byte
    mov byte ptr [rsi], 0       ; Null terminator
    dec rsi                     ; Move back for digits

    ; Divide by 10 repeatedly
    mov eax, ecx                ; Get value to convert
    mov ecx, 10                 ; Divisor
    mov count, 0

ConvertLoop:
    xor edx, edx                ; Clear EDX for division
    div ecx                     ; EAX = quotient, EDX = remainder (0-9)
    add dl, '0'                 ; Convert to ASCII digit
    mov [rsi], dl               ; Store digit
    dec rsi                     ; Move pointer back
    inc count
    test eax, eax               ; More digits?
    jnz ConvertLoop             ; Continue if quotient != 0

    ; Copy ASCII digits to Unicode buffer
    inc rsi                     ; Point to first digit
    mov rdi, pBufferLocal       ; Get output buffer (64-bit pointer)

CopyLoop:
    mov al, [rsi]               ; Load ASCII character
    test al, al                 ; Null terminator?
    jz CopyDone
    movzx eax, al               ; Zero-extend to 32 bits
    mov [rdi], ax               ; Store as WCHAR (16-bit)
    add rdi, 2                  ; Move dest pointer (2 bytes per WCHAR)
    inc rsi                     ; Move source pointer
    jmp CopyLoop

CopyDone:
    mov word ptr [rdi], 0       ; Unicode null terminator
    mov rax, pBufferLocal       ; Return buffer pointer
    mov rsp, rbp
    pop rbp
    ret
UIntToStr ENDP

;-----------------------------------------------------------------------------
; UpdateStatusBar - Update Status Bar Text
; Shows: "Ln X, Col Y  |  N words  |  N chars  |  N lines"
;
; This function calculates cursor position, word count, character count,
; and line count, then builds a Unicode string for the status bar.
;-----------------------------------------------------------------------------
UpdateStatusBar PROC uses rsi
    LOCAL buffer[512]:WORD      ; Output buffer for status text
    LOCAL numBuf[32]:WORD       ; Temporary buffer for number conversion
    LOCAL lineNum:DWORD         ; Current line number (1-based)
    LOCAL colNum:DWORD          ; Current column (1-based)
    LOCAL charPos:DWORD         ; Cursor character position
    LOCAL textLen:DWORD         ; Total text length
    LOCAL charCount:DWORD       ; Character count (excluding CR)
    LOCAL wordCount:DWORD       ; Word count
    LOCAL lineCount:DWORD       ; Total line count
    LOCAL lineIndex:DWORD       ; Current line index (0-based)
    LOCAL lineStart:DWORD       ; Line start position
    LOCAL pDest:QWORD           ; 64-bit destination pointer
    LOCAL pSrc:QWORD            ; 64-bit source pointer
    LOCAL pText:QWORD           ; 64-bit text content pointer
    LOCAL hHeap:QWORD           ; 64-bit process heap handle
    LOCAL i:DWORD               ; Loop counter
    LOCAL inWord:DWORD          ; Inside word flag

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 600h

    ; Don't update if status bar is hidden
    cmp StatusBarVisible, 0
    je @@Exit

    mov rcx, hEdit
    mov edx, WM_GETTEXTLENGTH
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov textLen, eax

    mov rcx, hEdit
    mov edx, EM_GETLINECOUNT
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov lineCount, eax

    mov rcx, hEdit
    mov edx, EM_GETSEL
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    and eax, 0FFFFh
    mov charPos, eax

    mov rcx, hEdit
    mov edx, EM_LINEFROMCHAR
    mov r8d, charPos
    xor r9d, r9d
    call SendMessage
    mov lineIndex, eax
    inc eax
    mov lineNum, eax

    mov rcx, hEdit
    mov edx, EM_LINEINDEX
    mov r8d, lineIndex
    xor r9d, r9d
    call SendMessage
    mov lineStart, eax

    mov ecx, charPos
    sub ecx, lineStart
    inc ecx
    mov colNum, ecx

    mov charCount, 0
    mov wordCount, 0
    cmp textLen, 0
    je SkipCounting

    call GetProcessHeap
    mov hHeap, rax
    mov eax, textLen
    inc eax
    shl eax, 1
    mov r8d, eax
    mov rcx, hHeap
    mov edx, HEAP_ZERO_MEMORY
    call HeapAlloc
    test rax, rax
    jz SkipCounting
    mov pText, rax

    mov eax, textLen
    inc eax
    mov rcx, hEdit
    mov edx, WM_GETTEXT
    mov r8d, eax
    mov r9, pText
    call SendMessage

    mov inWord, 0
    mov i, 0
    mov rsi, pText

CountLoop:
    mov eax, i
    cmp eax, textLen
    jae DoneCount

    movzx ecx, word ptr [rsi]

    cmp ecx, 13
    je @@SkipCR
    inc charCount
@@SkipCR:

    cmp ecx, 32
    je @@IsSpace
    cmp ecx, 9
    je @@IsSpace
    cmp ecx, 13
    je @@IsSpace
    cmp ecx, 10
    je @@IsSpace
    jmp @@NotSpace

@@IsSpace:
    mov inWord, 0
    jmp @@NextChar

@@NotSpace:
    cmp inWord, 0
    jne @@NextChar
    inc wordCount
    mov inWord, 1

@@NextChar:
    add rsi, 2
    inc i
    jmp CountLoop

DoneCount:
    mov rcx, hHeap
    xor edx, edx
    mov r8, pText
    call HeapFree

SkipCounting:

    lea rax, buffer
    mov pDest, rax

    mov word ptr [rax], 'L'
    add rax, 2
    mov word ptr [rax], 'n'
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov pDest, rax

    mov ecx, lineNum
    lea rdx, numBuf
    call UIntToStr
    mov pSrc, rax
CopyLineNum:
    mov rcx, pSrc
    mov dx, [rcx]
    test dx, dx
    jz DoneLineNum
    mov rcx, pDest
    mov [rcx], dx
    add pDest, 2
    add pSrc, 2
    jmp CopyLineNum
DoneLineNum:

    mov rax, pDest
    mov word ptr [rax], ','
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], 'C'
    add rax, 2
    mov word ptr [rax], 'o'
    add rax, 2
    mov word ptr [rax], 'l'
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov pDest, rax

    mov ecx, colNum
    lea rdx, numBuf
    call UIntToStr
    mov pSrc, rax
CopyColNum:
    mov rcx, pSrc
    mov dx, [rcx]
    test dx, dx
    jz DoneColNum
    mov rcx, pDest
    mov [rcx], dx
    add pDest, 2
    add pSrc, 2
    jmp CopyColNum
DoneColNum:

    mov rax, pDest
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], '|'
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov pDest, rax

    mov ecx, wordCount
    lea rdx, numBuf
    call UIntToStr
    mov pSrc, rax
CopyWordCount:
    mov rcx, pSrc
    mov dx, [rcx]
    test dx, dx
    jz DoneWordCount
    mov rcx, pDest
    mov [rcx], dx
    add pDest, 2
    add pSrc, 2
    jmp CopyWordCount
DoneWordCount:

    mov rax, pDest
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], 'w'
    add rax, 2
    mov word ptr [rax], 'o'
    add rax, 2
    mov word ptr [rax], 'r'
    add rax, 2
    mov word ptr [rax], 'd'
    add rax, 2
    mov word ptr [rax], 's'
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], '|'
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov pDest, rax

    mov ecx, charCount
    lea rdx, numBuf
    call UIntToStr
    mov pSrc, rax
CopyCharCount:
    mov rcx, pSrc
    mov dx, [rcx]
    test dx, dx
    jz DoneCharCount
    mov rcx, pDest
    mov [rcx], dx
    add pDest, 2
    add pSrc, 2
    jmp CopyCharCount
DoneCharCount:

    mov rax, pDest
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], 'c'
    add rax, 2
    mov word ptr [rax], 'h'
    add rax, 2
    mov word ptr [rax], 'a'
    add rax, 2
    mov word ptr [rax], 'r'
    add rax, 2
    mov word ptr [rax], 's'
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], '|'
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], ' '
    add rax, 2
    mov pDest, rax

    mov ecx, lineCount
    lea rdx, numBuf
    call UIntToStr
    mov pSrc, rax
CopyLineCount:
    mov rcx, pSrc
    mov dx, [rcx]
    test dx, dx
    jz DoneLineCount
    mov rcx, pDest
    mov [rcx], dx
    add pDest, 2
    add pSrc, 2
    jmp CopyLineCount
DoneLineCount:

    mov rax, pDest
    mov word ptr [rax], ' '
    add rax, 2
    mov word ptr [rax], 'l'
    add rax, 2
    mov word ptr [rax], 'i'
    add rax, 2
    mov word ptr [rax], 'n'
    add rax, 2
    mov word ptr [rax], 'e'
    add rax, 2
    mov word ptr [rax], 's'
    add rax, 2
    mov word ptr [rax], 0

    ; Routed through the theme module: it copies the text somewhere that
    ; outlives this frame and decides whether the part is owner-drawn.
    lea rcx, buffer
    call ThemeSetStatusText

@@Exit:
    mov rsp, rbp
    pop rbp
    ret
UpdateStatusBar ENDP

;-----------------------------------------------------------------------------
; UpdateMenuState - Enable/Disable Menu Items Based on Editor State
; Enables/disables: Undo, Cut, Copy, Delete, Paste
;   - Undo: enabled if EM_CANUNDO returns true
;   - Cut/Copy/Delete: enabled if text is selected
;   - Paste: enabled if clipboard contains text
;-----------------------------------------------------------------------------
UpdateMenuState PROC
    LOCAL canUndo:DWORD         ; Undo available flag
    LOCAL hasSelection:DWORD    ; Text selected flag
    LOCAL selStart:DWORD        ; Selection start (also used for end calc)
    LOCAL selEnd:DWORD          ; Selection end (unused)

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 40h

    ; Get menu handle
    mov rcx, hWnd
    call GetMenu
    mov hMenu, rax              ; 64-bit menu handle

    ; Check if undo is available
    mov rcx, hEdit
    mov edx, EM_CANUNDO
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov canUndo, eax

    ; Check if text is selected (start != end)
    mov rcx, hEdit
    mov edx, EM_GETSEL
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov selStart, eax           ; LOWORD=start, HIWORD=end
    and eax, 0FFFFh             ; Get start position
    mov edx, selStart
    shr edx, 16                 ; Get end position
    cmp eax, edx                ; Compare start and end
    je NoSelection              ; Equal = no selection
    mov hasSelection, 1
    jmp CheckStates
NoSelection:
    mov hasSelection, 0

    ;-------------------------------------------------------------------------
    ; Enable/disable menu items based on state
    ;-------------------------------------------------------------------------
CheckStates:
    cmp canUndo, 0
    je @@DisableUndo
    mov rcx, hMenu
    mov edx, IDM_EDITUNDO
    mov r8d, MF_ENABLED
    call EnableMenuItem
    jmp @@CheckSel
@@DisableUndo:
    mov rcx, hMenu
    mov edx, IDM_EDITUNDO
    mov r8d, MF_GRAYED
    call EnableMenuItem

@@CheckSel:
    cmp hasSelection, 0
    je @@DisableSel
    mov rcx, hMenu
    mov edx, IDM_EDITCUT
    mov r8d, MF_ENABLED
    call EnableMenuItem
    mov rcx, hMenu
    mov edx, IDM_EDITCOPY
    mov r8d, MF_ENABLED
    call EnableMenuItem
    mov rcx, hMenu
    mov edx, IDM_EDITDELETE
    mov r8d, MF_ENABLED
    call EnableMenuItem
    jmp @@CheckPaste
@@DisableSel:
    mov rcx, hMenu
    mov edx, IDM_EDITCUT
    mov r8d, MF_GRAYED
    call EnableMenuItem
    mov rcx, hMenu
    mov edx, IDM_EDITCOPY
    mov r8d, MF_GRAYED
    call EnableMenuItem
    mov rcx, hMenu
    mov edx, IDM_EDITDELETE
    mov r8d, MF_GRAYED
    call EnableMenuItem

@@CheckPaste:
    mov ecx, CF_UNICODETEXT
    call IsClipboardFormatAvailable
    test eax, eax
    jz @@DisablePaste
    mov rcx, hMenu
    mov edx, IDM_EDITPASTE
    mov r8d, MF_ENABLED
    call EnableMenuItem
    jmp @@Done
@@DisablePaste:
    mov rcx, hMenu
    mov edx, IDM_EDITPASTE
    mov r8d, MF_GRAYED
    call EnableMenuItem

@@Done:
    ; Runs on WM_INITMENUPOPUP, so the Theme bullet is refreshed every time
    ; the View menu is opened - including after Windows changed underneath us.
    call ThemeUpdateMenu

    mov rsp, rbp
    pop rbp
    ret
UpdateMenuState ENDP

;-----------------------------------------------------------------------------
; UpdateWindowTitle - Update Window Title with Filename and Modified Indicator
; Shows: "filename - Notepad" or "*filename - Notepad" if modified
; Or: "Untitled - Notepad" or "*Untitled - Notepad" if no file
;-----------------------------------------------------------------------------
UpdateWindowTitle PROC
    LOCAL buffer[520]:WORD      ; Title buffer (Unicode)
    LOCAL isModified:DWORD      ; Document modified flag
    LOCAL pFileName:QWORD       ; 64-bit pointer to filename only

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 500h

    ; Check if document is modified
    mov rcx, hEdit
    mov edx, EM_GETMODIFY
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov isModified, eax

    ; Check if we have a filename
    mov ax, OpenFilename        ; Get first character
    test ax, ax
    jz UseUntitled              ; Empty = use "Untitled"

    ; Extract filename from full path
    lea rcx, OpenFilename
    call PathFindFileNameW      ; Returns 64-bit pointer to filename
    mov pFileName, rax

    ; Format title string based on modified state
    cmp isModified, 0
    je @@NotModified

    ; Modified: "*filename - Notepad"
    lea rcx, buffer
    lea rdx, TitleFormatModified  ; "*%s - Notepad"
    mov r8, pFileName           ; 64-bit pointer
    ; wsprintfW is variadic: home RCX/RDX/R8/R9 in shadow space
    mov QWORD PTR [rsp], rcx
    mov QWORD PTR [rsp+8], rdx
    mov QWORD PTR [rsp+10h], r8
    xor r9d, r9d
    mov QWORD PTR [rsp+18h], r9
    call wsprintf
    jmp @@SetTitle

@@NotModified:
    ; Not modified: "filename - Notepad"
    lea rcx, buffer
    lea rdx, TitleFormat        ; "%s - Notepad"
    mov r8, pFileName
    ; wsprintfW is variadic: home RCX/RDX/R8/R9 in shadow space
    mov QWORD PTR [rsp], rcx
    mov QWORD PTR [rsp+8], rdx
    mov QWORD PTR [rsp+10h], r8
    xor r9d, r9d
    mov QWORD PTR [rsp+18h], r9
    call wsprintf

@@SetTitle:
    mov rcx, hWnd
    lea rdx, buffer
    call SetWindowText
    jmp @@Exit

UseUntitled:
    ; No filename - use "Untitled" or "*Untitled"
    cmp isModified, 0
    je @@SetOriginal
    mov rcx, hWnd
    lea rdx, UntitledModified   ; "*Untitled - Notepad"
    call SetWindowText
    jmp @@Exit

@@SetOriginal:
    mov rcx, hWnd
    lea rdx, WindowTitle        ; "Untitled - Notepad"
    call SetWindowText

@@Exit:
    mov rsp, rbp
    pop rbp
    ret
UpdateWindowTitle ENDP

;-----------------------------------------------------------------------------
; ShowAbout - Display About Dialog
; Shows a simple MessageBox with application information
;-----------------------------------------------------------------------------
ShowAbout PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 20h                ; Shadow space for 4 parameters

    ; MessageBox(hWnd, lpText, lpCaption, uType)
    mov rcx, hWnd               ; RCX = parent window (64-bit)
    lea rdx, AboutText          ; RDX = message text
    lea r8, AboutTitle          ; R8 = title
    mov r9d, MB_OK or MB_ICONINFORMATION  ; R9 = style
    call MessageBox

    mov rsp, rbp
    pop rbp
    ret
ShowAbout ENDP

END
