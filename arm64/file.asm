; ==============================================================================
; NOTEPAD ARM64 - Unicode file open/save and print entry points
; ==============================================================================
    INCLUDE constants.inc
    INCLUDE globals.inc

    IMPORT SendMessageW
    IMPORT MessageBoxW
    IMPORT GetOpenFileNameW
    IMPORT GetSaveFileNameW
    IMPORT CreateFileW
    IMPORT GetFileSize
    IMPORT ReadFile
    IMPORT WriteFile
    IMPORT CloseHandle
    IMPORT GetProcessHeap
    IMPORT HeapAlloc
    IMPORT HeapFree
    IMPORT MultiByteToWideChar
    IMPORT lstrcpyW
    IMPORT UpdateWindowTitle
    IMPORT UpdateMenuState
    IMPORT PrintDlgW
    IMPORT StartDocW
    IMPORT StartPage
    IMPORT TextOutW
    IMPORT EndPage
    IMPORT EndDoc
    IMPORT DeleteDC

    AREA |.bss|, DATA, READWRITE, NOINIT, ALIGN=3
ofnOpen     SPACE OFN_SIZE
ofnSave     SPACE OFN_SIZE
ioCount     SPACE 8
printDlg    SPACE 120
docInfo     SPACE 40

    AREA |.text|, CODE, READONLY, ALIGN=4
    EXPORT FileNew
    EXPORT FileOpen
    EXPORT FileSave
    EXPORT FileSaveAs
    EXPORT FilePrint

FileNew PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    BL PromptSave
    CBZ w0,fn_done
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#WM_SETTEXT
    MOV x2,#0
    ADRP x3,EmptyString
    ADD x3,x3,EmptyString
    BL SendMessageW
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_SETMODIFY
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    ADRP x9,OpenFilename
    ADD x9,x9,OpenFilename
    STRH wzr,[x9]
    BL UpdateWindowTitle
    BL UpdateMenuState
fn_done
    LDP x29,x30,[sp],#16
    RET
FileNew ENDP

; Returns 1 when it is safe for the caller to discard the current document.
PromptSave PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_GETMODIFY
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    CBZ w0,ps_yes
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    ADRP x1,SavePromptText
    ADD x1,x1,SavePromptText
    ADRP x2,SavePromptTitle
    ADD x2,x2,SavePromptTitle
    MOV w3,#(MB_YESNOCANCEL+MB_ICONQUESTION)
    BL MessageBoxW
    CMP w0,#IDCANCEL
    B.EQ ps_no
    CMP w0,#IDYES
    B.NE ps_yes
    BL FileSave
    B ps_out
ps_yes
    MOV w0,#1
    B ps_out
ps_no
    MOV w0,#0
ps_out
    LDP x29,x30,[sp],#16
    RET
PromptSave ENDP

InitOfn PROC
    ; x0=structure, x1=file buffer, w2=flags
    MOV x9,x0
    MOV w10,#OFN_SIZE
    STR w10,[x9,#OFN_lStructSize]
    ADRP x10,hWnd
    ADD x10, x10, hWnd
    LDR x10, [x10]
    STR x10,[x9,#OFN_hwndOwner]
    ADRP x10,hInstance
    ADD x10, x10, hInstance
    LDR x10, [x10]
    STR x10,[x9,#OFN_hInstance]
    ADRP x10,FilterText
    ADD x10,x10,FilterText
    STR x10,[x9,#OFN_lpstrFilter]
    STR x1,[x9,#OFN_lpstrFile]
    MOV w10,#260
    STR w10,[x9,#OFN_nMaxFile]
    ADRP x10,FileTitle
    ADD x10,x10,FileTitle
    STR x10,[x9,#OFN_lpstrFileTitle]
    MOV w10,#260
    STR w10,[x9,#OFN_nMaxFileTitle]
    STR w2,[x9,#OFN_Flags]
    ADRP x10,DefExt
    ADD x10,x10,DefExt
    STR x10,[x9,#OFN_lpstrDefExt]
    MOV w10,#1
    STR w10,[x9,#OFN_nFilterIndex]
    RET
InitOfn ENDP

FileOpen PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    STP x21,x22,[sp,#-16]!
    STP x23,x24,[sp,#-16]!
    SUB sp,sp,#32
    STR wzr,[sp,#16]
    BL PromptSave
    CBZ w0,fo_exit
    ADRP x1,OpenFilename
    ADD x1,x1,OpenFilename
    STRH wzr,[x1]
    ADRP x0,ofnOpen
    ADD x0,x0,ofnOpen
    MOV w2,#(OFN_FILEMUSTEXIST+OFN_PATHMUSTEXIST+OFN_HIDEREADONLY)
    BL InitOfn
    ADRP x0,ofnOpen
    ADD x0,x0,ofnOpen
    BL GetOpenFileNameW
    CBZ w0,fo_exit
    ADRP x0,OpenFilename
    ADD x0,x0,OpenFilename
    MOV w1,#GENERIC_READ
    MOV w2,#FILE_SHARE_READ
    MOV x3,#0
    MOV w4,#OPEN_EXISTING
    MOV w5,#FILE_ATTRIBUTE_NORMAL
    MOV x6,#0
    BL CreateFileW
    MOV x19,x0
    CMN x19,#1
    B.EQ fo_exit
    MOV x0,x19
    MOV x1,#0
    BL GetFileSize
    MOV w20,w0
    CBZ w20,fo_empty
    BL GetProcessHeap
    MOV x21,x0
    MOV x0,x21
    MOV w1,#HEAP_ZERO_MEMORY
    ADD w2,w20,#4
    BL HeapAlloc
    MOV x22,x0
    CBZ x22,fo_oom
    MOV x0,x19
    MOV x1,x22
    MOV w2,w20
    ADRP x3,ioCount
    ADD x3,x3,ioCount
    MOV x4,#0
    BL ReadFile
    CBZ w0,fo_free

    ; UTF-16LE BOM can be handed directly to the RichEdit control.
    LDRH w9,[x22]
    MOV w10,#0xFEFF
    CMP w9,w10
    B.NE fo_multibyte
    ADD x23,x22,#2
    B fo_settext

fo_multibyte
    MOV w24,#CP_UTF8
    MOV x10,x22
    MOV w11,w20
    CMP w20,#3
    B.LO fo_probe
    LDR w9,[x22]
    AND w9,w9,#0xFFFFFF
    MOV w12,#0xBBEF
    MOVK w12,#0xBF,LSL #16
    CMP w9,w12
    B.NE fo_probe
    ADD x10,x10,#3
    SUB w11,w11,#3
fo_probe
    MOV w0,w24
    MOV w1,#0
    MOV x2,x10
    MOV w3,w11
    MOV x4,#0
    MOV w5,#0
    STR x10,[sp,#0]
    STR w11,[sp,#8]
    BL MultiByteToWideChar
    CBNZ w0,fo_alloc_wide
    MOV w24,#CP_ACP
    LDR x10,[sp,#0]
    LDR w11,[sp,#8]
    MOV w0,w24
    MOV w1,#0
    MOV x2,x10
    MOV w3,w11
    MOV x4,#0
    MOV w5,#0
    BL MultiByteToWideChar
    CBZ w0,fo_free
fo_alloc_wide
    MOV w23,w0
    STR w23,[sp,#12]
    MOV x0,x21
    MOV w1,#HEAP_ZERO_MEMORY
    ADD w2,w23,#1
    LSL w2,w2,#1
    BL HeapAlloc
    MOV x23,x0
    MOV w9,#1
    STR w9,[sp,#16]
    CBZ x23,fo_free_oom
    LDR x10,[sp,#0]
    LDR w11,[sp,#8]
    MOV w0,w24
    MOV w1,#0
    MOV x2,x10
    MOV w3,w11
    MOV x4,x23
    LDR w5,[sp,#12]
    BL MultiByteToWideChar
    CBZ w0,fo_free_wide
fo_settext
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#WM_SETTEXT
    MOV x2,#0
    MOV x3,x23
    BL SendMessageW
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_SETMODIFY
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    BL UpdateWindowTitle
    BL UpdateMenuState
    LDR w9,[sp,#16]
    CBZ w9,fo_free
fo_free_wide
    MOV x0,x21
    MOV w1,#0
    MOV x2,x23
    BL HeapFree
fo_free
    MOV x0,x21
    MOV w1,#0
    MOV x2,x22
    BL HeapFree
    B fo_close
fo_free_oom
    BL ShowOom
    B fo_free
fo_empty
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#WM_SETTEXT
    MOV x2,#0
    ADRP x3,EmptyString
    ADD x3,x3,EmptyString
    BL SendMessageW
    BL UpdateWindowTitle
    B fo_close
fo_oom
    BL ShowOom
fo_close
    MOV x0,x19
    BL CloseHandle
fo_exit
    ADD sp,sp,#32
    LDP x23,x24,[sp],#16
    LDP x21,x22,[sp],#16
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
FileOpen ENDP

FileSave PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_GETMODIFY
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    CBZ w0,fs_true
    ADRP x9,OpenFilename
    ADD x9,x9,OpenFilename
    LDRH w9,[x9]
    CBNZ w9,fs_have_name
    BL FileSaveAs
    B fs_done
fs_have_name
    ADRP x0,OpenFilename
    ADD x0,x0,OpenFilename
    BL SaveToPath
    B fs_done
fs_true
    MOV w0,#1
fs_done
    LDP x29,x30,[sp],#16
    RET
FileSave ENDP

FileSaveAs PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x1,SaveFilename
    ADD x1,x1,SaveFilename
    ADRP x9,OpenFilename
    ADD x9,x9,OpenFilename
    LDRH w10,[x9]
    CBZ w10,fsa_blank
    MOV x0,x1
    MOV x1,x9
    BL lstrcpyW
fsa_blank
    ADRP x0,ofnSave
    ADD x0,x0,ofnSave
    ADRP x1,SaveFilename
    ADD x1,x1,SaveFilename
    MOV w2,#(OFN_OVERWRITEPROMPT+OFN_PATHMUSTEXIST+OFN_HIDEREADONLY)
    BL InitOfn
    ADRP x0,ofnSave
    ADD x0,x0,ofnSave
    BL GetSaveFileNameW
    CBZ w0,fsa_cancel
    ADRP x0,SaveFilename
    ADD x0,x0,SaveFilename
    BL SaveToPath
    CBZ w0,fsa_done
    ADRP x0,OpenFilename
    ADD x0,x0,OpenFilename
    ADRP x1,SaveFilename
    ADD x1,x1,SaveFilename
    BL lstrcpyW
    BL UpdateWindowTitle
    MOV w0,#1
    B fsa_done
fsa_cancel
    MOV w0,#0
fsa_done
    LDP x29,x30,[sp],#16
    RET
FileSaveAs ENDP

; x0 = UTF-16 path, returns BOOL. Output format matches x64: UTF-16LE+BOM.
SaveToPath PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    STP x21,x22,[sp,#-16]!
    MOV x19,x0
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#WM_GETTEXTLENGTH
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    MOV w20,w0
    BL GetProcessHeap
    MOV x21,x0
    MOV x0,x21
    MOV w1,#HEAP_ZERO_MEMORY
    ADD w2,w20,#2
    LSL w2,w2,#1
    BL HeapAlloc
    MOV x22,x0
    CBZ x22,stp_oom
    MOV w9,#0xFEFF
    STRH w9,[x22]
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#WM_GETTEXT
    ADD w2,w20,#1
    ADD x3,x22,#2
    BL SendMessageW
    MOV x0,x19
    MOV w1,#GENERIC_WRITE
    MOV w2,#0
    MOV x3,#0
    MOV w4,#CREATE_ALWAYS
    MOV w5,#FILE_ATTRIBUTE_NORMAL
    MOV x6,#0
    BL CreateFileW
    MOV x19,x0
    CMN x19,#1
    B.EQ stp_free_fail
    MOV x0,x19
    MOV x1,x22
    LSL w2,w20,#1
    ADD w2,w2,#2
    ADRP x3,ioCount
    ADD x3,x3,ioCount
    MOV x4,#0
    BL WriteFile
    MOV w20,w0
    MOV x0,x19
    BL CloseHandle
    CBZ w20,stp_free_fail
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_SETMODIFY
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    BL UpdateWindowTitle
    BL UpdateMenuState
    MOV w20,#1
    B stp_free
stp_free_fail
    MOV w20,#0
stp_free
    MOV x0,x21
    MOV w1,#0
    MOV x2,x22
    BL HeapFree
    MOV w0,w20
    B stp_done
stp_oom
    BL ShowOom
    MOV w0,#0
stp_done
    LDP x21,x22,[sp],#16
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
SaveToPath ENDP

ShowOom PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    ADRP x1,OutOfMemoryText
    ADD x1,x1,OutOfMemoryText
    ADRP x2,OutOfMemoryTitle
    ADD x2,x2,OutOfMemoryTitle
    MOV w3,#(MB_OK+MB_ICONERROR)
    BL MessageBoxW
    LDP x29,x30,[sp],#16
    RET
ShowOom ENDP

FilePrint PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    STP x21,x22,[sp,#-16]!
    ADRP x19,printDlg
    ADD x19,x19,printDlg
    MOV w9,#120
    STR w9,[x19,#0]
    ADRP x9,hWnd
    ADD x9,x9,hWnd
    LDR x9,[x9]
    STR x9,[x19,#8]
    MOV w9,#0x010C           ; PD_RETURNDC | PD_NOPAGENUMS | PD_NOSELECTION
    STR w9,[x19,#40]
    MOV x0,x19
    BL PrintDlgW
    CBZ w0,fp_done
    LDR x19,[x19,#32]
    ADRP x9,hEdit
    ADD x9,x9,hEdit
    LDR x0,[x9]
    MOV w1,#WM_GETTEXTLENGTH
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    MOV w20,w0
    BL GetProcessHeap
    MOV x21,x0
    MOV x0,x21
    MOV w1,#HEAP_ZERO_MEMORY
    ADD w2,w20,#1
    LSL w2,w2,#1
    BL HeapAlloc
    MOV x22,x0
    CBZ x22,fp_oom
    ADRP x9,hEdit
    ADD x9,x9,hEdit
    LDR x0,[x9]
    MOV w1,#WM_GETTEXT
    ADD w2,w20,#1
    MOV x3,x22
    BL SendMessageW
    ADRP x9,docInfo
    ADD x9,x9,docInfo
    MOV w10,#40
    STR w10,[x9,#0]
    ADRP x10,WindowTitle
    ADD x10,x10,WindowTitle
    STR x10,[x9,#8]
    MOV x0,x19
    MOV x1,x9
    BL StartDocW
    CMP w0,#0
    BLE fp_free
    MOV x0,x19
    BL StartPage
    MOV x0,x19
    MOV w1,#100
    MOV w2,#100
    MOV x3,x22
    MOV w4,w20
    BL TextOutW
    MOV x0,x19
    BL EndPage
    MOV x0,x19
    BL EndDoc
fp_free
    MOV x0,x21
    MOV w1,#0
    MOV x2,x22
    BL HeapFree
    B fp_dc
fp_oom
    BL ShowOom
fp_dc
    MOV x0,x19
    BL DeleteDC
fp_done
    LDP x21,x22,[sp],#16
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
FilePrint ENDP
    END
