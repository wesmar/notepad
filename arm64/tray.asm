; ==============================================================================
; NOTEPAD ARM64 - notification area integration
; ==============================================================================
    INCLUDE constants.inc
    INCLUDE globals.inc

    IMPORT LoadIconW
    IMPORT Shell_NotifyIconW
    IMPORT ShowWindow
    IMPORT SetForegroundWindow
    IMPORT GetKeyState
    IMPORT CreatePopupMenu
    IMPORT AppendMenuW
    IMPORT GetCursorPos
    IMPORT TrackPopupMenu
    IMPORT DestroyMenu
    IMPORT PostMessageW
    IMPORT SendMessageW

    AREA |.data|, DATA, READWRITE, ALIGN=3
trayVisible DCD 0,0
trayNid
    DCD NID_SIZE,0
    DCQ 0
    DCD 1,(NIF_MESSAGE+NIF_ICON+NIF_TIP),WM_TRAY,0
    DCQ 0
    DCW 'N','o','t','e','p','a','d',0
    SPACE 112

    AREA |.text|, CODE, READONLY, ALIGN=4
    EXPORT TrayAdd
    EXPORT TrayRemove
    EXPORT TrayOnSysCommand
    EXPORT TrayOnMessage
    EXPORT TrayCleanup

TrayAdd PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,trayVisible
    ADD x9, x9, trayVisible
    LDR w10, [x9]
    CBNZ w10,ta_done
    MOV x0,#0
    MOV w1,#IDI_APPLICATION
    BL LoadIconW
    ADRP x9,trayNid
    ADD x9,x9,trayNid
    STR x0,[x9,#32]
    ADRP x10,hWnd
    ADD x10, x10, hWnd
    LDR x10, [x10]
    STR x10,[x9,#8]
    MOV w0,#NIM_ADD
    MOV x1,x9
    BL Shell_NotifyIconW
    CBZ w0,ta_done
    ADRP x9,trayVisible
    MOV w10,#1
    ADD x9, x9, trayVisible
    STR w10, [x9]
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    MOV w1,#SW_HIDE
    BL ShowWindow
ta_done
    LDP x29,x30,[sp],#16
    RET
TrayAdd ENDP

TrayRemove PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,trayVisible
    ADD x9, x9, trayVisible
    LDR w10, [x9]
    CBZ w10,tr_done
    MOV w0,#NIM_DELETE
    ADRP x1,trayNid
    ADD x1,x1,trayNid
    BL Shell_NotifyIconW
    ADRP x9,trayVisible
    ADD x9, x9, trayVisible
    STR wzr, [x9]
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    MOV w1,#SW_RESTORE
    BL ShowWindow
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    BL SetForegroundWindow
tr_done
    LDP x29,x30,[sp],#16
    RET
TrayRemove ENDP

TrayOnSysCommand PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    AND w9,w0,#0xFFF0
    MOV w10,#SC_MINIMIZE
    CMP w9,w10
    B.NE tos_no
    MOV w0,#VK_SHIFT
    BL GetKeyState
    TBZ w0,#15,tos_no
    BL TrayAdd
    MOV w0,#1
    B tos_done
tos_no
    MOV w0,#0
tos_done
    LDP x29,x30,[sp],#16
    RET
TrayOnSysCommand ENDP

TrayOnMessage PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    SUB sp,sp,#16
    AND w9,w0,#0xFFFF
    MOV w10,#WM_LBUTTONDBLCLK
    CMP w9,w10
    B.EQ tom_restore
    MOV w10,#WM_RBUTTONUP
    CMP w9,w10
    B.NE tom_done
    BL CreatePopupMenu
    MOV x19,x0
    CBZ x19,tom_done
    MOV x0,x19
    MOV w1,#MF_STRING
    MOV w2,#IDM_TRAY_RESTORE
    ADRP x3,MenuTrayRestore
    ADD x3,x3,MenuTrayRestore
    BL AppendMenuW
    MOV x0,x19
    MOV w1,#MF_SEPARATOR
    MOV x2,#0
    MOV x3,#0
    BL AppendMenuW
    MOV x0,x19
    MOV w1,#MF_STRING
    MOV w2,#IDM_TRAY_EXIT
    ADRP x3,MenuTrayExit
    ADD x3,x3,MenuTrayExit
    BL AppendMenuW
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    BL SetForegroundWindow
    MOV x0,sp
    BL GetCursorPos
    MOV x0,x19
    MOV w1,#(TPM_RIGHTBUTTON+TPM_RETURNCMD)
    LDR w2,[sp,#0]
    LDR w3,[sp,#4]
    MOV w4,#0
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x5, [x9]
    MOV x6,#0
    BL TrackPopupMenu
    MOV w20,w0
    MOV x0,x19
    BL DestroyMenu
    CMP w20,#IDM_TRAY_RESTORE
    B.EQ tom_restore
    CMP w20,#IDM_TRAY_EXIT
    B.NE tom_done
    BL TrayRemove
    ADRP x9,hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    MOV w1,#WM_CLOSE
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    B tom_done
tom_restore
    BL TrayRemove
tom_done
    ADD sp,sp,#16
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
TrayOnMessage ENDP

TrayCleanup PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,trayVisible
    ADD x9, x9, trayVisible
    LDR w10, [x9]
    CBZ w10,tc_done
    MOV w0,#NIM_DELETE
    ADRP x1,trayNid
    ADD x1,x1,trayNid
    BL Shell_NotifyIconW
    ADRP x9,trayVisible
    ADD x9, x9, trayVisible
    STR wzr, [x9]
tc_done
    LDP x29,x30,[sp],#16
    RET
TrayCleanup ENDP
    END
