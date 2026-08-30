;=============================================================================
; NOTEPAD x64 - Main Module
;=============================================================================
; This is the 64-bit version of the Notepad clone. Key differences from x86:
;
; CALLING CONVENTION (Microsoft x64 ABI):
;   - First 4 integer/pointer args: RCX, RDX, R8, R9 (not pushed on stack)
;   - Floating point args: XMM0-XMM3
;   - Additional args: pushed on stack (right to left)
;   - Return value: RAX (64-bit) or EAX (32-bit)
;   - Caller must reserve 32 bytes "shadow space" on stack for callee
;   - Stack must be 16-byte aligned before CALL instruction
;   - Volatile registers (caller-saved): RAX, RCX, RDX, R8-R11
;   - Non-volatile (callee-saved): RBX, RBP, RDI, RSI, R12-R15
;
; STACK FRAME SETUP (typical pattern):
;   push rbp              ; Save base pointer
;   mov rbp, rsp          ; Set up frame pointer
;   and rsp, -16          ; Align stack to 16 bytes
;   sub rsp, XXXh         ; Reserve space for locals + shadow space
;
; Architecture: x86-64 (AMD64)
;=============================================================================

MAIN_FILE equ 1                 ; Flag for conditional includes
INCLUDE data.inc                ; Data definitions
INCLUDE proto.inc               ; Function prototypes and Win64 API declarations

.CODE                           ; Begin code section

;-----------------------------------------------------------------------------
; Program Entry Point (64-bit)
; Sets up stack frame and calls WinMain
;-----------------------------------------------------------------------------
start PROC
    push rbp                    ; Save caller's base pointer
    mov rbp, rsp                ; Establish our frame pointer
    and rsp, -16                ; Align stack to 16-byte boundary (required by ABI)
    sub rsp, 20h                ; Reserve 32 bytes shadow space (4 x 8 bytes)

    ; GetModuleHandle(NULL) - get our module handle
    ; x64: first param in RCX
    xor ecx, ecx                ; RCX = NULL (xor ecx clears full RCX due to implicit zero-extension)
    call GetModuleHandle
    mov hInstance, rax          ; Return value in RAX (64-bit pointer)

    ; GetCommandLine() - no parameters
    call GetCommandLine
    mov CommandLine, rax        ; Store command line pointer

    ; Call our WinMain
    call WinMain

    ; ExitProcess(exit_code)
    mov ecx, eax                ; Exit code from WinMain (32-bit value)
    call ExitProcess
start ENDP

;-----------------------------------------------------------------------------
; WinMain - Application Main Function (64-bit)
; Initializes window class, creates window, runs message loop
;-----------------------------------------------------------------------------
WinMain PROC
    ; LOCAL variables are accessed via RBP-relative addressing
    ; In x64, pointers and handles are 64-bit (QWORD)
    LOCAL wc:WNDCLASSEX           ; Window class structure
    LOCAL wm:MSG                  ; Message structure
    LOCAL hFileMenu:QWORD         ; 64-bit handle to File menu
    LOCAL hEditMenu:QWORD         ; 64-bit handle to Edit menu
    LOCAL hFormatMenu:QWORD       ; 64-bit handle to Format menu
    LOCAL hViewMenu:QWORD         ; 64-bit handle to View menu
    LOCAL hThemeMenu:QWORD        ; 64-bit handle to the View -> Theme submenu
    LOCAL hHelpMenu:QWORD         ; 64-bit handle to Help menu

    ; Standard x64 prologue
    push rbp
    mov rbp, rsp
    and rsp, -16                  ; 16-byte alignment
    sub rsp, 400h                 ; Reserve stack space (locals + shadow + extra)

    ; Initialize filename buffers
    mov word ptr SaveFilename, 0
    mov word ptr OpenFilename, 0

    ;-------------------------------------------------------------------------
    ; Load RichEdit Library
    ; LEA loads the effective address (pointer to string)
    ;-------------------------------------------------------------------------
    lea rcx, RichEditLib          ; RCX = first parameter (pointer to DLL name)
    call LoadLibrary
    mov hRichEdit, rax            ; Store 64-bit handle
    test rax, rax                 ; Check for NULL
    jz WinMain_Exit

    ;-------------------------------------------------------------------------
    ; Register Window Class
    ; Note: In x64, pointers in structures are 64-bit (QWORD)
    ;-------------------------------------------------------------------------
    mov wc.cbSize, sizeof WNDCLASSEX
    mov wc.style, CS_HREDRAW or CS_VREDRAW
    lea rax, WndProc              ; Get 64-bit address of window procedure
    mov wc.lpfnWndProc, rax       ; Store as 64-bit pointer
    mov wc.cbClsExtra, NULL
    mov wc.cbWndExtra, NULL
    mov rax, hInstance
    mov wc.hInstance, rax
    mov wc.hbrBackground, COLOR_WINDOW+1
    lea rax, ClassName            ; LEA for 64-bit address
    mov wc.lpszClassName, rax
    mov wc.hIcon, NULL
    mov wc.hIconSm, NULL
    mov wc.hCursor, NULL
    mov wc.lpszMenuName, NULL

    ; LoadIcon(NULL, IDI_APPLICATION)
    ; x64 params: RCX=hInstance, RDX=lpIconName
    xor ecx, ecx                  ; NULL = use system icon
    mov edx, IDI_APPLICATION      ; Standard application icon
    call LoadIcon
    mov wc.hIcon, rax
    mov wc.hIconSm, rax

    ; LoadCursor(NULL, IDC_ARROW)
    xor ecx, ecx
    mov edx, IDC_ARROW
    call LoadCursor
    mov wc.hCursor, rax

    ; RegisterClassEx(&wc)
    lea rcx, wc                   ; RCX = pointer to WNDCLASSEX
    call RegisterClassEx
    test eax, eax                 ; Returns ATOM (16-bit) or 0
    jz WinMain_Exit

    ; Register custom message for Find/Replace dialog
    lea rcx, FindReplaceMsgStr
    call RegisterWindowMessage
    mov uFindReplaceMsg, eax

    ;-------------------------------------------------------------------------
    ; Create Menu Bar and Popup Menus (x64 calling convention)
    ; Parameters: RCX, RDX, R8, R9, then stack (with 32-byte shadow space)
    ;-------------------------------------------------------------------------
    call CreateMenu               ; No parameters
    mov hMenu, rax                ; 64-bit handle

    ; Create File menu and add items
    ; AppendMenu(hMenu, uFlags, uIDNewItem, lpNewItem)
    ; Params: RCX=hMenu, RDX=uFlags, R8=uIDNewItem, R9=lpNewItem
    call CreatePopupMenu
    mov hFileMenu, rax
    mov rcx, hFileMenu            ; RCX = menu handle
    mov edx, MF_STRING            ; RDX = flags (32-bit is fine, zero-extended)
    mov r8d, IDM_FILENEW          ; R8 = command ID
    lea r9, MenuNew               ; R9 = pointer to menu text
    call AppendMenu
    mov rcx, hFileMenu
    mov edx, MF_STRING
    mov r8d, IDM_FILEOPEN
    lea r9, MenuOpen
    call AppendMenu
    mov rcx, hFileMenu
    mov edx, MF_STRING
    mov r8d, IDM_FILESAVE
    lea r9, MenuSave
    call AppendMenu
    mov rcx, hFileMenu
    mov edx, MF_STRING
    mov r8d, IDM_FILESAVEAS
    lea r9, MenuSaveAs
    call AppendMenu
    mov rcx, hFileMenu
    mov edx, MF_SEPARATOR
    xor r8d, r8d
    xor r9d, r9d
    call AppendMenu
    mov rcx, hFileMenu
    mov edx, MF_STRING
    mov r8d, IDM_FILEPRINT
    lea r9, MenuPrint
    call AppendMenu
    mov rcx, hFileMenu
    mov edx, MF_SEPARATOR
    xor r8d, r8d
    xor r9d, r9d
    call AppendMenu
    mov rcx, hFileMenu
    mov edx, MF_STRING
    mov r8d, IDM_FILEEXIT
    lea r9, MenuExit
    call AppendMenu
    mov rcx, hMenu
    mov edx, MF_POPUP
    mov r8, hFileMenu
    lea r9, MenuFile
    call AppendMenu

    call CreatePopupMenu
    mov hEditMenu, rax
    mov rcx, hEditMenu
    mov edx, MF_STRING
    mov r8d, IDM_EDITUNDO
    lea r9, MenuUndo
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_SEPARATOR
    xor r8d, r8d
    xor r9d, r9d
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_STRING
    mov r8d, IDM_EDITCUT
    lea r9, MenuCut
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_STRING
    mov r8d, IDM_EDITCOPY
    lea r9, MenuCopy
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_STRING
    mov r8d, IDM_EDITPASTE
    lea r9, MenuPaste
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_STRING
    mov r8d, IDM_EDITDELETE
    lea r9, MenuDelete
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_SEPARATOR
    xor r8d, r8d
    xor r9d, r9d
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_STRING
    mov r8d, IDM_EDITFIND
    lea r9, MenuFind
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_STRING
    mov r8d, IDM_EDITFINDNEXT
    lea r9, MenuFindNext
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_STRING
    mov r8d, IDM_EDITFINDPREV
    lea r9, MenuFindPrev
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_STRING
    mov r8d, IDM_EDITREPLACE
    lea r9, MenuReplace
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_SEPARATOR
    xor r8d, r8d
    xor r9d, r9d
    call AppendMenu
    mov rcx, hEditMenu
    mov edx, MF_STRING
    mov r8d, IDM_EDITSELECTALL
    lea r9, MenuSelectAll
    call AppendMenu
    mov rcx, hMenu
    mov edx, MF_POPUP
    mov r8, hEditMenu
    lea r9, MenuEdit
    call AppendMenu

    call CreatePopupMenu
    mov hFormatMenu, rax
    mov rcx, hFormatMenu
    mov edx, MF_STRING
    mov r8d, IDM_FORMATWORDWRAP
    lea r9, MenuWordWrap
    call AppendMenu
    mov rcx, hMenu
    mov edx, MF_POPUP
    mov r8, hFormatMenu
    lea r9, MenuFormat
    call AppendMenu

    call CreatePopupMenu
    mov hViewMenu, rax
    mov rcx, hViewMenu
    mov edx, MF_STRING
    mov r8d, IDM_VIEWSTATUSBAR
    lea r9, MenuStatusBar
    call AppendMenu

    ; View -> Theme: three mutually exclusive items. The bullet is placed by
    ; ThemeUpdateMenu, which UpdateMenuState calls on every WM_INITMENUPOPUP.
    call CreatePopupMenu
    mov hThemeMenu, rax
    mov rcx, hThemeMenu
    mov edx, MF_STRING
    mov r8d, IDM_VIEWTHEMESYSTEM
    lea r9, MenuThemeSystem
    call AppendMenu
    mov rcx, hThemeMenu
    mov edx, MF_STRING
    mov r8d, IDM_VIEWTHEMELIGHT
    lea r9, MenuThemeLight
    call AppendMenu
    mov rcx, hThemeMenu
    mov edx, MF_STRING
    mov r8d, IDM_VIEWTHEMEDARK
    lea r9, MenuThemeDark
    call AppendMenu
    mov rcx, hViewMenu
    mov edx, MF_POPUP
    mov r8, hThemeMenu
    lea r9, MenuTheme
    call AppendMenu

    mov rcx, hMenu
    mov edx, MF_POPUP
    mov r8, hViewMenu
    lea r9, MenuView
    call AppendMenu

    call CreatePopupMenu
    mov hHelpMenu, rax
    mov rcx, hHelpMenu
    mov edx, MF_STRING
    mov r8d, IDM_HELPABOUT
    lea r9, MenuAbout
    call AppendMenu
    mov rcx, hMenu
    mov edx, MF_POPUP
    mov r8, hHelpMenu
    lea r9, MenuHelp
    call AppendMenu

    mov rcx, hMenu
    mov edx, IDM_VIEWSTATUSBAR
    mov r8d, MF_BYCOMMAND or MF_CHECKED
    call CheckMenuItem
    mov rcx, hMenu
    mov edx, IDM_FORMATWORDWRAP
    mov r8d, MF_BYCOMMAND or MF_CHECKED
    call CheckMenuItem

    mov ecx, SM_CXSCREEN
    call GetSystemMetrics
    sub eax, 800
    shr eax, 1
    mov x, eax

    mov ecx, SM_CYSCREEN
    call GetSystemMetrics
    sub eax, 600
    shr eax, 1
    mov y, eax

    ;-------------------------------------------------------------------------
    ; Editor font - built BEFORE the main window.
    ; CreateWindowEx below raises WM_CREATE, and that handler hands hFont to
    ; the RichEdit control. Building the font afterwards passed a null handle
    ; and left the editor on the system default face.
    ; There is no window to ask about DPI yet, so this uses the system value;
    ; ThemeApply corrects it below once the window exists.
    ;-------------------------------------------------------------------------
    call ThemeInitFont

    ;-------------------------------------------------------------------------
    ; CreateWindowEx - Parameters beyond the first 4 go on stack
    ; x64 Stack Layout (after shadow space at RSP+0 to RSP+1F):
    ;   [RSP+20h] = x position (5th param)
    ;   [RSP+28h] = y position (6th param)
    ;   [RSP+30h] = width (7th param)
    ;   [RSP+38h] = height (8th param)
    ;   [RSP+40h] = hWndParent (9th param) - QWORD for handles
    ;   [RSP+48h] = hMenu (10th param)
    ;   [RSP+50h] = hInstance (11th param)
    ;   [RSP+58h] = lpParam (12th param)
    ;
    ; Note: Shadow space (32 bytes) is always reserved but not used for our args
    ;-------------------------------------------------------------------------
    xor ecx, ecx                  ; RCX = dwExStyle (0 = no extended style)
    lea rdx, ClassName            ; RDX = lpClassName
    lea r8, WindowTitle           ; R8 = lpWindowName
    mov r9d, WS_OVERLAPPEDWINDOW  ; R9 = dwStyle
    ; Remaining parameters on stack (after 32-byte shadow space)
    mov eax, x
    mov DWORD PTR [rsp+20h], eax  ; x position
    mov eax, y
    mov DWORD PTR [rsp+28h], eax  ; y position
    mov DWORD PTR [rsp+30h], 800  ; nWidth
    mov DWORD PTR [rsp+38h], 600  ; nHeight
    mov QWORD PTR [rsp+40h], NULL ; hWndParent (64-bit NULL)
    mov rax, hMenu
    mov QWORD PTR [rsp+48h], rax  ; hMenu (64-bit handle)
    mov rax, hInstance
    mov QWORD PTR [rsp+50h], rax  ; hInstance (64-bit handle)
    mov QWORD PTR [rsp+58h], NULL ; lpParam
    call CreateWindowEx
    mov hWnd, rax                 ; Store 64-bit window handle
    test rax, rax
    jz WinMain_Exit

    ; Title bar, backdrop and editor colours in one pass
    call ThemeApply

    mov rcx, hWnd
    mov edx, SW_SHOWDEFAULT
    call ShowWindow
    mov rcx, hWnd
    call UpdateWindow
    call UpdateStatusBar

;-----------------------------------------------------------------------------
; Message Pump Loop (x64)
; GetMessage: RCX=lpMsg, RDX=hWnd, R8=wMsgFilterMin, R9=wMsgFilterMax
;-----------------------------------------------------------------------------
WinMain_MessageLoop:
    lea rcx, wm                   ; Pointer to MSG structure
    xor edx, edx                  ; NULL = all windows
    xor r8d, r8d                  ; 0 = no filter min
    xor r9d, r9d                  ; 0 = no filter max
    call GetMessage
    test eax, eax                 ; 0 = WM_QUIT
    jz WinMain_Exit
    cmp eax, -1                   ; -1 = error
    je WinMain_Exit

    ; Check if Find/Replace dialog needs the message
    mov rax, hFindReplaceDlg      ; 64-bit handle
    test rax, rax
    jz @@SkipDialog
    mov rcx, hFindReplaceDlg
    lea rdx, wm
    call IsDialogMessage
    test eax, eax
    jnz WinMain_MessageLoop       ; Dialog handled it
@@SkipDialog:

    ; Check for keyboard shortcuts
    mov eax, wm.message
    cmp eax, WM_KEYDOWN
    jne NormalMsg
    mov rax, wm.wParam            ; 64-bit wParam contains virtual key code
    cmp eax, VK_A
    je HandleCtrlA
    cmp eax, VK_N
    je HandleCtrlN
    cmp eax, VK_F
    je HandleCtrlF
    cmp eax, VK_H
    je HandleCtrlH
    cmp eax, VK_F3
    je HandleF3
    cmp eax, VK_O
    je HandleCtrlO
    cmp eax, VK_S
    je HandleCtrlS
    cmp eax, VK_P
    je HandleCtrlP
    jmp NormalMsg

HandleCtrlA:
    mov ecx, VK_CONTROL
    call GetKeyState
    test ax, 8000h
    jz NormalMsg
    mov ecx, VK_MENU
    call GetKeyState
    test ax, 8000h
    jnz NormalMsg
    call EditSelectAll
    jmp WinMain_MessageLoop

HandleCtrlN:
    mov ecx, VK_CONTROL
    call GetKeyState
    test ax, 8000h
    jz NormalMsg
    mov ecx, VK_MENU
    call GetKeyState
    test ax, 8000h
    jnz NormalMsg
    call FileNew
    jmp WinMain_MessageLoop

HandleCtrlF:
    mov ecx, VK_CONTROL
    call GetKeyState
    test ax, 8000h
    jz NormalMsg
    mov ecx, VK_MENU
    call GetKeyState
    test ax, 8000h
    jnz NormalMsg
    call EditFind
    jmp WinMain_MessageLoop

HandleCtrlH:
    mov ecx, VK_CONTROL
    call GetKeyState
    test ax, 8000h
    jz NormalMsg
    mov ecx, VK_MENU
    call GetKeyState
    test ax, 8000h
    jnz NormalMsg
    call EditReplace
    jmp WinMain_MessageLoop

HandleF3:
    mov ecx, VK_SHIFT
    call GetKeyState
    test ax, 8000h
    jnz DoFindPrev
    call EditFindNext
    jmp WinMain_MessageLoop
DoFindPrev:
    call EditFindPrev
    jmp WinMain_MessageLoop

HandleCtrlO:
    mov ecx, VK_CONTROL
    call GetKeyState
    test ax, 8000h
    jz NormalMsg
    mov ecx, VK_MENU
    call GetKeyState
    test ax, 8000h
    jnz NormalMsg
    call FileOpen
    jmp WinMain_MessageLoop

HandleCtrlS:
    mov ecx, VK_CONTROL
    call GetKeyState
    test ax, 8000h
    jz NormalMsg
    mov ecx, VK_MENU
    call GetKeyState
    test ax, 8000h
    jnz NormalMsg
    mov ecx, VK_SHIFT
    call GetKeyState
    test ax, 8000h
    jnz CheckSaveAs
    call FileSave
    jmp WinMain_MessageLoop
CheckSaveAs:
    call FileSaveAs
    jmp WinMain_MessageLoop

HandleCtrlP:
    mov ecx, VK_CONTROL
    call GetKeyState
    test ax, 8000h
    jz NormalMsg
    call FilePrint
    jmp WinMain_MessageLoop

NormalMsg:
    lea rcx, wm
    call TranslateMessage
    lea rcx, wm
    call DispatchMessage
    jmp WinMain_MessageLoop

WinMain_Exit:
    mov eax, DWORD PTR wm.wParam
    mov rsp, rbp
    pop rbp
    ret
WinMain ENDP


;=============================================================================
; Window Procedure (x64)
;
; x64 CALLING CONVENTION:
;   RCX = hwnd (64-bit window handle)
;   RDX = uMsg (32-bit message, but RDX is 64-bit register)
;   R8  = wParam (64-bit)
;   R9  = lParam (64-bit)
;
; IMPORTANT: Parameters arrive in registers, not on stack!
; We must save them to local variables if we need them after calling other functions.
; Register-based parameters are "volatile" - calling any function may destroy them.
;=============================================================================
WndProc PROC
    LOCAL statusRect:RECTSTRUCT   ; For status bar dimensions
    LOCAL statusHeight:DWORD
    ; We must save the parameters because calling other functions
    ; will overwrite RCX, RDX, R8, R9
    LOCAL hwndLocal:QWORD         ; Saved hwnd parameter
    LOCAL uMsgLocal:DWORD         ; Saved uMsg parameter
    LOCAL wpLocal:QWORD           ; Saved wParam parameter
    LOCAL lpLocal:QWORD           ; Saved lParam parameter

    ; Standard x64 prologue
    push rbp
    mov rbp, rsp
    and rsp, -16                  ; 16-byte alignment
    sub rsp, 200h                 ; Reserve stack space

    ; CRITICAL: Save register parameters to local variables immediately
    ; These registers will be destroyed by any function call
    mov hwndLocal, rcx
    mov uMsgLocal, edx
    mov wpLocal, r8
    mov lpLocal, r9

    ; Message dispatch (compare against message constants)
    cmp edx, WM_CREATE
    je HandleCreate
    cmp edx, WM_SIZE
    je HandleSize
    cmp edx, WM_SETFOCUS
    je HandleSetFocus
    cmp edx, WM_INITMENUPOPUP
    je HandleInitMenuPopup
    cmp edx, WM_COMMAND
    je HandleCommand
    cmp edx, WM_CLOSE
    je HandleClose
    cmp edx, WM_DESTROY
    je HandleDestroy
    cmp edx, WM_SETTINGCHANGE
    je HandleSettingChange
    cmp edx, WM_DPICHANGED
    je HandleDpiChanged
    cmp edx, WM_DRAWITEM
    je HandleDrawItem
    cmp edx, WM_SYSCOMMAND
    je HandleSysCommand
    cmp edx, WM_TRAY
    je HandleTray

    mov eax, uMsgLocal
    cmp eax, uFindReplaceMsg
    je HandleFindReplace
    jmp DefWndProc

HandleCreate:
    mov ecx, WS_EX_CLIENTEDGE
    lea rdx, RichEditClassName
    xor r8d, r8d
    mov r9d, WS_CHILD or WS_VISIBLE or WS_VSCROLL or ES_MULTILINE or ES_AUTOVSCROLL or ES_NOHIDESEL
    mov DWORD PTR [rsp+20h], 0
    mov DWORD PTR [rsp+28h], 0
    mov DWORD PTR [rsp+30h], 0
    mov DWORD PTR [rsp+38h], 0
    mov rax, hwndLocal
    mov QWORD PTR [rsp+40h], rax
    mov QWORD PTR [rsp+48h], IDC_EDITTEXT
    mov rax, hInstance
    mov QWORD PTR [rsp+50h], rax
    mov QWORD PTR [rsp+58h], NULL
    call CreateWindowEx
    mov hEdit, rax

    mov rcx, hEdit
    mov edx, EM_SETEVENTMASK
    xor r8d, r8d
    mov r9d, ENM_CHANGE
    call SendMessage
    mov rcx, hEdit
    mov edx, WM_SETFONT
    mov r8, hFont
    mov r9d, TRUE
    call SendMessage

    mov WordWrap, 1

    xor ecx, ecx
    lea rdx, StatusBarClassName
    xor r8d, r8d
    mov r9d, WS_CHILD or WS_VISIBLE or SBARS_SIZEGRIP
    mov DWORD PTR [rsp+20h], 0
    mov DWORD PTR [rsp+28h], 0
    mov DWORD PTR [rsp+30h], 0
    mov DWORD PTR [rsp+38h], 0
    mov rax, hwndLocal
    mov QWORD PTR [rsp+40h], rax
    mov QWORD PTR [rsp+48h], IDC_STATUSBAR
    mov rax, hInstance
    mov QWORD PTR [rsp+50h], rax
    mov QWORD PTR [rsp+58h], NULL
    call CreateWindowEx
    mov hStatusBar, rax
    mov StatusBarVisible, 1

    mov rcx, hEdit
    call SetFocus
    jmp WndProcDone

HandleSize:
    mov rax, lpLocal
    and eax, 0FFFFh
    mov winWidth, eax
    mov rax, lpLocal
    shr eax, 16
    mov winHeight, eax

    cmp StatusBarVisible, 0
    je @@SkipStatusBarResize
    mov rcx, hStatusBar
    mov edx, WM_SIZE
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov rcx, hStatusBar
    lea rdx, statusRect
    call GetClientRect
    mov eax, statusRect.bottom
    sub eax, statusRect.top
    mov statusHeight, eax
    sub winHeight, eax
@@SkipStatusBarResize:

    mov rcx, hEdit
    xor edx, edx
    xor r8d, r8d
    mov r9d, winWidth
    mov eax, winHeight
    mov DWORD PTR [rsp+20h], eax
    mov DWORD PTR [rsp+28h], TRUE
    call MoveWindow
    jmp WndProcDone

HandleSysCommand:
    ; Shift+Minimise goes to the notification area; everything else, including
    ; a plain minimise, is left to the default handler untouched.
    mov rcx, wpLocal
    call TrayOnSysCommand
    test eax, eax
    jz DefWndProc
    jmp WndProcDone

HandleTray:
    mov rcx, lpLocal
    call TrayOnMessage
    jmp WndProcDone

HandleDrawItem:
    ; Only the status bar is owner-drawn, and only in dark mode. Returning
    ; TRUE tells the control the item has been painted.
    mov rcx, lpLocal
    call ThemeDrawStatusBar
    mov eax, TRUE
    jmp ExitProc

HandleDpiChanged:
    ; The manifest declares PerMonitorV2, so Windows scales nothing for us and
    ; sends this instead. Returning zero without acting on it is what leaves a
    ; PerMonitorV2 window half size on a high-DPI monitor.
    mov rcx, wpLocal
    mov rdx, lpLocal
    call ThemeOnDpiChanged
    jmp WndProcDone

HandleSettingChange:
    ; Windows changed a setting - the theme may be one of them. Only the mode
    ; that follows Windows reacts; an explicit choice stays put.
    call ThemeOnSettingChange
    jmp DefWndProc                ; the default handler still wants to see it

HandleSetFocus:
    mov rcx, hEdit
    call SetFocus
    jmp WndProcDone

HandleInitMenuPopup:
    call UpdateMenuState
    jmp WndProcDone

HandleCommand:
    mov rax, wpLocal
    and eax, 0FFFFh
    cmp eax, IDM_FILENEW
    je CmdFileNew
    cmp eax, IDM_FILEOPEN
    je CmdFileOpen
    cmp eax, IDM_FILESAVE
    je CmdFileSave
    cmp eax, IDM_FILESAVEAS
    je CmdFileSaveAs
    cmp eax, IDM_FILEPRINT
    je CmdFilePrint
    cmp eax, IDM_FILEEXIT
    je CmdFileExit
    cmp eax, IDM_EDITUNDO
    je CmdEditUndo
    cmp eax, IDM_EDITCUT
    je CmdEditCut
    cmp eax, IDM_EDITCOPY
    je CmdEditCopy
    cmp eax, IDM_EDITPASTE
    je CmdEditPaste
    cmp eax, IDM_EDITDELETE
    je CmdEditDelete
    cmp eax, IDM_EDITSELECTALL
    je CmdEditSelectAll
    cmp eax, IDM_EDITFIND
    je CmdEditFind
    cmp eax, IDM_EDITFINDNEXT
    je CmdEditFindNext
    cmp eax, IDM_EDITFINDPREV
    je CmdEditFindPrev
    cmp eax, IDM_EDITREPLACE
    je CmdEditReplace
    cmp eax, IDM_FORMATWORDWRAP
    je CmdFormatWordWrap
    cmp eax, IDM_VIEWSTATUSBAR
    je CmdViewStatusBar
    cmp eax, IDM_VIEWTHEMESYSTEM
    je CmdThemeSystem
    cmp eax, IDM_VIEWTHEMELIGHT
    je CmdThemeLight
    cmp eax, IDM_VIEWTHEMEDARK
    je CmdThemeDark
    cmp eax, IDM_HELPABOUT
    je CmdHelpAbout
    jmp CheckEnChange

CmdFileNew:
    call FileNew
    jmp WndProcDone
CmdFileOpen:
    call FileOpen
    jmp WndProcDone
CmdFileSave:
    call FileSave
    jmp WndProcDone
CmdFileSaveAs:
    call FileSaveAs
    jmp WndProcDone
CmdFilePrint:
    call FilePrint
    jmp WndProcDone
CmdFileExit:
    mov rcx, hWnd
    mov edx, WM_CLOSE
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    jmp WndProcDone
CmdEditUndo:
    mov rcx, hEdit
    mov edx, EM_UNDO
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    call UpdateStatusBar
    jmp WndProcDone
CmdEditCut:
    mov rcx, hEdit
    mov edx, WM_CUT
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    call UpdateStatusBar
    jmp WndProcDone
CmdEditCopy:
    mov rcx, hEdit
    mov edx, WM_COPY
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    jmp WndProcDone
CmdEditPaste:
    mov rcx, hEdit
    mov edx, WM_PASTE
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    call UpdateStatusBar
    jmp WndProcDone
CmdEditDelete:
    mov rcx, hEdit
    mov edx, WM_CLEAR
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    call UpdateStatusBar
    jmp WndProcDone
CmdEditSelectAll:
    call EditSelectAll
    jmp WndProcDone
CmdEditFind:
    call EditFind
    jmp WndProcDone
CmdEditFindNext:
    call EditFindNext
    jmp WndProcDone
CmdEditFindPrev:
    call EditFindPrev
    jmp WndProcDone
CmdEditReplace:
    call EditReplace
    jmp WndProcDone
CmdFormatWordWrap:
    call EditWordWrap
    jmp WndProcDone
CmdViewStatusBar:
    call ViewStatusBar
    jmp WndProcDone
CmdThemeSystem:
    mov ecx, THEME_MODE_SYSTEM
    call ThemeSetMode
    jmp WndProcDone
CmdThemeLight:
    mov ecx, THEME_MODE_LIGHT
    call ThemeSetMode
    jmp WndProcDone
CmdThemeDark:
    mov ecx, THEME_MODE_DARK
    call ThemeSetMode
    jmp WndProcDone
CmdHelpAbout:
    call ShowAbout
    jmp WndProcDone

CheckEnChange:
    mov rax, wpLocal
    shr rax, 16
    cmp eax, EN_CHANGE
    jne WndProcDone
    call UpdateStatusBar
    call UpdateWindowTitle
    jmp WndProcDone

HandleClose:
    mov rcx, hEdit
    mov edx, EM_GETMODIFY
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    test eax, eax
    jz DoDestroy
    mov rcx, hwndLocal
    lea rdx, SavePromptText
    lea r8, SavePromptTitle
    mov r9d, MB_YESNOCANCEL or MB_ICONQUESTION
    call MessageBox
    cmp eax, IDYES
    je SaveAndDestroy
    cmp eax, IDNO
    je DoDestroy
    jmp WndProcDone
SaveAndDestroy:
    call FileSave
    test eax, eax
    jz WndProcDone
DoDestroy:
    mov rcx, hwndLocal
    call DestroyWindow
    jmp WndProcDone

HandleDestroy:
    call TrayCleanup            ; an icon left behind outlives the process
    call ThemeCleanup
    mov rcx, hFont
    call DeleteObject
    mov rax, hFindReplaceDlg
    test rax, rax
    jz @@SkipFindDlg
    mov rcx, hFindReplaceDlg
    call DestroyWindow
    mov hFindReplaceDlg, 0
@@SkipFindDlg:
    mov rax, hEdit
    test rax, rax
    jz @@SkipEdit
    mov rcx, hEdit
    call DestroyWindow
    mov hEdit, 0
@@SkipEdit:
    mov rax, hRichEdit
    test rax, rax
    jz @@SkipRichEdit
    mov rcx, hRichEdit
    call FreeLibrary
    mov hRichEdit, 0
@@SkipRichEdit:
    xor ecx, ecx
    call PostQuitMessage
    jmp WndProcDone

HandleFindReplace:
    mov rax, lpLocal
    mov ecx, DWORD PTR [rax+FINDREPLACE.Flags]

    test ecx, FR_DIALOGTERM
    jz CheckFindNext
    mov hFindReplaceDlg, 0
    jmp WndProcDone

CheckFindNext:
    test ecx, FR_FINDNEXT
    jz CheckReplace
    call EditFindNext
    jmp WndProcDone

CheckReplace:
    test ecx, FR_REPLACE
    jz CheckReplaceAll
    call EditReplaceOne
    jmp WndProcDone

CheckReplaceAll:
    test ecx, FR_REPLACEALL
    jz WndProcDone
    call EditReplaceAll
    jmp WndProcDone

DefWndProc:
    mov rcx, hwndLocal
    mov edx, uMsgLocal
    mov r8, wpLocal
    mov r9, lpLocal
    call DefWindowProc
    jmp ExitProc

WndProcDone:
    xor eax, eax
ExitProc:
    mov rsp, rbp
    pop rbp
    ret
WndProc ENDP

END
