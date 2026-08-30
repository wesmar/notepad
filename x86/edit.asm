.386                                    ; Enable 80386 instruction set
.model flat, stdcall                    ; 32-bit flat memory, stdcall calling convention
option casemap:none                     ; Case-sensitive symbols

include data.inc                        ; Data definitions
include proto.inc                       ; Function prototypes

.code

EditSelectAll proc
    invoke SetFocus, hEdit              ; Ensure edit control has focus
    invoke SendMessage, hEdit, EM_SETSEL, 0, -1  ; Select from 0 to end (-1 = all)
    ret
EditSelectAll endp

EditWordWrap proc
    LOCAL style:DWORD                   ; Window style for new RichEdit
    LOCAL txt:DWORD                     ; Pointer to text buffer
    LOCAL len:DWORD                     ; Text length in characters
    LOCAL charCount:DWORD               ; Character count + null terminator
    LOCAL hHeap:DWORD                   ; Process heap handle
    LOCAL wrap:DWORD                    ; New word wrap state
    LOCAL modified:DWORD                ; Document modified flag
    LOCAL cf:CHARFORMAT2                ; Character formatting structure

    invoke SendMessage, hEdit, EM_GETMODIFY, 0, 0  ; Get modified state
    mov modified, eax                   ; Save it to restore later

    invoke SendMessage, hEdit, WM_GETTEXTLENGTH, 0, 0  ; Get text length
    mov len, eax                        ; Store length
    inc eax                             ; +1 for null terminator
    mov charCount, eax                  ; Store char count
    shl eax, 1                          ; *2 for Unicode (WCHAR = 2 bytes)

    invoke GetProcessHeap               ; Get process default heap
    mov hHeap, eax                      ; Store heap handle
    invoke HeapAlloc, hHeap, HEAP_ZERO_MEMORY, eax  ; Allocate text buffer
    test eax, eax                       ; Check allocation success
    jz EditWordWrap_OutOfMemory         ; Handle out of memory
    mov txt, eax                        ; Store buffer pointer

    mov cf.cbSize, sizeof CHARFORMAT2   ; Set structure size
    mov cf.dwMask, CFM_FACE or CFM_SIZE or CFM_CHARSET or CFM_BOLD or CFM_ITALIC or CFM_UNDERLINE or CFM_STRIKEOUT
    invoke SendMessage, hEdit, EM_GETCHARFORMAT, SCF_SELECTION, addr cf  ; Save formatting

    invoke SendMessage, hEdit, WM_GETTEXT, charCount, txt  ; Copy text to buffer

    invoke DestroyWindow, hEdit         ; Destroy old RichEdit (can't change wrap dynamically)

    mov eax, WordWrap                   ; Get current wrap state
    xor eax, 1                          ; Toggle (0->1 or 1->0)
    mov WordWrap, eax                   ; Store new state
    mov wrap, eax                       ; Local copy

    invoke GetMenu, hWnd                ; Get menu handle
    mov hMenu, eax                      ; Store it

    .if wrap == 0                       ; Word wrap OFF
        invoke CheckMenuItem, hMenu, IDM_FORMATWORDWRAP, MF_BYCOMMAND or MF_UNCHECKED  ; Uncheck menu
    .else                               ; Word wrap ON
        invoke CheckMenuItem, hMenu, IDM_FORMATWORDWRAP, MF_BYCOMMAND or MF_CHECKED    ; Check menu
    .endif
    invoke DrawMenuBar, hWnd            ; Refresh menu bar

    mov style, WS_CHILD or WS_VISIBLE or WS_VSCROLL or ES_MULTILINE or ES_AUTOVSCROLL or ES_NOHIDESEL
    mov eax, wrap                       ; Get wrap state
    test eax, eax                       ; Is wrap ON?
    jnz CreateEdit                      ; Yes, skip horizontal scroll
    or style, WS_HSCROLL or ES_AUTOHSCROLL  ; No, add horizontal scroll

CreateEdit:
    invoke CreateWindowEx, WS_EX_CLIENTEDGE, offset RichEditClassName, NULL, style, 0, 0, winWidth, winHeight, hWnd, IDC_EDITTEXT, hInstance, NULL
    mov hEdit, eax                      ; Store new edit control handle

    invoke SendMessage, hEdit, EM_SETEVENTMASK, 0, ENM_CHANGE  ; Request change notifications
    invoke SendMessage, hEdit, EM_SETCHARFORMAT, SCF_ALL, addr cf  ; Restore formatting

    invoke SendMessage, hEdit, WM_SETTEXT, 0, txt  ; Restore text content

    ; The control above is a brand new window with default colours, so the
    ; theme has to be laid on again - otherwise toggling word wrap drops the
    ; editor back to white while the rest of the frame stays dark.
    invoke ThemeApplyEditor

    invoke SendMessage, hEdit, EM_SETMODIFY, modified, 0  ; Restore modified flag
    invoke SetFocus, hEdit              ; Set focus to editor

    invoke HeapFree, hHeap, 0, txt      ; Free temporary buffer
    ret

EditWordWrap_OutOfMemory:
    invoke MessageBox, hWnd, offset OutOfMemoryText, offset OutOfMemoryTitle, MB_OK or MB_ICONERROR
    ret
EditWordWrap endp

InitFindReplace proc
    invoke RtlZeroMemory, addr FindReplaceStruct, sizeof FINDREPLACE  ; Zero structure
    mov FindReplaceStruct.lStructSize, sizeof FINDREPLACE  ; Set structure size
    mov eax, hWnd                       ; Get main window handle
    mov FindReplaceStruct.hwndOwner, eax  ; Set owner window
    mov FindReplaceStruct.hInstance, NULL  ; No dialog template
    mov FindReplaceStruct.Flags, FR_DOWN  ; Search direction: forward
    mov FindReplaceStruct.lpstrFindWhat, offset FindBuffer  ; Search text buffer
    mov FindReplaceStruct.lpstrReplaceWith, offset ReplaceBuffer  ; Replace text buffer
    mov FindReplaceStruct.wFindWhatLen, 255  ; Buffer size in WCHARs
    mov FindReplaceStruct.wReplaceWithLen, 255  ; Buffer size in WCHARs
    ret
InitFindReplace endp

EditFind proc
    .if hFindReplaceDlg != 0            ; Dialog already open?
        invoke SetFocus, hFindReplaceDlg  ; Just bring to front
        ret
    .endif
    invoke InitFindReplace              ; Initialize FINDREPLACE structure
    invoke FindText, addr FindReplaceStruct  ; Show Find dialog (modeless)
    mov hFindReplaceDlg, eax            ; Store dialog handle
    ret
EditFind endp

EditReplace proc
    .if hFindReplaceDlg != 0            ; Dialog already open?
        invoke SetFocus, hFindReplaceDlg  ; Just bring to front
        ret
    .endif
    invoke InitFindReplace              ; Initialize FINDREPLACE structure
    invoke ReplaceText, addr FindReplaceStruct  ; Show Replace dialog (modeless)
    mov hFindReplaceDlg, eax            ; Store dialog handle
    ret
EditReplace endp

EditFindNext proc
    LOCAL ft:FINDTEXTEX                 ; Find text structure for EM_FINDTEXTEX
    LOCAL flags:DWORD                   ; Search flags
    LOCAL textLen:DWORD                 ; Text length (unused)
    LOCAL cr:CHARRANGE                  ; Current selection range

    mov eax, offset FindBuffer          ; Get search buffer pointer
    mov ax, [eax]                       ; Load first character (WCHAR)
    test ax, ax                         ; Empty string?
    jz EditFindNext_Exit                ; Nothing to search for

    invoke RtlZeroMemory, addr ft, sizeof FINDTEXTEX  ; Zero structure

    mov eax, FindReplaceStruct.Flags    ; Get current flags
    mov flags, 0                        ; Start with empty flags
    test eax, FR_DOWN                   ; Search forward?
    jz CheckUp                          ; No, search backward
    or flags, FR_DOWN                   ; Yes, set forward flag
CheckUp:
    test eax, FR_MATCHCASE              ; Case sensitive?
    jz CheckWhole                       ; No
    or flags, FR_MATCHCASE              ; Yes, set flag
CheckWhole:
    test eax, FR_WHOLEWORD              ; Whole words only?
    jz SetupRange                       ; No
    or flags, FR_WHOLEWORD              ; Yes, set flag

SetupRange:
    mov ecx, flags                      ; Get flags
    test ecx, FR_DOWN                   ; Search forward?
    jz SearchUp                         ; No, set up backward search

    invoke SendMessage, hEdit, EM_EXGETSEL, 0, addr cr  ; Get current selection
    mov eax, cr.cpMax                   ; Selection end
    mov ft.chrg.cpMin, eax              ; Start searching from selection end
    mov ft.chrg.cpMax, -1               ; -1 = search to end of text
    jmp DoSearch

SearchUp:
    invoke SendMessage, hEdit, EM_EXGETSEL, 0, addr cr  ; Get current selection
    mov eax, cr.cpMin                   ; Selection start
    mov ft.chrg.cpMin, eax              ; Start searching from selection start
    mov ft.chrg.cpMax, 0                ; Search to beginning

DoSearch:
    mov eax, offset FindBuffer          ; Get search text pointer
    mov ft.lpstrText, eax               ; Set in structure

    invoke SendMessage, hEdit, EM_FINDTEXTEX, flags, addr ft  ; Perform search
    cmp eax, -1                         ; Not found?
    je NotFound                         ; Handle not found

    invoke SendMessage, hEdit, EM_EXSETSEL, 0, addr ft.chrgText  ; Select found text
    invoke SendMessage, hEdit, EM_SCROLLCARET, 0, 0  ; Scroll to make visible
    jmp EditFindNext_Exit

NotFound:
    mov ecx, flags                      ; Get flags
    test ecx, FR_DOWN                   ; Search forward?
    jz WrapUp                           ; No, wrap up

    mov ft.chrg.cpMin, 0                ; Wrap: start from beginning
    invoke SendMessage, hEdit, WM_GETTEXTLENGTH, 0, 0  ; Get text length
    mov ft.chrg.cpMax, eax              ; Search to end

    mov eax, offset FindBuffer          ; Get search text
    mov ft.lpstrText, eax               ; Set in structure

    invoke SendMessage, hEdit, EM_FINDTEXTEX, flags, addr ft  ; Search again
    cmp eax, -1                         ; Still not found?
    je ShowNotFound                     ; Show not found

    invoke SendMessage, hEdit, EM_EXSETSEL, 0, addr ft.chrgText  ; Select found text
    invoke SendMessage, hEdit, EM_SCROLLCARET, 0, 0  ; Scroll to visible
    jmp EditFindNext_Exit

WrapUp:
    invoke SendMessage, hEdit, WM_GETTEXTLENGTH, 0, 0  ; Get text length
    mov ft.chrg.cpMin, eax              ; Wrap: start from end
    mov ft.chrg.cpMax, 0                ; Search to beginning

    mov eax, offset FindBuffer          ; Get search text
    mov ft.lpstrText, eax               ; Set in structure

    invoke SendMessage, hEdit, EM_FINDTEXTEX, flags, addr ft  ; Search again
    cmp eax, -1                         ; Still not found?
    je ShowNotFound                     ; Show not found

    invoke SendMessage, hEdit, EM_EXSETSEL, 0, addr ft.chrgText  ; Select found text
    invoke SendMessage, hEdit, EM_SCROLLCARET, 0, 0  ; Scroll to visible
    jmp EditFindNext_Exit

ShowNotFound:
    invoke MessageBeep, 0               ; Beep to indicate not found

EditFindNext_Exit:
    ret
EditFindNext endp

EditFindPrev proc
    LOCAL oldFlags:DWORD                ; Original flags

    mov eax, FindReplaceStruct.Flags    ; Get current flags
    mov oldFlags, eax                   ; Save them
    and FindReplaceStruct.Flags, not FR_DOWN  ; Remove FR_DOWN (search up)

    invoke EditFindNext                 ; Use FindNext logic

    mov eax, oldFlags                   ; Get saved flags
    mov FindReplaceStruct.Flags, eax    ; Restore original flags
    ret
EditFindPrev endp

EditReplaceOne proc
    LOCAL cr:CHARRANGE                  ; Current selection range
    LOCAL ft:FINDTEXTEX                 ; Find text structure
    LOCAL flags:DWORD                   ; Search flags

    invoke SendMessage, hEdit, EM_EXGETSEL, 0, addr cr  ; Get current selection

    mov eax, cr.cpMax                   ; Get selection end
    sub eax, cr.cpMin                   ; Calculate length
    test eax, eax                       ; Any selection?
    jz JustFind                         ; No, just find next

    invoke RtlZeroMemory, addr ft, sizeof FINDTEXTEX  ; Zero structure

    mov eax, cr.cpMin                   ; Get selection start
    mov ft.chrg.cpMin, eax              ; Set search start
    mov ft.chrg.cpMax, -1               ; Search to end

    mov eax, offset FindBuffer          ; Get search text
    mov ft.lpstrText, eax               ; Set in structure

    mov eax, FindReplaceStruct.Flags    ; Get current flags
    mov flags, FR_DOWN                  ; Always search forward
    test eax, FR_MATCHCASE              ; Case sensitive?
    jz CheckWholeWord                   ; No
    or flags, FR_MATCHCASE              ; Yes, set flag
CheckWholeWord:
    test eax, FR_WHOLEWORD              ; Whole words?
    jz DoFind                           ; No
    or flags, FR_WHOLEWORD              ; Yes, set flag

DoFind:
    invoke SendMessage, hEdit, EM_FINDTEXTEX, flags, addr ft  ; Search

    cmp eax, -1                         ; Not found?
    je JustFind                         ; Just find next

    mov eax, ft.chrgText.cpMin          ; Get found start
    cmp eax, cr.cpMin                   ; Matches selection start?
    jne JustFind                        ; No, just find
    mov eax, ft.chrgText.cpMax          ; Get found end
    cmp eax, cr.cpMax                   ; Matches selection end?
    jne JustFind                        ; No, just find

    invoke SendMessage, hEdit, EM_REPLACESEL, TRUE, addr ReplaceBuffer  ; Replace selection

JustFind:
    invoke EditFindNext                 ; Find next occurrence
    ret
EditReplaceOne endp

EditReplaceAll proc
    LOCAL count:DWORD                   ; Replacement count
    LOCAL cr:CHARRANGE                  ; Current position
    LOCAL ft:FINDTEXTEX                 ; Find text structure
    LOCAL flags:DWORD                   ; Search flags

    mov count, 0                        ; Initialize counter

    invoke SendMessage, hEdit, EM_SETSEL, 0, 0  ; Move to beginning

    mov eax, FindReplaceStruct.Flags    ; Get current flags
    mov flags, FR_DOWN                  ; Always search forward
    test eax, FR_MATCHCASE              ; Case sensitive?
    jz CheckWholeWord                   ; No
    or flags, FR_MATCHCASE              ; Yes
CheckWholeWord:
    test eax, FR_WHOLEWORD              ; Whole words?
    jz ReplaceLoop                      ; No
    or flags, FR_WHOLEWORD              ; Yes

ReplaceLoop:
    invoke SendMessage, hEdit, EM_EXGETSEL, 0, addr cr  ; Get current position

    invoke RtlZeroMemory, addr ft, sizeof FINDTEXTEX  ; Zero structure
    mov eax, cr.cpMin                   ; Get position
    mov ft.chrg.cpMin, eax              ; Set search start
    mov ft.chrg.cpMax, -1               ; Search to end
    mov eax, offset FindBuffer          ; Get search text
    mov ft.lpstrText, eax               ; Set in structure

    invoke SendMessage, hEdit, EM_FINDTEXTEX, flags, addr ft  ; Search
    cmp eax, -1                         ; Not found?
    je ReplaceAllDone                   ; Done

    invoke SendMessage, hEdit, EM_EXSETSEL, 0, addr ft.chrgText  ; Select found text
    invoke SendMessage, hEdit, EM_REPLACESEL, TRUE, addr ReplaceBuffer  ; Replace it
    inc count                           ; Increment counter

    jmp ReplaceLoop                     ; Continue

ReplaceAllDone:
    mov eax, count                      ; Return replacement count
    ret
EditReplaceAll endp

ViewStatusBar proc
    LOCAL rect:RECT                     ; Client area rectangle
    LOCAL statusHeight:DWORD            ; Status bar height

    mov eax, StatusBarVisible           ; Get current state
    xor eax, 1                          ; Toggle (0->1 or 1->0)
    mov StatusBarVisible, eax           ; Store new state

    invoke GetMenu, hWnd                ; Get menu handle
    mov hMenu, eax                      ; Store it

    .if StatusBarVisible == 0           ; Hiding status bar
        invoke CheckMenuItem, hMenu, IDM_VIEWSTATUSBAR, MF_BYCOMMAND or MF_UNCHECKED  ; Uncheck menu
        invoke ShowWindow, hStatusBar, SW_HIDE  ; Hide status bar
        mov statusHeight, 0             ; No height
    .else                               ; Showing status bar
        invoke CheckMenuItem, hMenu, IDM_VIEWSTATUSBAR, MF_BYCOMMAND or MF_CHECKED  ; Check menu
        invoke ShowWindow, hStatusBar, SW_SHOW  ; Show status bar
        invoke GetClientRect, hStatusBar, addr rect  ; Get status bar size
        mov eax, rect.bottom            ; Get bottom
        sub eax, rect.top               ; Calculate height
        mov statusHeight, eax           ; Store height
        invoke UpdateStatusBar          ; Update content
    .endif

    invoke GetClientRect, hWnd, addr rect  ; Get client area
    mov eax, rect.right                 ; Get right
    sub eax, rect.left                  ; Calculate width
    mov winWidth, eax                   ; Store width

    mov eax, rect.bottom                ; Get bottom
    sub eax, rect.top                   ; Calculate height
    sub eax, statusHeight               ; Subtract status bar
    mov winHeight, eax                  ; Store height

    invoke MoveWindow, hEdit, 0, 0, winWidth, winHeight, TRUE  ; Resize editor

    ret
ViewStatusBar endp

UIntToStr proc uses esi edi value:DWORD, pBuffer:DWORD
    LOCAL temp[32]:BYTE                 ; Temporary buffer for digits
    LOCAL count:DWORD                   ; Digit count (unused)

    lea esi, temp                       ; Get temp buffer address
    add esi, 31                         ; Point to end
    mov byte ptr [esi], 0               ; Null terminator
    dec esi                             ; Move back for digits

    mov eax, value                      ; Get value to convert
    mov ecx, 10                         ; Divisor
    mov count, 0                        ; Initialize counter

ConvertLoop:
    xor edx, edx                        ; Clear EDX for division
    div ecx                             ; EAX = quotient, EDX = remainder (0-9)
    add dl, '0'                         ; Convert to ASCII ('0' = 0x30)
    mov [esi], dl                       ; Store digit
    dec esi                             ; Move pointer back
    inc count                           ; Count digits
    test eax, eax                       ; More digits?
    jnz ConvertLoop                     ; Continue if quotient != 0

    inc esi                             ; Point to first digit
    mov edi, pBuffer                    ; Get output buffer

CopyLoop:
    mov al, [esi]                       ; Load ASCII character
    test al, al                         ; Null terminator?
    jz CopyDone                         ; Yes, done
    movzx eax, al                       ; Zero-extend to 32 bits
    mov [edi], ax                       ; Store as WCHAR (16-bit)
    add edi, 2                          ; Move dest pointer (2 bytes per WCHAR)
    inc esi                             ; Move source pointer
    jmp CopyLoop

CopyDone:
    mov word ptr [edi], 0               ; Unicode null terminator
    mov eax, pBuffer                    ; Return buffer pointer
    ret
UIntToStr endp

UpdateStatusBar proc uses esi
    LOCAL buffer[512]:WORD              ; Output buffer (Unicode)
    LOCAL numBuf[32]:WORD               ; Number conversion buffer
    LOCAL lineNum:DWORD                 ; Current line number (1-based)
    LOCAL colNum:DWORD                  ; Current column (1-based)
    LOCAL charPos:DWORD                 ; Cursor character position
    LOCAL textLen:DWORD                 ; Total text length
    LOCAL charCount:DWORD               ; Character count (excluding CR)
    LOCAL wordCount:DWORD               ; Word count
    LOCAL lineCount:DWORD               ; Total line count
    LOCAL lineIndex:DWORD               ; Current line index (0-based)
    LOCAL lineStart:DWORD               ; Line start position
    LOCAL pDest:DWORD                   ; Destination pointer
    LOCAL pSrc:DWORD                    ; Source pointer
    LOCAL pText:DWORD                   ; Text content pointer
    LOCAL hHeap:DWORD                   ; Process heap handle
    LOCAL i:DWORD                       ; Loop counter
    LOCAL inWord:DWORD                  ; Inside word flag
    LOCAL cr:CHARRANGE                  ; Current selection range

    .if StatusBarVisible == 0           ; Status bar hidden?
        ret                             ; Nothing to do
    .endif

    invoke SendMessage, hEdit, WM_GETTEXTLENGTH, 0, 0  ; Get text length
    mov textLen, eax

    invoke SendMessage, hEdit, EM_GETLINECOUNT, 0, 0  ; Get line count
    mov lineCount, eax

    invoke SendMessage, hEdit, EM_EXGETSEL, 0, addr cr  ; Get selection
    mov eax, cr.cpMin                   ; Selection start
    mov charPos, eax                    ; Store cursor position

    invoke SendMessage, hEdit, EM_LINEFROMCHAR, charPos, 0  ; Get line from position
    mov lineIndex, eax                  ; Store 0-based line index
    inc eax                             ; Convert to 1-based
    mov lineNum, eax                    ; Store line number

    invoke SendMessage, hEdit, EM_LINEINDEX, lineIndex, 0  ; Get line start position
    mov lineStart, eax

    mov ecx, charPos                    ; Get cursor position
    sub ecx, lineStart                  ; Column = cursor - line start
    inc ecx                             ; Convert to 1-based
    mov colNum, ecx                     ; Store column number

    mov charCount, 0                    ; Initialize char count
    mov wordCount, 0                    ; Initialize word count
    .if textLen != 0                    ; If there's text
        invoke GetProcessHeap           ; Get heap handle
        mov hHeap, eax
        mov eax, textLen                ; Get text length
        inc eax                         ; +1 for null
        shl eax, 1                      ; *2 for Unicode
        invoke HeapAlloc, hHeap, HEAP_ZERO_MEMORY, eax  ; Allocate buffer
        test eax, eax                   ; Check success
        jz SkipCounting                 ; Skip if failed
        mov pText, eax

        mov eax, textLen                ; Get length
        inc eax                         ; +1 for null
        invoke SendMessage, hEdit, WM_GETTEXT, eax, pText  ; Get text

        mov inWord, 0                   ; Not in a word
        mov i, 0                        ; Loop counter
        mov esi, pText                  ; Text pointer

    CountLoop:
        mov eax, i                      ; Get counter
        cmp eax, textLen                ; Past end?
        jae DoneCount                   ; Yes, done

        movzx ecx, word ptr [esi]       ; Load Unicode character

        .if ecx != 13                   ; Not CR (carriage return)?
            inc charCount               ; Count it (exclude CR, keep LF)
        .endif

        .if ecx == 32 || ecx == 9 || ecx == 13 || ecx == 10  ; Whitespace?
            mov inWord, 0               ; End of word
        .else
            .if inWord == 0             ; Start of new word?
                inc wordCount           ; Count it
                mov inWord, 1           ; Now in a word
            .endif
        .endif

        add esi, 2                      ; Next Unicode char
        inc i                           ; Increment counter
        jmp CountLoop

    DoneCount:
        invoke HeapFree, hHeap, 0, pText  ; Free buffer
    .endif

SkipCounting:
    lea eax, buffer                     ; Get output buffer
    mov pDest, eax                      ; Store destination

    mov word ptr [eax], 'L'             ; Write "Ln "
    add eax, 2
    mov word ptr [eax], 'n'
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov pDest, eax

    invoke UIntToStr, lineNum, addr numBuf  ; Convert line number
    mov pSrc, eax
CopyLineNum:
    mov ecx, pSrc                       ; Get source
    mov dx, [ecx]                       ; Load WCHAR
    test dx, dx                         ; Null?
    jz DoneLineNum                      ; Done
    mov ecx, pDest                      ; Get dest
    mov [ecx], dx                       ; Store WCHAR
    add pDest, 2                        ; Advance dest
    add pSrc, 2                         ; Advance source
    jmp CopyLineNum
DoneLineNum:

    mov eax, pDest                      ; Get dest
    mov word ptr [eax], ','             ; Write ", Col "
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], 'C'
    add eax, 2
    mov word ptr [eax], 'o'
    add eax, 2
    mov word ptr [eax], 'l'
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov pDest, eax

    invoke UIntToStr, colNum, addr numBuf  ; Convert column number
    mov pSrc, eax
CopyColNum:
    mov ecx, pSrc
    mov dx, [ecx]
    test dx, dx
    jz DoneColNum
    mov ecx, pDest
    mov [ecx], dx
    add pDest, 2
    add pSrc, 2
    jmp CopyColNum
DoneColNum:

    mov eax, pDest                      ; Write "  |  " separator
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], '|'
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov pDest, eax

    invoke UIntToStr, wordCount, addr numBuf  ; Convert word count
    mov pSrc, eax
CopyWordCount:
    mov ecx, pSrc
    mov dx, [ecx]
    test dx, dx
    jz DoneWordCount
    mov ecx, pDest
    mov [ecx], dx
    add pDest, 2
    add pSrc, 2
    jmp CopyWordCount
DoneWordCount:

    mov eax, pDest                      ; Write " words  |  "
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], 'w'
    add eax, 2
    mov word ptr [eax], 'o'
    add eax, 2
    mov word ptr [eax], 'r'
    add eax, 2
    mov word ptr [eax], 'd'
    add eax, 2
    mov word ptr [eax], 's'
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], '|'
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov pDest, eax

    invoke UIntToStr, charCount, addr numBuf  ; Convert char count
    mov pSrc, eax
CopyCharCount:
    mov ecx, pSrc
    mov dx, [ecx]
    test dx, dx
    jz DoneCharCount
    mov ecx, pDest
    mov [ecx], dx
    add pDest, 2
    add pSrc, 2
    jmp CopyCharCount
DoneCharCount:

    mov eax, pDest                      ; Write " chars  |  "
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], 'c'
    add eax, 2
    mov word ptr [eax], 'h'
    add eax, 2
    mov word ptr [eax], 'a'
    add eax, 2
    mov word ptr [eax], 'r'
    add eax, 2
    mov word ptr [eax], 's'
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], '|'
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], ' '
    add eax, 2
    mov pDest, eax

    invoke UIntToStr, lineCount, addr numBuf  ; Convert line count
    mov pSrc, eax
CopyLineCount:
    mov ecx, pSrc
    mov dx, [ecx]
    test dx, dx
    jz DoneLineCount
    mov ecx, pDest
    mov [ecx], dx
    add pDest, 2
    add pSrc, 2
    jmp CopyLineCount
DoneLineCount:

    mov eax, pDest                      ; Write " lines" + null
    mov word ptr [eax], ' '
    add eax, 2
    mov word ptr [eax], 'l'
    add eax, 2
    mov word ptr [eax], 'i'
    add eax, 2
    mov word ptr [eax], 'n'
    add eax, 2
    mov word ptr [eax], 'e'
    add eax, 2
    mov word ptr [eax], 's'
    add eax, 2
    mov word ptr [eax], 0               ; Null terminator

    ; Routed through the theme module: it copies the text somewhere that
    ; outlives this frame and decides whether the part is owner-drawn.
    invoke ThemeSetStatusText, addr buffer

    ret
UpdateStatusBar endp

UpdateMenuState proc
    LOCAL canUndo:DWORD                 ; Can undo?
    LOCAL hasSelection:DWORD            ; Is text selected?
    LOCAL selStart:DWORD                ; Selection start
    LOCAL cr:CHARRANGE                  ; Current selection range

    invoke GetMenu, hWnd                ; Get menu handle
    mov hMenu, eax

    invoke SendMessage, hEdit, EM_CANUNDO, 0, 0  ; Check undo availability
    mov canUndo, eax

    invoke SendMessage, hEdit, EM_EXGETSEL, 0, addr cr  ; Get selection
    mov eax, cr.cpMin                   ; Start
    mov edx, cr.cpMax                   ; End
    cmp eax, edx                        ; Start == End?
    je NoSelection                      ; Yes, no selection
    mov hasSelection, 1                 ; Has selection
    jmp CheckStates
NoSelection:
    mov hasSelection, 0                 ; No selection

CheckStates:
    .if canUndo != 0                    ; Can undo?
        invoke EnableMenuItem, hMenu, IDM_EDITUNDO, MF_ENABLED  ; Enable Undo
    .else
        invoke EnableMenuItem, hMenu, IDM_EDITUNDO, MF_GRAYED   ; Disable Undo
    .endif

    .if hasSelection != 0               ; Has selection?
        invoke EnableMenuItem, hMenu, IDM_EDITCUT, MF_ENABLED    ; Enable Cut
        invoke EnableMenuItem, hMenu, IDM_EDITCOPY, MF_ENABLED   ; Enable Copy
        invoke EnableMenuItem, hMenu, IDM_EDITDELETE, MF_ENABLED ; Enable Delete
    .else
        invoke EnableMenuItem, hMenu, IDM_EDITCUT, MF_GRAYED     ; Disable Cut
        invoke EnableMenuItem, hMenu, IDM_EDITCOPY, MF_GRAYED    ; Disable Copy
        invoke EnableMenuItem, hMenu, IDM_EDITDELETE, MF_GRAYED  ; Disable Delete
    .endif

    invoke IsClipboardFormatAvailable, CF_UNICODETEXT  ; Text in clipboard?
    .if eax != 0                        ; Yes
        invoke EnableMenuItem, hMenu, IDM_EDITPASTE, MF_ENABLED  ; Enable Paste
    .else
        invoke EnableMenuItem, hMenu, IDM_EDITPASTE, MF_GRAYED   ; Disable Paste
    .endif

    ; Runs on WM_INITMENUPOPUP, so the Theme bullet is refreshed every time
    ; the View menu is opened - including after Windows changed underneath us.
    invoke ThemeUpdateMenu

    ret
UpdateMenuState endp

UpdateWindowTitle proc
    LOCAL buffer[520]:WORD              ; Title buffer (Unicode)
    LOCAL isModified:DWORD              ; Document modified?
    LOCAL pFileName:DWORD               ; Pointer to filename only

    invoke SendMessage, hEdit, EM_GETMODIFY, 0, 0  ; Check modified state
    mov isModified, eax

    mov ax, OpenFilename                ; Get first char of filename
    test ax, ax                         ; Empty?
    jz UseUntitled                      ; Use "Untitled"

    invoke PathFindFileNameW, addr OpenFilename  ; Extract filename from path
    mov pFileName, eax

    .if isModified != 0                 ; Modified?
        invoke wsprintf, addr buffer, offset TitleFormatModified, pFileName  ; "*filename - Notepad"
    .else
        invoke wsprintf, addr buffer, offset TitleFormat, pFileName  ; "filename - Notepad"
    .endif

    invoke SetWindowText, hWnd, addr buffer  ; Set window title
    ret

UseUntitled:
    .if isModified != 0                 ; Modified?
        invoke SetWindowText, hWnd, offset UntitledModified  ; "*Untitled - Notepad"
    .else
        invoke SetWindowText, hWnd, offset WindowTitle  ; "Untitled - Notepad"
    .endif
    ret
UpdateWindowTitle endp

ShowAbout proc
    invoke MessageBox, hWnd, offset AboutText, offset AboutTitle, MB_OK or MB_ICONINFORMATION
    ret
ShowAbout endp

end
