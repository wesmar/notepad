;=============================================================================
; NOTEPAD x64 - File Module
;=============================================================================
; This module contains file operations for the 64-bit version.
; See x86\file.asm for detailed algorithm comments - this file focuses on
; x64-specific implementation differences.
;
; KEY DIFFERENCES FROM x86:
;   - Pointers/handles are 64-bit (QWORD) instead of 32-bit (DWORD)
;   - Parameters passed in registers (RCX, RDX, R8, R9) not on stack
;   - Stack parameters start at RSP+20h (after 32-byte shadow space)
;   - Must maintain 16-byte stack alignment
;   - Some structures have different sizes due to pointer alignment
;
; FILE ENCODING:
;   - Read: Detects UTF-16 LE BOM, UTF-8 BOM, or falls back to ANSI
;   - Write: Always UTF-16 LE with BOM (Windows native Unicode)
;
; Architecture: x86-64 (AMD64)
;=============================================================================

INCLUDE data.inc                ; Data definitions
INCLUDE proto.inc               ; Function prototypes

.CODE                           ; Begin code section

;-----------------------------------------------------------------------------
; FileNew - Create New Document (Ctrl+N)
; Prompts to save if modified, then clears the editor
;-----------------------------------------------------------------------------
FileNew PROC
    ; x64 prologue: save base pointer, align stack, reserve space
    push rbp                    ; Save caller's base pointer
    mov rbp, rsp                ; Establish frame pointer
    and rsp, -16                ; 16-byte alignment (required by ABI)
    sub rsp, 40h                ; Reserve stack space (shadow space + locals)

    ; Check if document is modified
    ; SendMessage(hEdit, EM_GETMODIFY, 0, 0)
    ; x64: params in RCX, RDX, R8, R9
    mov rcx, hEdit              ; RCX = window handle (64-bit)
    mov edx, EM_GETMODIFY       ; RDX = message
    xor r8d, r8d                ; R8 = wParam = 0
    xor r9d, r9d                ; R9 = lParam = 0
    call SendMessage
    test eax, eax               ; 0 = not modified
    jz FileNew_Clear            ; Not modified, skip save prompt

    ; Show "Save changes?" dialog
    mov rcx, hWnd               ; RCX = parent window
    lea rdx, SavePromptText     ; RDX = message text
    lea r8, SavePromptTitle     ; R8 = title
    mov r9d, MB_YESNOCANCEL or MB_ICONQUESTION  ; R9 = flags
    call MessageBox
    cmp eax, IDYES              ; User clicked Yes?
    jne @@CheckCancel           ; No, check for Cancel
    call FileSave               ; Yes, save first
    test eax, eax               ; Save succeeded?
    jz FileNew_Exit             ; No, abort new
    jmp FileNew_Clear           ; Yes, proceed with new
@@CheckCancel:
    cmp eax, IDCANCEL           ; User clicked Cancel?
    je FileNew_Exit             ; Yes, abort

FileNew_Clear:
    ; Clear the editor content
    mov rcx, hEdit
    mov edx, WM_SETTEXT
    xor r8d, r8d                ; wParam = 0
    lea r9, EmptyString         ; lParam = pointer to empty string
    call SendMessage

    ; Mark document as unmodified
    mov rcx, hEdit
    mov edx, EM_SETMODIFY
    mov r8d, FALSE              ; wParam = FALSE (not modified)
    xor r9d, r9d
    call SendMessage

    ; Clear filename and update UI
    mov word ptr OpenFilename, 0  ; No file associated
    call UpdateWindowTitle
    call UpdateMenuState

FileNew_Exit:
    ; x64 epilogue
    mov rsp, rbp                ; Restore stack pointer
    pop rbp                     ; Restore base pointer
    ret
FileNew ENDP

;-----------------------------------------------------------------------------
; FileOpen - Open File Dialog and Load File (Ctrl+O)
; Detects encoding via BOM: UTF-16 LE, UTF-8, or falls back to ANSI
; See x86\file.asm for detailed algorithm comments
;-----------------------------------------------------------------------------
FileOpen PROC
    LOCAL hFile:QWORD           ; 64-bit file handle
    LOCAL BytesRead:DWORD       ; Bytes actually read from file
    LOCAL origBytes:DWORD       ; Original byte count from ReadFile
    LOCAL FileSize:DWORD        ; Size of file in bytes
    LOCAL hHeap:QWORD           ; 64-bit process heap handle
    LOCAL pFileData:QWORD       ; 64-bit pointer to raw file data
    LOCAL pUnicodeData:QWORD    ; 64-bit pointer to converted Unicode data
    LOCAL CharsNeeded:DWORD     ; Characters needed for conversion
    LOCAL bom:WORD              ; First 2 bytes (potential UTF-16 BOM)
    LOCAL bom3:DWORD            ; First 3 bytes (potential UTF-8 BOM)
    LOCAL freeUnicode:DWORD     ; Flag: need to free pUnicodeData?
    LOCAL ansiPtr:QWORD         ; Pointer used for ANSI fallback
    LOCAL ansiLen:DWORD         ; Length used for ANSI fallback

    ; x64 prologue
    push rbp
    mov rbp, rsp
    and rsp, -16                ; 16-byte alignment
    sub rsp, 200h               ; Reserve stack space

    ; Check if current document has unsaved changes
    mov rcx, hEdit
    mov edx, EM_GETMODIFY
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    test eax, eax
    jz @@SkipPrompt             ; Not modified, skip save prompt
    mov rcx, hWnd
    lea rdx, SavePromptText
    lea r8, SavePromptTitle
    mov r9d, MB_YESNOCANCEL or MB_ICONQUESTION
    call MessageBox
    cmp eax, IDYES
    jne @@CheckCancel
    call FileSave
    test eax, eax
    jz FileOpen_Exit
    jmp @@SkipPrompt
@@CheckCancel:
    cmp eax, IDCANCEL
    je FileOpen_Exit
@@SkipPrompt:
    ;-------------------------------------------------------------------------
    ; Show Open File Dialog
    ; Configure OPENFILENAMESTRUCT for GetOpenFileName
    ;-------------------------------------------------------------------------
    mov word ptr OpenFilename, 0  ; Clear filename buffer
    mov OFNOpen.lStructSize, sizeof OPENFILENAMESTRUCT
    mov rax, hWnd
    mov OFNOpen.hwndOwner, rax    ; Parent window (64-bit handle)
    mov rax, hInstance
    mov OFNOpen.hInstance, rax
    lea rax, FilterText
    mov OFNOpen.lpstrFilter, rax
    mov OFNOpen.lpstrCustomFilter, NULL
    mov OFNOpen.nMaxCustFilter, 0
    mov OFNOpen.nFilterIndex, 1
    lea rax, OpenFilename
    mov OFNOpen.lpstrFile, rax
    mov OFNOpen.nMaxFile, 260
    lea rax, FileTitle
    mov OFNOpen.lpstrFileTitle, rax
    mov OFNOpen.nMaxFileTitle, 260
    mov OFNOpen.lpstrInitialDir, NULL
    mov OFNOpen.lpstrTitle, NULL
    mov OFNOpen.Flags, OFN_FILEMUSTEXIST or OFN_PATHMUSTEXIST or OFN_HIDEREADONLY
    mov OFNOpen.nFileOffset, 0
    mov OFNOpen.nFileExtension, 0
    lea rax, DefExt
    mov OFNOpen.lpstrDefExt, rax
    mov OFNOpen.lCustData, 0
    mov OFNOpen.lpfnHook, NULL
    mov OFNOpen.lpTemplateName, NULL

    lea rcx, OFNOpen
    call GetOpenFileName
    test eax, eax
    jz FileOpen_Exit

    lea rcx, OpenFilename
    mov edx, GENERIC_READ
    mov r8d, FILE_SHARE_READ
    xor r9d, r9d
    mov DWORD PTR [rsp+20h], OPEN_EXISTING
    mov DWORD PTR [rsp+28h], FILE_ATTRIBUTE_NORMAL
    mov QWORD PTR [rsp+30h], NULL
    call CreateFile
    cmp rax, INVALID_HANDLE_VALUE
    je FileOpen_Exit
    mov hFile, rax

    mov rcx, hFile
    xor edx, edx
    call GetFileSize
    mov FileSize, eax
    test eax, eax
    jz FileOpen_EmptyFile

    call GetProcessHeap
    mov hHeap, rax

    mov eax, FileSize
    add eax, 4
    mov rcx, hHeap
    mov edx, HEAP_ZERO_MEMORY
    mov r8d, eax
    call HeapAlloc
    test rax, rax
    jz FileOpen_OutOfMemory
    mov pFileData, rax

    mov rcx, hFile
    mov rdx, pFileData
    mov r8d, FileSize
    lea r9, BytesRead
    mov QWORD PTR [rsp+20h], NULL
    call ReadFile
    test eax, eax
    jz FileOpen_FreeRaw
    mov eax, BytesRead
    mov origBytes, eax

    ;-------------------------------------------------------------------------
    ; Detect File Encoding via BOM (Byte Order Mark)
    ; BOM patterns:
    ;   UTF-16 LE: FF FE (0xFEFF in little-endian)
    ;   UTF-8:     EF BB BF (0xBFBBEF as 3-byte int, little-endian)
    ;   No BOM:    Try UTF-8 first, fallback to ANSI
    ;-------------------------------------------------------------------------
    mov freeUnicode, 0            ; Flag: did we allocate pUnicodeData?
    mov rax, pFileData            ; Get pointer to file data
    mov bom, 0                    ; Clear BOM variables
    mov bom3, 0

    ; Read first 3 bytes for UTF-8 BOM detection
    cmp BytesRead, 3
    jb CheckUTF16BOM              ; File too small for UTF-8 BOM
    mov edx, [rax]                ; Load first 4 bytes
    and edx, 0FFFFFFh             ; Mask to get first 3 bytes
    mov bom3, edx

CheckUTF16BOM:
    cmp BytesRead, 2
    jb TryANSI
    mov dx, [rax]
    mov bom, dx

    cmp dx, 0FEFFh
    jne CheckUTF8BOM

    add rax, 2
    mov pUnicodeData, rax
    mov eax, BytesRead
    sub eax, 2
    shr eax, 1
    jmp LoadText

CheckUTF8BOM:
    mov eax, bom3
    cmp eax, 0BFBBEFh
    jne TryUTF8

    mov rax, pFileData
    add rax, 3
    mov ecx, BytesRead
    sub ecx, 3
    jmp ConvertUTF8

TryUTF8:
    mov rax, pFileData
    mov ecx, BytesRead

ConvertUTF8:
    mov [rbp-100h], rax
    mov [rbp-104h], ecx
    mov ecx, CP_UTF8
    xor edx, edx
    mov r8, [rbp-100h]
    mov r9d, [rbp-104h]
    mov QWORD PTR [rsp+20h], NULL
    mov DWORD PTR [rsp+28h], 0
    call MultiByteToWideChar
    test eax, eax
    jz TryANSI

    mov CharsNeeded, eax
    inc eax
    shl eax, 1
    mov rcx, hHeap
    mov edx, HEAP_ZERO_MEMORY
    mov r8d, eax
    call HeapAlloc
    test rax, rax
    jz FileOpen_FreeRaw_OutOfMemory
    mov pUnicodeData, rax
    mov freeUnicode, 1

    mov rax, pFileData
    cmp bom3, 0BFBBEFh
    jne DoUTF8Convert
    add rax, 3
    sub BytesRead, 3

DoUTF8Convert:
    mov ecx, CP_UTF8
    xor edx, edx
    mov r8, rax
    mov r9d, BytesRead
    mov rax, pUnicodeData
    mov QWORD PTR [rsp+20h], rax
    mov eax, CharsNeeded
    mov DWORD PTR [rsp+28h], eax
    call MultiByteToWideChar
    test eax, eax
    jnz LoadText

    mov rcx, hHeap
    xor edx, edx
    mov r8, pUnicodeData
    call HeapFree
    jmp TryANSI

TryANSI:
    mov eax, origBytes
    mov ansiLen, eax
    mov rax, pFileData
    cmp bom3, 0BFBBEFh
    jne @@AnsiPtrReady
    add rax, 3
    sub ansiLen, 3
@@AnsiPtrReady:
    mov ansiPtr, rax
    mov ecx, CP_ACP
    xor edx, edx
    mov r8, ansiPtr
    mov r9d, ansiLen
    mov QWORD PTR [rsp+20h], NULL
    mov DWORD PTR [rsp+28h], 0
    call MultiByteToWideChar
    test eax, eax
    jz FileOpen_FreeRaw

    mov CharsNeeded, eax
    inc eax
    shl eax, 1
    mov rcx, hHeap
    mov edx, HEAP_ZERO_MEMORY
    mov r8d, eax
    call HeapAlloc
    test rax, rax
    jz FileOpen_FreeRaw_OutOfMemory
    mov pUnicodeData, rax
    mov freeUnicode, 1

    mov ecx, CP_ACP
    xor edx, edx
    mov r8, ansiPtr
    mov r9d, ansiLen
    mov rax, pUnicodeData
    mov QWORD PTR [rsp+20h], rax
    mov eax, CharsNeeded
    mov DWORD PTR [rsp+28h], eax
    call MultiByteToWideChar
    test eax, eax
    jz FileOpen_FreeRaw

LoadText:
    mov rcx, hEdit
    mov edx, WM_SETTEXT
    xor r8d, r8d
    mov r9, pUnicodeData
    call SendMessage
    mov rcx, hEdit
    mov edx, EM_SETMODIFY
    mov r8d, FALSE
    xor r9d, r9d
    call SendMessage
    call UpdateWindowTitle
    call UpdateMenuState

    cmp freeUnicode, 0
    je @@SkipFreeUnicode
    mov rcx, hHeap
    xor edx, edx
    mov r8, pUnicodeData
    call HeapFree
@@SkipFreeUnicode:
    mov rcx, hHeap
    xor edx, edx
    mov r8, pFileData
    call HeapFree
    jmp FileOpen_Close

FileOpen_FreeRaw_OutOfMemory:
    mov rcx, hWnd
    lea rdx, OutOfMemoryText
    lea r8, OutOfMemoryTitle
    mov r9d, MB_OK or MB_ICONERROR
    call MessageBox

FileOpen_FreeRaw:
    mov rcx, hHeap
    xor edx, edx
    mov r8, pFileData
    call HeapFree
    jmp FileOpen_Close

FileOpen_EmptyFile:
    mov rcx, hEdit
    mov edx, WM_SETTEXT
    xor r8d, r8d
    lea r9, EmptyString
    call SendMessage
    mov rcx, hEdit
    mov edx, EM_SETMODIFY
    mov r8d, FALSE
    xor r9d, r9d
    call SendMessage
    call UpdateWindowTitle
    call UpdateMenuState
    jmp FileOpen_Close

FileOpen_OutOfMemory:
    mov rcx, hWnd
    lea rdx, OutOfMemoryText
    lea r8, OutOfMemoryTitle
    mov r9d, MB_OK or MB_ICONERROR
    call MessageBox

FileOpen_Close:
    mov rcx, hFile
    call CloseHandle

FileOpen_Exit:
    mov rsp, rbp
    pop rbp
    ret
FileOpen ENDP

;-----------------------------------------------------------------------------
; FileSave - Save File (Ctrl+S)
; If no filename, delegates to FileSaveAs
; Saves in UTF-16 LE format with BOM
;-----------------------------------------------------------------------------
FileSave PROC
    LOCAL hFile:QWORD           ; 64-bit file handle
    LOCAL BytesWritten:DWORD    ; Bytes actually written
    LOCAL TextLength:DWORD      ; Text length in characters
    LOCAL hHeap:QWORD           ; 64-bit process heap handle
    LOCAL pFileData:QWORD       ; 64-bit pointer to file data buffer
    LOCAL ByteCount:DWORD       ; Total bytes to write
    LOCAL SaveOk:DWORD          ; 1 only after the file has actually been written

    ; x64 prologue
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 100h
    mov SaveOk, 0

    ; Check if document has been modified
    mov rcx, hEdit
    mov edx, EM_GETMODIFY
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    test eax, eax
    jz FileSave_ReturnTrue      ; Not modified, nothing to save

    ; Check if we have a filename
    mov ax, OpenFilename        ; Check first character
    test ax, ax
    jnz FileSave_SaveToFile     ; Have filename, save to it

    call FileSaveAs
    test eax, eax
    jz FileSave_Exit
    jmp FileSave_ReturnTrue

FileSave_SaveToFile:
    mov rcx, hEdit
    mov edx, WM_GETTEXTLENGTH
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov TextLength, eax

    call GetProcessHeap
    mov hHeap, rax

    mov eax, TextLength
    inc eax
    shl eax, 1
    add eax, 2
    mov rcx, hHeap
    mov edx, HEAP_ZERO_MEMORY
    mov r8d, eax
    call HeapAlloc
    test rax, rax
    jz FileSave_OutOfMemory
    mov pFileData, rax

    mov rax, pFileData
    mov dx, BOM_UTF16LE
    mov [rax], dx
    add rax, 2

    mov ecx, TextLength
    inc ecx
    mov r8d, ecx
    mov rcx, hEdit
    mov edx, WM_GETTEXT
    mov r9, rax
    call SendMessage

    lea rcx, OpenFilename
    mov edx, GENERIC_WRITE
    xor r8d, r8d
    xor r9d, r9d
    mov DWORD PTR [rsp+20h], CREATE_ALWAYS
    mov DWORD PTR [rsp+28h], FILE_ATTRIBUTE_NORMAL
    mov QWORD PTR [rsp+30h], NULL
    call CreateFile
    cmp rax, INVALID_HANDLE_VALUE
    je FileSave_Free
    mov hFile, rax

    mov eax, TextLength
    shl eax, 1
    add eax, 2
    mov ByteCount, eax
    mov rcx, hFile
    mov rdx, pFileData
    mov r8d, ByteCount
    lea r9, BytesWritten
    mov QWORD PTR [rsp+20h], NULL
    call WriteFile
    mov rcx, hEdit
    mov edx, EM_SETMODIFY
    mov r8d, FALSE
    xor r9d, r9d
    call SendMessage

    mov rcx, hFile
    call CloseHandle
    call UpdateWindowTitle
    call UpdateMenuState
    mov SaveOk, 1               ; write completed - callers may proceed

FileSave_Free:
    mov rcx, hHeap
    xor edx, edx
    mov r8, pFileData
    call HeapFree
    mov eax, SaveOk             ; 0 when CreateFile failed, 1 after a real write
    jmp FileSave_Exit2

FileSave_ReturnTrue:
    mov eax, 1
    jmp FileSave_Exit2

FileSave_OutOfMemory:
    mov rcx, hWnd
    lea rdx, OutOfMemoryText
    lea r8, OutOfMemoryTitle
    mov r9d, MB_OK or MB_ICONERROR
    call MessageBox

FileSave_Exit:
    xor eax, eax
FileSave_Exit2:
    mov rsp, rbp
    pop rbp
    ret
FileSave ENDP

;-----------------------------------------------------------------------------
; FileSaveAs - Save As Dialog (Ctrl+Shift+S)
; Always shows Save As dialog for filename selection
; Saves in UTF-16 LE format with BOM
;-----------------------------------------------------------------------------
FileSaveAs PROC
    LOCAL hFile:QWORD           ; 64-bit file handle
    LOCAL BytesWritten:DWORD    ; Bytes actually written
    LOCAL TextLength:DWORD      ; Text length in characters
    LOCAL hHeap:QWORD           ; 64-bit process heap handle
    LOCAL pFileData:QWORD       ; 64-bit pointer to file data buffer
    LOCAL ByteCount:DWORD       ; Total bytes to write

    ; x64 prologue
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 200h

    ; Get text length first (before showing dialog)
    mov rcx, hEdit
    mov edx, WM_GETTEXTLENGTH
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov TextLength, eax

    call GetProcessHeap
    mov hHeap, rax

    mov eax, TextLength
    inc eax
    shl eax, 1
    add eax, 2
    mov rcx, hHeap
    mov edx, HEAP_ZERO_MEMORY
    mov r8d, eax
    call HeapAlloc
    test rax, rax
    jz FileSaveAs_OutOfMemory
    mov pFileData, rax

    mov rax, pFileData
    mov dx, BOM_UTF16LE
    mov [rax], dx
    add rax, 2

    mov ecx, TextLength
    inc ecx
    mov r8d, ecx
    mov rcx, hEdit
    mov edx, WM_GETTEXT
    mov r9, rax
    call SendMessage

    mov OFNSave.lStructSize, sizeof OPENFILENAMESTRUCT
    mov rax, hWnd
    mov OFNSave.hwndOwner, rax
    mov rax, hInstance
    mov OFNSave.hInstance, rax
    lea rax, FilterText
    mov OFNSave.lpstrFilter, rax
    mov OFNSave.lpstrCustomFilter, NULL
    mov OFNSave.nMaxCustFilter, 0
    mov OFNSave.nFilterIndex, 1
    lea rax, SaveFilename
    mov OFNSave.lpstrFile, rax
    mov OFNSave.nMaxFile, 260
    lea rax, FileTitle
    mov OFNSave.lpstrFileTitle, rax
    mov OFNSave.nMaxFileTitle, 260
    mov OFNSave.lpstrInitialDir, NULL
    mov OFNSave.lpstrTitle, NULL
    mov OFNSave.Flags, OFN_OVERWRITEPROMPT or OFN_PATHMUSTEXIST or OFN_HIDEREADONLY
    mov OFNSave.nFileOffset, 0
    mov OFNSave.nFileExtension, 0
    lea rax, DefExt
    mov OFNSave.lpstrDefExt, rax
    mov OFNSave.lCustData, 0
    mov OFNSave.lpfnHook, NULL
    mov OFNSave.lpTemplateName, NULL

    lea rcx, OFNSave
    call GetSaveFileName
    test eax, eax
    jz FileSaveAs_Free

    lea rcx, SaveFilename
    mov edx, GENERIC_WRITE
    xor r8d, r8d
    xor r9d, r9d
    mov DWORD PTR [rsp+20h], CREATE_ALWAYS
    mov DWORD PTR [rsp+28h], FILE_ATTRIBUTE_NORMAL
    mov QWORD PTR [rsp+30h], NULL
    call CreateFile
    cmp rax, INVALID_HANDLE_VALUE
    je FileSaveAs_Free
    mov hFile, rax

    mov eax, TextLength
    shl eax, 1
    add eax, 2
    mov ByteCount, eax
    mov rcx, hFile
    mov rdx, pFileData
    mov r8d, ByteCount
    lea r9, BytesWritten
    mov QWORD PTR [rsp+20h], NULL
    call WriteFile
    mov rcx, hEdit
    mov edx, EM_SETMODIFY
    mov r8d, FALSE
    xor r9d, r9d
    call SendMessage

    mov rcx, hFile
    call CloseHandle

    lea rcx, OpenFilename
    lea rdx, SaveFilename
    call lstrcpy
    call UpdateWindowTitle
    call UpdateMenuState

    mov rcx, hHeap
    xor edx, edx
    mov r8, pFileData
    call HeapFree

    mov eax, 1
    jmp FileSaveAs_Exit2

FileSaveAs_Free:
    mov rcx, hHeap
    xor edx, edx
    mov r8, pFileData
    call HeapFree
    jmp FileSaveAs_Exit

FileSaveAs_OutOfMemory:
    mov rcx, hWnd
    lea rdx, OutOfMemoryText
    lea r8, OutOfMemoryTitle
    mov r9d, MB_OK or MB_ICONERROR
    call MessageBox

FileSaveAs_Exit:
    xor eax, eax
FileSaveAs_Exit2:
    mov rsp, rbp
    pop rbp
    ret
FileSaveAs ENDP

;-----------------------------------------------------------------------------
; FilePrint - Print Document (Ctrl+P)
; Shows the standard Print dialog and prints the document
; Note: This is a simplified implementation - prints all text on one page
;-----------------------------------------------------------------------------
FilePrint PROC
    LOCAL pd:PRINTDLGSTRUCT     ; 64-bit Print dialog structure
    LOCAL docInfo:DOCINFOSTRUCT ; 64-bit Document info structure
    LOCAL hDC:QWORD             ; 64-bit printer device context
    LOCAL TextLength:DWORD      ; Text length
    LOCAL hHeap:QWORD           ; 64-bit process heap handle
    LOCAL pText:QWORD           ; 64-bit pointer to text content

    ; x64 prologue
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 200h

    mov hDC, 0                  ; Initialize to NULL

    ;-------------------------------------------------------------------------
    ; Show Print Dialog
    ; PD_RETURNDC = return printer DC in pd.hDC
    ; PD_NOPAGENUMS = disable page range selection
    ; PD_NOSELECTION = disable "selection" radio button
    ;-------------------------------------------------------------------------
    lea rcx, pd
    mov edx, sizeof PRINTDLGSTRUCT
    call RtlZeroMemory          ; Zero out structure
    mov pd.lStructSize, sizeof PRINTDLGSTRUCT
    mov rax, hWnd
    mov pd.hwndOwner, rax       ; 64-bit parent window handle
    mov pd.Flags, PD_RETURNDC or PD_NOPAGENUMS or PD_NOSELECTION

    lea rcx, pd
    call PrintDlg
    test eax, eax
    jz FilePrint_Exit           ; User cancelled

    mov rax, pd.hDC
    mov hDC, rax

    mov rcx, hEdit
    mov edx, WM_GETTEXTLENGTH
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov TextLength, eax
    inc eax
    shl eax, 1

    call GetProcessHeap
    mov hHeap, rax
    mov eax, TextLength
    inc eax
    shl eax, 1
    mov rcx, hHeap
    mov edx, HEAP_ZERO_MEMORY
    mov r8d, eax
    call HeapAlloc
    test rax, rax
    jz FilePrint_OutOfMemory
    mov pText, rax

    mov eax, TextLength
    inc eax
    mov rcx, hEdit
    mov edx, WM_GETTEXT
    mov r8d, eax
    mov r9, pText
    call SendMessage

    lea rcx, docInfo
    mov edx, sizeof DOCINFOSTRUCT
    call RtlZeroMemory
    mov eax, sizeof DOCINFOSTRUCT
    mov docInfo.cbSize, eax
    lea rax, WindowTitle
    mov docInfo.lpszDocName, rax

    mov rcx, hDC
    lea rdx, docInfo
    call StartDoc
    cmp eax, 0
    jle FilePrint_Free

    mov rcx, hDC
    call StartPage
    mov rcx, hDC
    mov edx, 100
    mov r8d, 100
    mov r9, pText
    mov eax, TextLength
    mov DWORD PTR [rsp+20h], eax
    call TextOut
    mov rcx, hDC
    call EndPage
    mov rcx, hDC
    call EndDoc

FilePrint_Free:
    mov rcx, hHeap
    xor edx, edx
    mov r8, pText
    call HeapFree
    jmp FilePrint_DeleteDC

FilePrint_OutOfMemory:
    mov rcx, hWnd
    lea rdx, OutOfMemoryText
    lea r8, OutOfMemoryTitle
    mov r9d, MB_OK or MB_ICONERROR
    call MessageBox

FilePrint_DeleteDC:
    mov rax, hDC
    test rax, rax
    jz FilePrint_Exit
    mov rcx, hDC
    call DeleteDC

FilePrint_Exit:
    mov rsp, rbp
    pop rbp
    ret
FilePrint ENDP

END
