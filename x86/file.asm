;=============================================================================
; NOTEPAD x86 - File Module
;=============================================================================
; This module contains file operations: New, Open, Save, Save As, Print
; Handles file encoding detection (UTF-16 BOM, UTF-8 BOM, ANSI) on read
; and UTF-16 LE BOM encoding on write.
;
; Architecture: x86 (32-bit)
; Calling Convention: stdcall
;=============================================================================

.386                            ; Enable 80386 instruction set
.model flat, stdcall            ; Flat memory model, stdcall convention
option casemap:none             ; Case-sensitive symbols

include data.inc                ; Data definitions
include proto.inc               ; Function prototypes

.code                           ; Begin code section

;-----------------------------------------------------------------------------
; FileNew - Create New Document (Ctrl+N)
; Prompts to save if current document is modified, then clears the editor
;-----------------------------------------------------------------------------
FileNew proc
    ; Check if current document has unsaved changes
    invoke SendMessage, hEdit, EM_GETMODIFY, 0, 0
    test eax, eax
    jz FileNew_Clear              ; Not modified, proceed directly

    ; Document modified - ask user what to do
    invoke MessageBox, hWnd, offset SavePromptText, offset SavePromptTitle, MB_YESNOCANCEL or MB_ICONQUESTION
    .if eax == IDYES              ; User wants to save first
        invoke FileSave
        test eax, eax             ; Check if save succeeded
        jz FileNew_Exit           ; Save cancelled/failed - abort new
        jmp FileNew_Clear         ; Save successful - proceed with new
    .elseif eax == IDCANCEL       ; User cancelled the operation
        jmp FileNew_Exit
    .endif                        ; IDNO falls through to clear

FileNew_Clear:
    ; Clear the editor content
    invoke SendMessage, hEdit, WM_SETTEXT, 0, offset EmptyString
    ; Reset modified flag (document is now "clean")
    invoke SendMessage, hEdit, EM_SETMODIFY, FALSE, 0
    ; Clear filename (no file associated)
    mov OpenFilename, 0
    ; Update UI
    invoke UpdateWindowTitle
    invoke UpdateMenuState

FileNew_Exit:
    ret
FileNew endp

;-----------------------------------------------------------------------------
; FileOpen - Open File Dialog and Load File (Ctrl+O)
; Detects file encoding via BOM (Byte Order Mark):
;   - UTF-16 LE BOM (FF FE): Read directly as Unicode
;   - UTF-8 BOM (EF BB BF): Convert UTF-8 to Unicode
;   - No BOM: Try UTF-8 first, fallback to ANSI (system codepage)
;-----------------------------------------------------------------------------
FileOpen proc
    LOCAL hFile:HANDLE            ; File handle
    LOCAL BytesRead:DWORD         ; Bytes actually read from file
    LOCAL FileSize:DWORD          ; Size of file in bytes
    LOCAL hHeap:HANDLE            ; Process heap handle
    LOCAL pFileData:DWORD         ; Pointer to raw file data
    LOCAL pUnicodeData:DWORD      ; Pointer to converted Unicode data
    LOCAL CharsNeeded:DWORD       ; Characters needed for conversion
    LOCAL bom:WORD                ; First 2 bytes (potential UTF-16 BOM)
    LOCAL bom3:DWORD              ; First 3 bytes (potential UTF-8 BOM)
    LOCAL freeUnicode:DWORD       ; Flag: need to free pUnicodeData?

    ; Check for unsaved changes (same as FileNew)
    invoke SendMessage, hEdit, EM_GETMODIFY, 0, 0
    test eax, eax
    jz @F                         ; @@ = anonymous label, @F = forward reference
    invoke MessageBox, hWnd, offset SavePromptText, offset SavePromptTitle, MB_YESNOCANCEL or MB_ICONQUESTION
    .if eax == IDYES
        invoke FileSave
        test eax, eax
        jz FileOpen_Exit
    .elseif eax == IDCANCEL
        jmp FileOpen_Exit
    .endif
    @@:                           ; Anonymous label target

    ;-------------------------------------------------------------------------
    ; Show Open File Dialog
    ; OPENFILENAME structure configures the common dialog
    ;-------------------------------------------------------------------------
    mov OpenFilename, 0           ; Clear filename buffer
    mov OFNOpen.lStructSize, sizeof OPENFILENAME
    mov eax, hWnd
    mov OFNOpen.hwndOwner, eax    ; Parent window
    mov eax, hInstance
    mov OFNOpen.hInstance, eax
    mov OFNOpen.lpstrFilter, offset FilterText  ; File type filter
    mov OFNOpen.lpstrCustomFilter, NULL
    mov OFNOpen.nMaxCustFilter, 0
    mov OFNOpen.nFilterIndex, 1   ; Default to first filter
    mov OFNOpen.lpstrFile, offset OpenFilename  ; Buffer for selected filename
    mov OFNOpen.nMaxFile, 260     ; MAX_PATH
    mov OFNOpen.lpstrFileTitle, offset FileTitle  ; Filename without path
    mov OFNOpen.nMaxFileTitle, 260
    mov OFNOpen.lpstrInitialDir, NULL  ; Use default directory
    mov OFNOpen.lpstrTitle, NULL       ; Use default title
    mov OFNOpen.Flags, OFN_FILEMUSTEXIST or OFN_PATHMUSTEXIST or OFN_HIDEREADONLY
    mov OFNOpen.nFileOffset, 0
    mov OFNOpen.nFileExtension, 0
    mov OFNOpen.lpstrDefExt, offset DefExt  ; Default extension (.txt)
    mov OFNOpen.lCustData, 0
    mov OFNOpen.lpfnHook, NULL
    mov OFNOpen.lpTemplateName, NULL

    ; Show the dialog - returns TRUE if user selected a file
    invoke GetOpenFileName, addr OFNOpen
    test eax, eax
    jz FileOpen_Exit              ; User cancelled

    ;-------------------------------------------------------------------------
    ; Open the file for reading
    ;-------------------------------------------------------------------------
    invoke CreateFile, addr OpenFilename, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL
    cmp eax, INVALID_HANDLE_VALUE
    je FileOpen_Exit              ; Failed to open
    mov hFile, eax

    ; Get file size
    invoke GetFileSize, hFile, NULL
    mov FileSize, eax
    test eax, eax
    jz FileOpen_EmptyFile         ; Handle empty files specially

    ;-------------------------------------------------------------------------
    ; Allocate memory and read file contents
    ;-------------------------------------------------------------------------
    invoke GetProcessHeap
    mov hHeap, eax

    mov eax, FileSize
    add eax, 4                    ; Extra space for null terminator
    invoke HeapAlloc, hHeap, HEAP_ZERO_MEMORY, eax
    test eax, eax
    jz FileOpen_OutOfMemory
    mov pFileData, eax

    ; Read entire file into memory
    invoke ReadFile, hFile, pFileData, FileSize, addr BytesRead, NULL
    test eax, eax
    jz FileOpen_FreeRaw           ; Read failed

    ;-------------------------------------------------------------------------
    ; Detect File Encoding via BOM (Byte Order Mark)
    ; BOM patterns:
    ;   UTF-16 LE: FF FE (0xFEFF in little-endian)
    ;   UTF-8:     EF BB BF (0xBFBBEF as 3-byte int, little-endian)
    ;   No BOM:    Could be UTF-8 without BOM or ANSI
    ;-------------------------------------------------------------------------
    mov freeUnicode, 0            ; Flag: did we allocate pUnicodeData?
    mov eax, pFileData
    mov bom, 0
    mov bom3, 0

    ; Read first 3 bytes for BOM detection
    cmp BytesRead, 3
    jb CheckUTF16BOM              ; File too small for UTF-8 BOM
    mov edx, [eax]                ; Load first 4 bytes
    and edx, 0FFFFFFh             ; Mask to get first 3 bytes
    mov bom3, edx

CheckUTF16BOM:
    cmp BytesRead, 2
    jb TryANSI                    ; File too small for any BOM
    mov dx, [eax]                 ; Load first 2 bytes
    mov bom, dx

    ; Check for UTF-16 LE BOM (0xFEFF)
    cmp dx, 0FEFFh
    jne CheckUTF8BOM

    ; UTF-16 LE: Skip BOM and use data directly
    add eax, 2                    ; Skip 2-byte BOM
    mov pUnicodeData, eax         ; Point to actual Unicode data
    mov eax, BytesRead
    sub eax, 2                    ; Subtract BOM size
    shr eax, 1                    ; Divide by 2 (bytes to chars)
    jmp LoadText

CheckUTF8BOM:
    ; Check for UTF-8 BOM (0xEF 0xBB 0xBF = 0xBFBBEF little-endian)
    mov eax, bom3
    cmp eax, 0BFBBEFh
    jne TryUTF8

    ; UTF-8 with BOM: Skip BOM and convert
    mov eax, pFileData
    add eax, 3                    ; Skip 3-byte BOM
    mov ecx, BytesRead
    sub ecx, 3                    ; Subtract BOM size
    jmp ConvertUTF8

TryUTF8:
    ; No BOM detected - try UTF-8 first (common for modern files)
    mov eax, pFileData
    mov ecx, BytesRead

ConvertUTF8:
    ; First call: get required buffer size (last param = 0)
    push ecx                      ; Save byte count
    invoke MultiByteToWideChar, CP_UTF8, 0, eax, ecx, NULL, 0
    pop ecx
    test eax, eax
    jz TryANSI                    ; UTF-8 conversion failed, try ANSI

    ; Allocate buffer for Unicode conversion
    mov CharsNeeded, eax
    inc eax                       ; +1 for null terminator
    shl eax, 1                    ; * 2 for Unicode (WCHAR = 2 bytes)
    invoke HeapAlloc, hHeap, HEAP_ZERO_MEMORY, eax
    test eax, eax
    jz FileOpen_FreeRaw_OutOfMemory
    mov pUnicodeData, eax
    mov freeUnicode, 1            ; Mark for cleanup

    ; Adjust source pointer if UTF-8 BOM was present
    mov eax, pFileData
    cmp bom3, 0BFBBEFh
    jne DoUTF8Convert
    add eax, 3                    ; Skip BOM
    sub BytesRead, 3

DoUTF8Convert:
    ; Second call: perform actual conversion
    invoke MultiByteToWideChar, CP_UTF8, 0, eax, BytesRead, pUnicodeData, CharsNeeded
    test eax, eax
    jnz LoadText                  ; Success

    ; UTF-8 conversion failed - free buffer and try ANSI
    invoke HeapFree, hHeap, 0, pUnicodeData
    jmp TryANSI

TryANSI:
    ; Fallback: Convert using system ANSI codepage (CP_ACP)
    mov eax, pFileData
    invoke MultiByteToWideChar, CP_ACP, 0, eax, BytesRead, NULL, 0
    test eax, eax
    jz FileOpen_FreeRaw           ; Conversion failed

    mov CharsNeeded, eax
    inc eax
    shl eax, 1
    invoke HeapAlloc, hHeap, HEAP_ZERO_MEMORY, eax
    test eax, eax
    jz FileOpen_FreeRaw_OutOfMemory
    mov pUnicodeData, eax
    mov freeUnicode, 1

    invoke MultiByteToWideChar, CP_ACP, 0, pFileData, BytesRead, pUnicodeData, CharsNeeded
    test eax, eax
    jz FileOpen_FreeRaw

;-------------------------------------------------------------------------
; Load converted text into editor
;-------------------------------------------------------------------------
LoadText:
    invoke SendMessage, hEdit, WM_SETTEXT, 0, pUnicodeData
    invoke SendMessage, hEdit, EM_SETMODIFY, FALSE, 0  ; Mark as unmodified
    invoke UpdateWindowTitle
    invoke UpdateMenuState

    ; Cleanup
    .if freeUnicode != 0
        invoke HeapFree, hHeap, 0, pUnicodeData
    .endif
    invoke HeapFree, hHeap, 0, pFileData
    jmp FileOpen_Close
    
;-------------------------------------------------------------------------
; Error Handlers and Cleanup Labels
;-------------------------------------------------------------------------
FileOpen_FreeRaw_OutOfMemory:
    invoke MessageBox, hWnd, offset OutOfMemoryText, offset OutOfMemoryTitle, MB_OK or MB_ICONERROR

FileOpen_FreeRaw:
    invoke HeapFree, hHeap, 0, pFileData
    jmp FileOpen_Close

FileOpen_EmptyFile:
    ; Handle empty files - just clear the editor
    invoke SendMessage, hEdit, WM_SETTEXT, 0, offset EmptyString
    invoke SendMessage, hEdit, EM_SETMODIFY, FALSE, 0
    invoke UpdateWindowTitle
    invoke UpdateMenuState
    jmp FileOpen_Close

FileOpen_OutOfMemory:
    invoke MessageBox, hWnd, offset OutOfMemoryText, offset OutOfMemoryTitle, MB_OK or MB_ICONERROR

FileOpen_Close:
    invoke CloseHandle, hFile     ; Always close the file handle

FileOpen_Exit:
    ret
FileOpen endp

;-----------------------------------------------------------------------------
; FileSave - Save File (Ctrl+S)
; If no filename, delegates to FileSaveAs
; Saves in UTF-16 LE format with BOM
;-----------------------------------------------------------------------------
FileSave proc
    LOCAL hFile:HANDLE            ; File handle
    LOCAL BytesWritten:DWORD      ; Bytes actually written
    LOCAL TextLength:DWORD        ; Text length in characters
    LOCAL hHeap:HANDLE            ; Process heap handle
    LOCAL pFileData:DWORD         ; Pointer to file data buffer
    LOCAL ByteCount:DWORD         ; Total bytes to write
    LOCAL SaveOk:DWORD            ; 1 only after the file has actually been written

    mov SaveOk, 0

    ; Check if document has been modified
    invoke SendMessage, hEdit, EM_GETMODIFY, 0, 0
    test eax, eax
    jz FileSave_ReturnTrue        ; Not modified, nothing to save

    ; Check if we have a filename
    mov ax, OpenFilename          ; Check first character
    test ax, ax
    jnz FileSave_SaveToFile       ; Have filename, save to it

    ; No filename - show Save As dialog
    invoke FileSaveAs
    test eax, eax
    jz FileSave_Exit              ; User cancelled
    jmp FileSave_ReturnTrue

FileSave_SaveToFile:
    ;-------------------------------------------------------------------------
    ; Save file as UTF-16 LE with BOM
    ; Format: [BOM (2 bytes)][Unicode text (2 bytes per char)]
    ;-------------------------------------------------------------------------

    ; Get text length
    invoke SendMessage, hEdit, WM_GETTEXTLENGTH, 0, 0
    mov TextLength, eax

    ; Allocate buffer: BOM (2) + text (chars * 2) + null (2)
    invoke GetProcessHeap
    mov hHeap, eax

    mov eax, TextLength
    inc eax                       ; +1 for null terminator
    shl eax, 1                    ; * 2 for Unicode
    add eax, 2                    ; + 2 for BOM
    invoke HeapAlloc, hHeap, HEAP_ZERO_MEMORY, eax
    test eax, eax
    jz FileSave_OutOfMemory
    mov pFileData, eax

    ; Write UTF-16 LE BOM (0xFEFF stored as FF FE in little-endian)
    mov eax, pFileData
    mov dx, BOM_UTF16LE           ; 0xFEFF
    mov [eax], dx
    add eax, 2                    ; Point past BOM

    ; Get text from editor
    mov ecx, TextLength
    inc ecx                       ; Include null terminator
    invoke SendMessage, hEdit, WM_GETTEXT, ecx, eax

    ; Create/overwrite the file
    invoke CreateFile, addr OpenFilename, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL
    cmp eax, INVALID_HANDLE_VALUE
    je FileSave_Free              ; Failed to create file
    mov hFile, eax

    ; Calculate byte count: BOM (2) + text (chars * 2)
    mov eax, TextLength
    shl eax, 1                    ; * 2 for Unicode
    add eax, 2                    ; + BOM size
    mov ByteCount, eax

    ; Write to file
    invoke WriteFile, hFile, pFileData, ByteCount, addr BytesWritten, NULL

    ; Mark document as saved (unmodified)
    invoke SendMessage, hEdit, EM_SETMODIFY, FALSE, 0

    invoke CloseHandle, hFile
    invoke UpdateWindowTitle
    invoke UpdateMenuState
    mov SaveOk, 1                 ; write completed - callers may proceed

FileSave_Free:
    invoke HeapFree, hHeap, 0, pFileData
    mov eax, SaveOk               ; 0 when CreateFile failed, 1 after a real write
    ret

FileSave_OutOfMemory:
    invoke MessageBox, hWnd, offset OutOfMemoryText, offset OutOfMemoryTitle, MB_OK or MB_ICONERROR
    jmp FileSave_Exit

FileSave_ReturnTrue:
    mov eax, 1                    ; Return TRUE (success)
    ret

FileSave_Exit:
    xor eax, eax                  ; Return FALSE (failure/cancelled)
    ret
FileSave endp

;-----------------------------------------------------------------------------
; FileSaveAs - Save As Dialog (Ctrl+Shift+S)
; Always shows Save As dialog for filename selection
; Saves in UTF-16 LE format with BOM
;-----------------------------------------------------------------------------
FileSaveAs proc
    LOCAL hFile:HANDLE            ; File handle
    LOCAL BytesWritten:DWORD      ; Bytes actually written
    LOCAL TextLength:DWORD        ; Text length in characters
    LOCAL hHeap:HANDLE            ; Process heap handle
    LOCAL pFileData:DWORD         ; Pointer to file data buffer
    LOCAL ByteCount:DWORD         ; Total bytes to write

    ; Get text content first (before showing dialog)
    invoke SendMessage, hEdit, WM_GETTEXTLENGTH, 0, 0
    mov TextLength, eax

    ; Allocate buffer for BOM + text
    invoke GetProcessHeap
    mov hHeap, eax

    mov eax, TextLength
    inc eax
    shl eax, 1
    add eax, 2
    invoke HeapAlloc, hHeap, HEAP_ZERO_MEMORY, eax
    test eax, eax
    jz FileSaveAs_OutOfMemory
    mov pFileData, eax

    ; Write BOM and get text
    mov eax, pFileData
    mov dx, BOM_UTF16LE
    mov [eax], dx
    add eax, 2

    mov ecx, TextLength
    inc ecx
    invoke SendMessage, hEdit, WM_GETTEXT, ecx, eax

    ;-------------------------------------------------------------------------
    ; Show Save As Dialog
    ; OFN_OVERWRITEPROMPT = ask before overwriting existing file
    ;-------------------------------------------------------------------------
    mov OFNSave.lStructSize, sizeof OPENFILENAME
    mov eax, hWnd
    mov OFNSave.hwndOwner, eax
    mov eax, hInstance
    mov OFNSave.hInstance, eax
    mov OFNSave.lpstrFilter, offset FilterText
    mov OFNSave.lpstrCustomFilter, NULL
    mov OFNSave.nMaxCustFilter, 0
    mov OFNSave.nFilterIndex, 1
    mov OFNSave.lpstrFile, offset SaveFilename  ; Buffer for selected filename
    mov OFNSave.nMaxFile, 260
    mov OFNSave.lpstrFileTitle, offset FileTitle
    mov OFNSave.nMaxFileTitle, 260
    mov OFNSave.lpstrInitialDir, NULL
    mov OFNSave.lpstrTitle, NULL
    mov OFNSave.Flags, OFN_OVERWRITEPROMPT or OFN_PATHMUSTEXIST or OFN_HIDEREADONLY
    mov OFNSave.nFileOffset, 0
    mov OFNSave.nFileExtension, 0
    mov OFNSave.lpstrDefExt, offset DefExt
    mov OFNSave.lCustData, 0
    mov OFNSave.lpfnHook, NULL
    mov OFNSave.lpTemplateName, NULL

    invoke GetSaveFileName, addr OFNSave
    test eax, eax
    jz FileSaveAs_Free            ; User cancelled

    ; Create the file
    invoke CreateFile, addr SaveFilename, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL
    cmp eax, INVALID_HANDLE_VALUE
    je FileSaveAs_Free
    mov hFile, eax

    ; Write data
    mov eax, TextLength
    shl eax, 1
    add eax, 2                    ; BOM + text
    mov ByteCount, eax
    invoke WriteFile, hFile, pFileData, ByteCount, addr BytesWritten, NULL

    ; Mark as unmodified
    invoke SendMessage, hEdit, EM_SETMODIFY, FALSE, 0

    invoke CloseHandle, hFile

    ; Copy SaveFilename to OpenFilename (this is now the current file)
    invoke lstrcpy, addr OpenFilename, addr SaveFilename
    invoke UpdateWindowTitle
    invoke UpdateMenuState

    mov eax, 1                    ; Return TRUE (success)
    jmp FileSaveAs_Exit2

FileSaveAs_Free:
    invoke HeapFree, hHeap, 0, pFileData
    jmp FileSaveAs_Exit           ; Return FALSE

FileSaveAs_OutOfMemory:
    invoke MessageBox, hWnd, offset OutOfMemoryText, offset OutOfMemoryTitle, MB_OK or MB_ICONERROR

FileSaveAs_Exit:
    xor eax, eax                  ; Return FALSE (failure/cancelled)
    ret

FileSaveAs_Exit2:
    invoke HeapFree, hHeap, 0, pFileData
    ret                           ; Return TRUE (EAX already set)
FileSaveAs endp

;-----------------------------------------------------------------------------
; FilePrint - Print Document (Ctrl+P)
; Shows the standard Print dialog and prints the document
; Note: This is a simplified implementation - prints all text on one page
;-----------------------------------------------------------------------------
FilePrint proc
    LOCAL pd:PRINTDLG             ; Print dialog structure
    LOCAL docInfo:DOCINFO         ; Document info for StartDoc
    LOCAL hDC:DWORD               ; Printer device context
    LOCAL TextLength:DWORD        ; Text length
    LOCAL hHeap:HANDLE            ; Process heap handle
    LOCAL pText:DWORD             ; Pointer to text content

    mov hDC, 0                    ; Initialize to NULL

    ;-------------------------------------------------------------------------
    ; Show Print Dialog
    ; PD_RETURNDC = return printer DC in pd.hDC
    ; PD_NOPAGENUMS = disable page range selection
    ; PD_NOSELECTION = disable "selection" radio button
    ;-------------------------------------------------------------------------
    invoke RtlZeroMemory, addr pd, sizeof PRINTDLG
    mov pd.lStructSize, sizeof PRINTDLG
    mov eax, hWnd
    mov pd.hwndOwner, eax
    mov pd.Flags, PD_RETURNDC or PD_NOPAGENUMS or PD_NOSELECTION

    invoke PrintDlg, addr pd
    test eax, eax
    jz FilePrint_Exit             ; User cancelled

    ; Get printer DC from dialog result
    mov eax, pd.hDC
    mov hDC, eax

    ; Get text to print
    invoke SendMessage, hEdit, WM_GETTEXTLENGTH, 0, 0
    mov TextLength, eax
    inc eax
    shl eax, 1                    ; * 2 for Unicode

    invoke GetProcessHeap
    mov hHeap, eax
    mov eax, TextLength
    inc eax
    shl eax, 1
    invoke HeapAlloc, hHeap, HEAP_ZERO_MEMORY, eax
    test eax, eax
    jz FilePrint_OutOfMemory
    mov pText, eax

    mov eax, TextLength
    inc eax
    invoke SendMessage, hEdit, WM_GETTEXT, eax, pText

    ;-------------------------------------------------------------------------
    ; Print the Document
    ; Standard GDI printing sequence: StartDoc -> StartPage -> Draw -> EndPage -> EndDoc
    ;-------------------------------------------------------------------------
    invoke RtlZeroMemory, addr docInfo, sizeof DOCINFO
    mov docInfo.cbSize, sizeof DOCINFO
    mov eax, offset WindowTitle
    mov docInfo.lpszDocName, eax  ; Document name shown in print queue

    ; Start the print job
    invoke StartDoc, hDC, addr docInfo
    cmp eax, 0
    jle FilePrint_Free            ; StartDoc failed

    ; Print the text (simplified: all on one page at position 100,100)
    invoke StartPage, hDC
    invoke TextOut, hDC, 100, 100, pText, TextLength  ; Draw text at (100,100)
    invoke EndPage, hDC
    invoke EndDoc, hDC

FilePrint_Free:
    invoke HeapFree, hHeap, 0, pText
    jmp FilePrint_DeleteDC

FilePrint_OutOfMemory:
    invoke MessageBox, hWnd, offset OutOfMemoryText, offset OutOfMemoryTitle, MB_OK or MB_ICONERROR

FilePrint_DeleteDC:
    ; Clean up printer DC
    .if hDC != 0
        invoke DeleteDC, hDC
    .endif

FilePrint_Exit:
    ret
FilePrint endp

end                               ; End of source file
