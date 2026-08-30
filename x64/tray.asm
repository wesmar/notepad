;=============================================================================
; NOTEPAD x64 - System Tray (tray.asm)
;=============================================================================
; Shift+Minimise hides the window to the notification area. Double-clicking the
; icon brings it back; right-clicking offers Restore and Exit.
;
; WHY SHIFT AND NOT PLAIN MINIMISE:
;   Plain Minimise keeps its ordinary meaning. A window that vanishes from the
;   task bar because someone pressed the usual button is a window they have to
;   go looking for. The shortcut is an addition, never a replacement.
;
; WHY THE ICON IS THE SYSTEM ONE:
;   The resource script carries a version block and a manifest, no icon. Rather
;   than invent one, IDI_APPLICATION is loaded from the system - it is always
;   present, needs no resource, and costs nothing in the binary.
;
; NOTIFYICONDATAW:
;   The V1 form is used deliberately, 168 bytes on x64. It is the size every
;   Windows since 2000 accepts, and nothing here needs a field beyond it.
;
;     [+0]   DWORD  cbSize
;     [+4]   DWORD  (padding to align the handle)
;     [+8]   QWORD  hWnd
;     [+16]  DWORD  uID
;     [+20]  DWORD  uFlags
;     [+24]  DWORD  uCallbackMessage
;     [+28]  DWORD  (padding)
;     [+32]  QWORD  hIcon
;     [+40]  WCHAR  szTip[64]                 -> 128 bytes, ending at 168
;
; Architecture: x86-64 (AMD64)
; Calling Convention: Microsoft x64 ABI
;=============================================================================

INCLUDE data.inc                ; Data definitions (EXTERNDEF side, no MAIN_FILE)
INCLUDE proto.inc               ; Function prototypes and Win64 API declarations

;=============================================================================
; MODULE DATA
;=============================================================================
.DATA

    ; 1 while the icon is in the notification area and the window is hidden.
    g_trayVisible   dd 0

    ALIGN 8
    tray_nid        dd NID_CBSIZE           ; cbSize
                    dd 0                    ; padding
                    dq 0                    ; hWnd, filled in at run time
                    dd 1                    ; uID
                    dd (NIF_MESSAGE + NIF_ICON + NIF_TIP)
                    dd WM_TRAY              ; uCallbackMessage
                    dd 0                    ; padding
                    dq 0                    ; hIcon, filled in at run time
                    dw "N","o","t","e","p","a","d",0    ; szTip, 8 of 64 WCHARs
                    db 112 dup (0)          ; remainder of szTip

.CODE

;-----------------------------------------------------------------------------
; TrayAdd - Put the icon in the notification area and hide the window
;-----------------------------------------------------------------------------
TrayAdd PROC
    LOCAL hIcon:QWORD

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 30h

    cmp g_trayVisible, 0
    jne @@Done                    ; Already there - nothing to add

    ; The system icon: always available, no resource needed
    xor rcx, rcx
    mov edx, IDI_APPLICATION
    call LoadIconW
    mov hIcon, rax

    lea rcx, tray_nid
    mov rax, hWnd
    mov QWORD PTR [rcx+8], rax
    mov rax, hIcon
    mov QWORD PTR [rcx+32], rax

    mov ecx, NIM_ADD
    lea rdx, tray_nid
    call Shell_NotifyIconW
    test eax, eax
    jz @@Done                     ; The shell refused - leave the window visible

    mov g_trayVisible, 1
    mov rcx, hWnd
    mov edx, SW_HIDE
    call ShowWindow

@@Done:
    mov rsp, rbp
    pop rbp
    ret
TrayAdd ENDP

;-----------------------------------------------------------------------------
; TrayRemove - Take the icon away and bring the window back
;
; Does nothing when the icon is not there, so it is safe to call from cleanup.
;-----------------------------------------------------------------------------
TrayRemove PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 30h

    cmp g_trayVisible, 0
    je @@Done

    mov ecx, NIM_DELETE
    lea rdx, tray_nid
    call Shell_NotifyIconW
    mov g_trayVisible, 0

    mov rcx, hWnd
    mov edx, SW_RESTORE
    call ShowWindow
    mov rcx, hWnd
    call SetForegroundWindow

@@Done:
    mov rsp, rbp
    pop rbp
    ret
TrayRemove ENDP

;-----------------------------------------------------------------------------
; TrayOnSysCommand - WM_SYSCOMMAND, RCX = wParam
;
; Returns EAX = 1 when the message was consumed here, 0 to let the default
; handler have it.
;
; The low four bits of wParam are reserved by the system for its own use, so the
; command has to be masked before comparing - a raw compare against SC_MINIMIZE
; misses the message whenever Windows sets any of them.
;-----------------------------------------------------------------------------
TrayOnSysCommand PROC
    LOCAL cmd:DWORD

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 30h

    mov eax, ecx
    and eax, 0FFF0h               ; Mask off the system's reserved low bits
    mov cmd, eax

    cmp cmd, SC_MINIMIZE
    jne @@NotOurs

    ; Shift held? GetKeyState reports the pressed state in the high bit.
    mov ecx, VK_SHIFT
    call GetKeyState
    test ax, 8000h
    jz @@NotOurs

    call TrayAdd
    mov eax, 1                    ; Consumed - no ordinary minimise
    jmp @@Done

@@NotOurs:
    xor eax, eax

@@Done:
    mov rsp, rbp
    pop rbp
    ret
TrayOnSysCommand ENDP

;-----------------------------------------------------------------------------
; TrayOnMessage - WM_TRAY, RCX = lParam (the mouse event is in its low word)
;-----------------------------------------------------------------------------
TrayOnMessage PROC
    LOCAL ev:DWORD
    LOCAL hMenuTray:QWORD
    LOCAL chosen:DWORD
    LOCAL pt_x:DWORD
    LOCAL pt_y:DWORD

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 50h

    movzx eax, cx
    mov ev, eax

    cmp ev, WM_LBUTTONDBLCLK
    jne @@RightButton
    call TrayRemove
    jmp @@Done

@@RightButton:
    cmp ev, WM_RBUTTONUP
    jne @@Done

    call CreatePopupMenu
    test rax, rax
    jz @@Done
    mov hMenuTray, rax

    mov rcx, hMenuTray
    mov edx, MF_STRING
    mov r8d, IDM_TRAY_RESTORE
    lea r9, MenuTrayRestore
    call AppendMenu

    mov rcx, hMenuTray
    mov edx, MF_SEPARATOR
    xor r8d, r8d
    xor r9d, r9d
    call AppendMenu

    mov rcx, hMenuTray
    mov edx, MF_STRING
    mov r8d, IDM_TRAY_EXIT
    lea r9, MenuTrayExit
    call AppendMenu

    ; Required before TrackPopupMenu, otherwise the menu stays open when the
    ; user clicks elsewhere - a documented quirk of tray menus, not a nicety.
    mov rcx, hWnd
    call SetForegroundWindow

    lea rcx, pt_x                 ; POINT is two consecutive DWORDs
    call GetCursorPos

    ; TrackPopupMenu(hMenu, flags, x, y, 0, hWnd, NULL)
    mov QWORD PTR [rsp+30h], 0    ; prcRect
    mov rax, hWnd
    mov QWORD PTR [rsp+28h], rax  ; hWnd
    mov DWORD PTR [rsp+20h], 0    ; nReserved
    mov r9d, pt_y
    mov r8d, pt_x
    mov edx, TPM_RIGHTBUTTON or TPM_RETURNCMD
    mov rcx, hMenuTray
    call TrackPopupMenu
    mov chosen, eax

    mov rcx, hMenuTray
    call DestroyMenu

    ; Clears the foreground state the call above had to establish
    mov rcx, hWnd
    xor edx, edx                  ; WM_NULL
    xor r8d, r8d
    xor r9d, r9d
    call PostMessageW

    cmp chosen, IDM_TRAY_RESTORE
    jne @@CheckExit
    call TrayRemove
    jmp @@Done

@@CheckExit:
    cmp chosen, IDM_TRAY_EXIT
    jne @@Done
    ; Restore first, so the ordinary close path can show its save prompt on a
    ; window the user can actually see.
    call TrayRemove
    mov rcx, hWnd
    mov edx, WM_CLOSE
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage

@@Done:
    mov rsp, rbp
    pop rbp
    ret
TrayOnMessage ENDP

;-----------------------------------------------------------------------------
; TrayCleanup - Called from WM_DESTROY
;
; An icon left behind outlives the process and sits in the notification area
; until something makes Windows notice the owner is gone.
;-----------------------------------------------------------------------------
TrayCleanup PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 30h

    cmp g_trayVisible, 0
    je @@Done
    mov ecx, NIM_DELETE
    lea rdx, tray_nid
    call Shell_NotifyIconW
    mov g_trayVisible, 0

@@Done:
    mov rsp, rbp
    pop rbp
    ret
TrayCleanup ENDP

END
