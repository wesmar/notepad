; ==============================================================================
; NOTEPAD ARM64 - edit, find/replace and UI state
; ==============================================================================
    INCLUDE constants.inc
    INCLUDE globals.inc

    IMPORT SendMessageW
    IMPORT PostMessageW
    IMPORT ShowWindow
    IMPORT SetFocus
    IMPORT SetWindowTextW
    IMPORT CheckMenuItem
    IMPORT EnableMenuItem
    IMPORT IsClipboardFormatAvailable
    IMPORT FindTextW
    IMPORT ReplaceTextW
    IMPORT RegisterWindowMessageW
    IMPORT MessageBoxW
    IMPORT lstrcpyW
    IMPORT lstrcatW
    IMPORT lstrlenW
    IMPORT wsprintfW

EM_FINDTEXTEXW          EQU 0x047C
EM_EXSETSEL             EQU 0x0437
EM_SETTARGETDEVICE      EQU 0x0448
SB_SETTEXTW             EQU 0x040B
FR_DOWN                 EQU 1
FR_WHOLEWORD            EQU 2
FR_MATCHCASE            EQU 4
FR_FINDNEXT             EQU 8
FR_REPLACE              EQU 0x10
FR_REPLACEALL           EQU 0x20
FR_DIALOGTERM           EQU 0x40
CF_UNICODETEXT          EQU 13
SW_SHOW                 EQU 5

    AREA |.const|, DATA, READONLY, ALIGN=3
FindMsgName     DCW 'c','o','m','m','d','l','g','_','F','i','n','d','R','e','p','l','a','c','e',0
StatusFormat    DCW 'L','n',' ','%','u',',',' ','C','o','l',' ','%','u',' ',' ',' ','C','h','a','r','s',' ','%','u',0
TitleSuffix     DCW ' ','-',' ','N','o','t','e','p','a','d',0
Star            DCW '*',0
UntitledModified DCW '*','U','n','t','i','t','l','e','d',' ','-',' ','N','o','t','e','p','a','d',0
FindNone        DCW 'C','a','n','n','o','t',' ','f','i','n','d',' ','t','h','e',' ','t','e','x','t','.',0
FindTitle       DCW 'N','o','t','e','p','a','d',0

    AREA |.data|, DATA, READWRITE, ALIGN=3
    EXPORT uFindReplaceMsg
    EXPORT hFindReplaceDlg
uFindReplaceMsg DCD 0,0
hFindReplaceDlg DCQ 0
findFlags       DCD FR_DOWN,0

    AREA |.bss|, DATA, READWRITE, NOINIT, ALIGN=3
findStruct      SPACE 80
findBuffer      SPACE 512
replaceBuffer   SPACE 512
findRange       SPACE 24       ; FINDTEXTEXW: CHARRANGE + ptr + result CHARRANGE
statusBuffer    SPACE 256
titleBuffer     SPACE 1100

    AREA |.text|, CODE, READONLY, ALIGN=4
    EXPORT EditSelectAll
    EXPORT EditWordWrap
    EXPORT EditFind
    EXPORT EditFindNext
    EXPORT EditFindPrev
    EXPORT EditReplace
    EXPORT EditReplaceOne
    EXPORT EditReplaceAll
    EXPORT InitFindReplace
    IMPORT ThemeSetStatusText
    EXPORT UpdateStatusBar
    EXPORT UpdateMenuState
    EXPORT UpdateWindowTitle
    EXPORT ViewStatusBar
    EXPORT ShowAbout
    EXPORT HandleFindReplaceMessage

EditSelectAll PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_SETSEL
    MOV x2,#0
    MOVN x3,#0
    BL SendMessageW
    LDP x29,x30,[sp],#16
    RET
EditSelectAll ENDP

EditWordWrap PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,WordWrap
    ADD x9, x9, WordWrap
    LDR w10, [x9]
    EOR w10,w10,#1
    STR w10, [x9]                ; x9 already points at WordWrap
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_SETTARGETDEVICE
    MOV x2,#0
    CMP w10,#0
    CSET w3,EQ                 ; width 1 disables wrapping, zero enables it
    BL SendMessageW
    BL UpdateMenuState
    LDP x29,x30,[sp],#16
    RET
EditWordWrap ENDP

InitFindReplace PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x0,FindMsgName
    ADD x0,x0,FindMsgName
    BL RegisterWindowMessageW
    ADRP x9,uFindReplaceMsg
    ADD x9, x9, uFindReplaceMsg
    STR w0, [x9]
    ADRP x9,findStruct
    ADD x9,x9,findStruct
    MOV w10,#80
    STR w10,[x9,#0]
    ADRP x10,hWnd
    ADD x10, x10, hWnd
    LDR x10, [x10]
    STR x10,[x9,#8]
    ADRP x10,hInstance
    ADD x10, x10, hInstance
    LDR x10, [x10]
    STR x10,[x9,#16]
    ADRP x10,findFlags
    ADD x10, x10, findFlags
    LDR w10, [x10]
    STR w10,[x9,#24]
    ADRP x10,findBuffer
    ADD x10,x10,findBuffer
    STR x10,[x9,#32]
    ADRP x10,replaceBuffer
    ADD x10,x10,replaceBuffer
    STR x10,[x9,#40]
    MOV w10,#256
    STRH w10,[x9,#48]
    STRH w10,[x9,#50]
    LDP x29,x30,[sp],#16
    RET
InitFindReplace ENDP

EditFind PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,hFindReplaceDlg
    ADD x9, x9, hFindReplaceDlg
    LDR x0, [x9]
    CBNZ x0,ef_focus
    BL InitFindReplace
    ADRP x0,findStruct
    ADD x0,x0,findStruct
    BL FindTextW
    ADRP x9,hFindReplaceDlg
    ADD x9, x9, hFindReplaceDlg
    STR x0, [x9]
    B ef_done
ef_focus
    BL SetFocus
ef_done
    LDP x29,x30,[sp],#16
    RET
EditFind ENDP

EditReplace PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,hFindReplaceDlg
    ADD x9, x9, hFindReplaceDlg
    LDR x0, [x9]
    CBNZ x0,er_focus
    BL InitFindReplace
    ADRP x0,findStruct
    ADD x0,x0,findStruct
    BL ReplaceTextW
    ADRP x9,hFindReplaceDlg
    ADD x9, x9, hFindReplaceDlg
    STR x0, [x9]
    B er_done
er_focus
    BL SetFocus
er_done
    LDP x29,x30,[sp],#16
    RET
EditReplace ENDP

; w0 = 1 for forward, 0 for backward. Returns match start or -1.
FindCore PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    MOV w19,w0
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_GETSEL
    ADRP x2,findRange
    ADD x2,x2,findRange
    ADD x3,x2,#4
    BL SendMessageW
    ADRP x20,findRange
    ADD x20,x20,findRange
    LDR w9,[x20,#0]
    LDR w10,[x20,#4]
    CBZ w19,fc_back
    STR w10,[x20,#0]
    MOV w9,#-1
    STR w9,[x20,#4]
    B fc_range
fc_back
    STR w9,[x20,#0]
    STR wzr,[x20,#4]
fc_range
    ADRP x9,findBuffer
    ADD x9,x9,findBuffer
    STR x9,[x20,#8]
    ADRP x9,findFlags
    ADD x9, x9, findFlags
    LDR w2, [x9]
    AND w2,w2,#(FR_MATCHCASE+FR_WHOLEWORD)
    CBZ w19,fc_flags
    ORR w2,w2,#FR_DOWN
fc_flags
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_FINDTEXTEXW
    MOV x3,x20
    BL SendMessageW
    MOV w19,w0
    CMP w19,#-1
    B.EQ fc_done
    LDR w2,[x20,#16]
    LDR w3,[x20,#20]
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_SETSEL
    BL SendMessageW
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    BL SetFocus
fc_done
    MOV w0,w19
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
FindCore ENDP

EditFindNext PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,findBuffer
    ADD x9,x9,findBuffer
    LDRH w9,[x9]
    CBZ w9,efn_dialog
    MOV w0,#1
    BL FindCore
    CMP w0,#-1
    B.NE efn_done
    BL FindNotFound
    B efn_done
efn_dialog
    BL EditFind
efn_done
    LDP x29,x30,[sp],#16
    RET
EditFindNext ENDP

EditFindPrev PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    MOV w0,#0
    BL FindCore
    CMP w0,#-1
    B.NE efp_done
    BL FindNotFound
efp_done
    LDP x29,x30,[sp],#16
    RET
EditFindPrev ENDP

FindNotFound PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    ADRP x1,FindNone
    ADD x1,x1,FindNone
    ADRP x2,FindTitle
    ADD x2,x2,FindTitle
    MOV w3,#MB_OK
    BL MessageBoxW
    LDP x29,x30,[sp],#16
    RET
FindNotFound ENDP

EditReplaceOne PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_REPLACESEL
    MOV w2,#TRUE
    ADRP x3,replaceBuffer
    ADD x3,x3,replaceBuffer
    BL SendMessageW
    MOV w0,#1
    BL FindCore
    BL UpdateStatusBar
    LDP x29,x30,[sp],#16
    RET
EditReplaceOne ENDP

EditReplaceAll PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    MOV w19,#0
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_SETSEL
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
era_loop
    MOV w0,#1
    BL FindCore
    CMP w0,#-1
    B.EQ era_done
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_REPLACESEL
    MOV w2,#TRUE
    ADRP x3,replaceBuffer
    ADD x3,x3,replaceBuffer
    BL SendMessageW
    ADD w19,w19,#1
    B era_loop
era_done
    BL UpdateStatusBar
    MOV w0,w19
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
EditReplaceAll ENDP

; x0 points to FINDREPLACEW supplied by the registered common-dialog message.
HandleFindReplaceMessage PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    LDR w9,[x0,#24]
    ADRP x10,findFlags
    ADD x10, x10, findFlags
    STR w9, [x10]
    TBNZ w9,#6,hfr_term
    TBNZ w9,#5,hfr_all
    TBNZ w9,#4,hfr_one
    TBNZ w9,#3,hfr_next
    B hfr_done
hfr_term
    ADRP x10,hFindReplaceDlg
    ADD x10, x10, hFindReplaceDlg
    STR xzr, [x10]
    B hfr_done
hfr_all BL EditReplaceAll
    B hfr_done
hfr_one BL EditReplaceOne
    B hfr_done
hfr_next BL EditFindNext
hfr_done
    LDP x29,x30,[sp],#16
    RET
HandleFindReplaceMessage ENDP

UpdateStatusBar PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_GETSEL
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    LSR x19,x0,#16
    AND x19,x19,#0xFFFF
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_LINEFROMCHAR
    MOV x2,x19
    MOV x3,#0
    BL SendMessageW
    ADD w20,w0,#1
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_LINEINDEX
    SUB w2,w20,#1
    MOV x3,#0
    BL SendMessageW
    SUB w19,w19,w0
    ADD w19,w19,#1
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#WM_GETTEXTLENGTH
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    MOV w4,w0
    ADRP x0,statusBuffer
    ADD x0,x0,statusBuffer
    ADRP x1,StatusFormat
    ADD x1,x1,StatusFormat
    MOV w2,w20
    MOV w3,w19
    BL wsprintfW
    ; Routed through the theme module: it copies the text somewhere that
    ; outlives this frame and decides whether the part is owner-drawn.
    ADRP x0,statusBuffer
    ADD x0,x0,statusBuffer
    BL ThemeSetStatusText
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
UpdateStatusBar ENDP

UpdateWindowTitle PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x0,titleBuffer
    ADD x0,x0,titleBuffer
    ADRP x1,EmptyString
    ADD x1,x1,EmptyString
    BL lstrcpyW
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_GETMODIFY
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    CBZ w0,uwt_name
    ADRP x0,titleBuffer
    ADD x0,x0,titleBuffer
    ADRP x1,Star
    ADD x1,x1,Star
    BL lstrcatW
uwt_name
    ADRP x9,OpenFilename
    ADD x9,x9,OpenFilename
    LDRH w10,[x9]
    CBNZ w10,uwt_file
    ADRP x10,hEdit
    ADD x10,x10,hEdit
    LDR x0,[x10]
    MOV w1,#EM_GETMODIFY
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    CBNZ w0,uwt_untitled_modified
    ADRP x1,WindowTitle
    ADD x1,x1,WindowTitle
    B uwt_set_direct
uwt_untitled_modified
    ADRP x1,UntitledModified
    ADD x1,x1,UntitledModified
    B uwt_set_direct
uwt_file
    ADRP x0,titleBuffer
    ADD x0,x0,titleBuffer
    MOV x1,x9
    BL lstrcatW
    ADRP x0,titleBuffer
    ADD x0,x0,titleBuffer
    ADRP x1,TitleSuffix
    ADD x1,x1,TitleSuffix
    BL lstrcatW
    ADRP x1,titleBuffer
    ADD x1,x1,titleBuffer
uwt_set_direct
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    BL SetWindowTextW
    LDP x29,x30,[sp],#16
    RET
UpdateWindowTitle ENDP

UpdateMenuState PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,hMenu
    ADD x9, x9, hMenu
    LDR x0, [x9]
    MOV w1,#IDM_FORMATWORDWRAP
    ADRP x9,WordWrap
    ADD x9, x9, WordWrap
    LDR w9, [x9]
    CMP w9,#0
    MOV w2,#MF_BYCOMMAND
    ORR w10,w2,#MF_CHECKED
    CSEL w2,w10,w2,NE
    BL CheckMenuItem
    ADRP x9,hMenu
    ADD x9, x9, hMenu
    LDR x0, [x9]
    MOV w1,#IDM_VIEWSTATUSBAR
    ADRP x9,StatusBarVisible
    ADD x9, x9, StatusBarVisible
    LDR w9, [x9]
    CMP w9,#0
    MOV w2,#MF_BYCOMMAND
    ORR w10,w2,#MF_CHECKED
    CSEL w2,w10,w2,NE
    BL CheckMenuItem
    LDP x29,x30,[sp],#16
    RET
UpdateMenuState ENDP

ViewStatusBar PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,StatusBarVisible
    ADD x9, x9, StatusBarVisible
    LDR w10, [x9]
    EOR w10,w10,#1
    STR w10, [x9]                ; x9 already points at StatusBarVisible
    ADRP x9,hStatusBar
    ADD x9, x9, hStatusBar
    LDR x0, [x9]
    CMP w10,#0
    MOV w1,#SW_SHOW
    CSEL w1,w1,wzr,NE
    BL ShowWindow
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    MOV w1,#WM_SIZE
    MOV x2,#0
    MOV x3,#0
    BL PostMessageW
    BL UpdateMenuState
    LDP x29,x30,[sp],#16
    RET
ViewStatusBar ENDP

ShowAbout PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    ADRP x1,AboutText
    ADD x1,x1,AboutText
    ADRP x2,AboutTitle
    ADD x2,x2,AboutTitle
    MOV w3,#(MB_OK+MB_ICONINFORMATION)
    BL MessageBoxW
    LDP x29,x30,[sp],#16
    RET
ShowAbout ENDP

    END
