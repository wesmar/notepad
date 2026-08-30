;=============================================================================
; NOTEPAD x86 - System Tray (tray.asm)
;=============================================================================
; Shift+Minimise hides the window to the notification area. Double-clicking the
; icon brings it back; right-clicking offers Restore and Exit.
;
; This is the 32-bit counterpart of x64\tray.asm. Same behaviour, same order of
; operations; only the calling convention and the structure layout differ.
;
; WHY SHIFT AND NOT PLAIN MINIMISE:
;   Plain Minimise keeps its ordinary meaning. A window that vanishes from the
;   task bar because someone pressed the usual button is a window they have to
;   go looking for. The shortcut is an addition, never a replacement.
;
; WHY THE ICON IS THE SYSTEM ONE:
;   The resource script carries a version block and a manifest, no icon. Rather
;   than invent one, IDI_APPLICATION is loaded from the system - always present,
;   needs no resource, and costs nothing in the binary.
;
; NOTIFYICONDATAW, V1 form, 152 bytes in 32-bit:
;     [+0]   DWORD  cbSize
;     [+4]   DWORD  hWnd
;     [+8]   DWORD  uID
;     [+12]  DWORD  uFlags
;     [+16]  DWORD  uCallbackMessage
;     [+20]  DWORD  hIcon
;     [+24]  WCHAR  szTip[64]                 -> 128 bytes, ending at 152
;
; Architecture: x86 (32-bit)
; Calling Convention: stdcall
;=============================================================================

.386
.model flat, stdcall
option casemap:none

include data.inc                ; Declarations (EXTERNDEF side, no MAIN_FILE)
include proto.inc               ; Function prototypes

;=============================================================================
; MODULE DATA
;=============================================================================
.data

    ; 1 while the icon is in the notification area and the window is hidden.
    g_trayVisible   dd 0

    tray_nid        dd NID_CBSIZE           ; cbSize
                    dd 0                    ; hWnd, filled in at run time
                    dd 1                    ; uID
                    dd (NIF_MESSAGE + NIF_ICON + NIF_TIP)
                    dd WM_TRAY              ; uCallbackMessage
                    dd 0                    ; hIcon, filled in at run time
                    dw "N","o","t","e","p","a","d",0    ; szTip, 8 of 64 WCHARs
                    db 112 dup (0)          ; remainder of szTip

.code

;-----------------------------------------------------------------------------
; TrayAdd - Put the icon in the notification area and hide the window
;-----------------------------------------------------------------------------
TrayAdd proc
    .if g_trayVisible != 0
        ret                                 ; Already there - nothing to add
    .endif

    ; The system icon: always available, no resource needed
    invoke LoadIconW, 0, IDI_APPLICATION
    mov dword ptr [tray_nid+20], eax        ; hIcon
    mov eax, hWnd
    mov dword ptr [tray_nid+4], eax         ; hWnd

    invoke Shell_NotifyIcon, NIM_ADD, offset tray_nid
    .if eax == 0
        ret                                 ; The shell refused - stay visible
    .endif

    mov g_trayVisible, 1
    invoke ShowWindow, hWnd, SW_HIDE
    ret
TrayAdd endp

;-----------------------------------------------------------------------------
; TrayRemove - Take the icon away and bring the window back
;
; Does nothing when the icon is not there, so it is safe to call from cleanup.
;-----------------------------------------------------------------------------
TrayRemove proc
    .if g_trayVisible == 0
        ret
    .endif

    invoke Shell_NotifyIcon, NIM_DELETE, offset tray_nid
    mov g_trayVisible, 0

    invoke ShowWindow, hWnd, SW_RESTORE
    invoke SetForegroundWindow, hWnd
    ret
TrayRemove endp

;-----------------------------------------------------------------------------
; TrayOnSysCommand - WM_SYSCOMMAND
;
; Returns EAX = 1 when the message was consumed here, 0 to let the default
; handler have it.
;
; The low four bits of wParam are reserved by the system for its own use, so the
; command has to be masked before comparing - a raw compare against SC_MINIMIZE
; misses the message whenever Windows sets any of them.
;-----------------------------------------------------------------------------
TrayOnSysCommand proc wp:DWORD
    LOCAL cmd:DWORD

    mov eax, wp
    and eax, 0FFF0h                         ; Mask off the reserved low bits
    mov cmd, eax

    .if cmd != SC_MINIMIZE
        xor eax, eax
        ret
    .endif

    ; Shift held? GetKeyState reports the pressed state in the high bit.
    invoke GetKeyState, VK_SHIFT
    test ax, 8000h
    jnz TrayOnSysCommand_Hide
    xor eax, eax
    ret

TrayOnSysCommand_Hide:
    invoke TrayAdd
    mov eax, 1                              ; Consumed - no ordinary minimise
    ret
TrayOnSysCommand endp

;-----------------------------------------------------------------------------
; TrayOnMessage - WM_TRAY, the mouse event is in the low word of lParam
;-----------------------------------------------------------------------------
TrayOnMessage proc lp:DWORD
    LOCAL ev:DWORD
    LOCAL hMenuTray:DWORD
    LOCAL chosen:DWORD
    LOCAL pt_x:DWORD
    LOCAL pt_y:DWORD

    mov eax, lp
    and eax, 0FFFFh
    mov ev, eax

    .if ev == WM_LBUTTONDBLCLK
        invoke TrayRemove
        ret
    .endif

    .if ev != WM_RBUTTONUP
        ret
    .endif

    invoke CreatePopupMenu
    .if eax == 0
        ret
    .endif
    mov hMenuTray, eax

    invoke AppendMenu, hMenuTray, MF_STRING, IDM_TRAY_RESTORE, offset MenuTrayRestore
    invoke AppendMenu, hMenuTray, MF_SEPARATOR, 0, 0
    invoke AppendMenu, hMenuTray, MF_STRING, IDM_TRAY_EXIT, offset MenuTrayExit

    ; Required before TrackPopupMenu, otherwise the menu stays open when the
    ; user clicks elsewhere - a documented quirk of tray menus, not a nicety.
    invoke SetForegroundWindow, hWnd

    lea eax, pt_x                           ; POINT is two consecutive DWORDs
    invoke GetCursorPos, eax

    invoke TrackPopupMenu, hMenuTray, TPM_RIGHTBUTTON or TPM_RETURNCMD, \
           pt_x, pt_y, 0, hWnd, 0
    mov chosen, eax

    invoke DestroyMenu, hMenuTray

    ; Clears the foreground state the call above had to establish
    invoke PostMessage, hWnd, 0, 0, 0       ; WM_NULL

    .if chosen == IDM_TRAY_RESTORE
        invoke TrayRemove
    .elseif chosen == IDM_TRAY_EXIT
        ; Restore first, so the ordinary close path can show its save prompt on
        ; a window the user can actually see.
        invoke TrayRemove
        invoke SendMessage, hWnd, WM_CLOSE, 0, 0
    .endif
    ret
TrayOnMessage endp

;-----------------------------------------------------------------------------
; TrayCleanup - Called from WM_DESTROY
;
; An icon left behind outlives the process and sits in the notification area
; until something makes Windows notice the owner is gone.
;-----------------------------------------------------------------------------
TrayCleanup proc
    .if g_trayVisible != 0
        invoke Shell_NotifyIcon, NIM_DELETE, offset tray_nid
        mov g_trayVisible, 0
    .endif
    ret
TrayCleanup endp

end
