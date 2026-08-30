.386                                    ; Enable 80386 instruction set
.model flat, stdcall                    ; 32-bit flat memory, stdcall calling convention
option casemap:none                     ; Case-sensitive symbols (required for Win32 API)

MAIN_FILE equ 1                         ; Flag indicating this is the main module
include data.inc                        ; Data definitions (strings, structures, constants)
include proto.inc                       ; Function prototypes and API declarations

.code

start:
    invoke GetModuleHandle, NULL        ; Get handle to current executable (NULL = self)
    mov hInstance, eax                  ; Store instance handle globally

    invoke GetCommandLine               ; Get pointer to command line arguments
    mov CommandLine, eax                ; Store command line pointer

    invoke WinMain, hInstance, NULL, CommandLine, SW_SHOWDEFAULT  ; Call main function
    invoke ExitProcess, eax             ; Terminate process with WinMain's return code

WinMain proc hInstParam:DWORD, hPrevInst:DWORD, CmdLine:DWORD, CmdShow:DWORD
    LOCAL wc:WNDCLASSEX                 ; Window class structure
    LOCAL wm:MSG                        ; Message structure for message loop
    LOCAL hFileMenu:HMENU               ; Handle to File popup menu
    LOCAL hEditMenu:HMENU               ; Handle to Edit popup menu
    LOCAL hFormatMenu:HMENU             ; Handle to Format popup menu
    LOCAL hViewMenu:HMENU               ; Handle to View popup menu
    LOCAL hThemeMenu:HMENU              ; Handle to the View -> Theme submenu
    LOCAL hHelpMenu:HMENU               ; Handle to Help popup menu

    mov SaveFilename, 0                 ; Initialize save filename to empty
    mov OpenFilename, 0                 ; Initialize open filename to empty

    invoke LoadLibrary, offset RichEditLib  ; Load RichEdit control DLL
    mov hRichEdit, eax                  ; Store library handle for FreeLibrary later
	test eax, eax                       ; Check if load succeeded (NULL = failure)
	jz WinMain_Exit                     ; Exit if RichEdit library not available

    mov wc.cbSize, sizeof WNDCLASSEX    ; Size of structure (for versioning)
    mov wc.style, CS_HREDRAW or CS_VREDRAW  ; Redraw on horizontal/vertical resize
    mov wc.lpfnWndProc, offset WndProc  ; Pointer to window procedure callback
    mov wc.cbClsExtra, NULL             ; No extra class memory
    mov wc.cbWndExtra, NULL             ; No extra window memory
    mov eax, hInstParam                 ; Copy instance handle to EAX
    mov hInstance, eax                  ; Store globally for other modules
    mov wc.hInstance, eax               ; Associate class with this module
    mov wc.hbrBackground, COLOR_WINDOW+1  ; Background brush (system window color)
    mov wc.lpszClassName, offset ClassName  ; Unique class name string
    mov wc.hIcon, NULL                  ; Will be set below
    mov wc.hIconSm, NULL                ; Small icon (title bar, taskbar)
    mov wc.hCursor, NULL                ; Will be set below
    mov wc.lpszMenuName, NULL           ; No menu resource (created dynamically)

    invoke LoadIcon, NULL, IDI_APPLICATION  ; Load standard application icon
    mov wc.hIcon, eax                   ; Set large icon
    mov wc.hIconSm, eax                 ; Set small icon

    invoke LoadCursor, NULL, IDC_ARROW  ; Load standard arrow cursor
    mov wc.hCursor, eax                 ; Set cursor for this window class

    invoke RegisterClassEx, addr wc     ; Register the window class with Windows
    test eax, eax                       ; Check if registration succeeded
    jz WinMain_Exit                     ; Exit if class registration failed

    invoke RegisterWindowMessage, offset FindReplaceMsgStr  ; Register custom message for Find/Replace dialog
    mov uFindReplaceMsg, eax            ; Store message ID for WndProc dispatch

    invoke CreateMenu                   ; Create main menu bar
    mov hMenu, eax                      ; Store menu handle globally

    invoke CreatePopupMenu              ; Create File popup menu
    mov hFileMenu, eax                  ; Store File menu handle
    invoke AppendMenu, hFileMenu, MF_STRING, IDM_FILENEW, offset MenuNew        ; Add "New" item
    invoke AppendMenu, hFileMenu, MF_STRING, IDM_FILEOPEN, offset MenuOpen      ; Add "Open" item
    invoke AppendMenu, hFileMenu, MF_STRING, IDM_FILESAVE, offset MenuSave      ; Add "Save" item
    invoke AppendMenu, hFileMenu, MF_STRING, IDM_FILESAVEAS, offset MenuSaveAs  ; Add "Save As" item
    invoke AppendMenu, hFileMenu, MF_SEPARATOR, 0, NULL                         ; Add separator line
    invoke AppendMenu, hFileMenu, MF_STRING, IDM_FILEPRINT, offset MenuPrint    ; Add "Print" item
    invoke AppendMenu, hFileMenu, MF_SEPARATOR, 0, NULL                         ; Add separator line
    invoke AppendMenu, hFileMenu, MF_STRING, IDM_FILEEXIT, offset MenuExit      ; Add "Exit" item
    invoke AppendMenu, hMenu, MF_POPUP, hFileMenu, offset MenuFile              ; Attach to menu bar

    invoke CreatePopupMenu              ; Create Edit popup menu
    mov hEditMenu, eax                  ; Store Edit menu handle
    invoke AppendMenu, hEditMenu, MF_STRING, IDM_EDITUNDO, offset MenuUndo      ; Add "Undo" item
    invoke AppendMenu, hEditMenu, MF_SEPARATOR, 0, NULL                         ; Add separator
    invoke AppendMenu, hEditMenu, MF_STRING, IDM_EDITCUT, offset MenuCut        ; Add "Cut" item
    invoke AppendMenu, hEditMenu, MF_STRING, IDM_EDITCOPY, offset MenuCopy      ; Add "Copy" item
    invoke AppendMenu, hEditMenu, MF_STRING, IDM_EDITPASTE, offset MenuPaste    ; Add "Paste" item
    invoke AppendMenu, hEditMenu, MF_STRING, IDM_EDITDELETE, offset MenuDelete  ; Add "Delete" item
    invoke AppendMenu, hEditMenu, MF_SEPARATOR, 0, NULL                         ; Add separator
    invoke AppendMenu, hEditMenu, MF_STRING, IDM_EDITFIND, offset MenuFind      ; Add "Find" item
    invoke AppendMenu, hEditMenu, MF_STRING, IDM_EDITFINDNEXT, offset MenuFindNext  ; Add "Find Next"
    invoke AppendMenu, hEditMenu, MF_STRING, IDM_EDITFINDPREV, offset MenuFindPrev  ; Add "Find Previous"
    invoke AppendMenu, hEditMenu, MF_STRING, IDM_EDITREPLACE, offset MenuReplace    ; Add "Replace" item
    invoke AppendMenu, hEditMenu, MF_SEPARATOR, 0, NULL                         ; Add separator
    invoke AppendMenu, hEditMenu, MF_STRING, IDM_EDITSELECTALL, offset MenuSelectAll  ; Add "Select All"
    invoke AppendMenu, hMenu, MF_POPUP, hEditMenu, offset MenuEdit              ; Attach to menu bar

    invoke CreatePopupMenu              ; Create Format popup menu
    mov hFormatMenu, eax                ; Store Format menu handle
    invoke AppendMenu, hFormatMenu, MF_STRING, IDM_FORMATWORDWRAP, offset MenuWordWrap  ; Add "Word Wrap"
    invoke AppendMenu, hMenu, MF_POPUP, hFormatMenu, offset MenuFormat          ; Attach to menu bar

    invoke CreatePopupMenu              ; Create View popup menu
    mov hViewMenu, eax                  ; Store View menu handle
    invoke AppendMenu, hViewMenu, MF_STRING, IDM_VIEWSTATUSBAR, offset MenuStatusBar  ; Add "Status Bar"

    ; View -> Theme: three mutually exclusive items. The bullet is placed by
    ; ThemeUpdateMenu, which UpdateMenuState calls on every WM_INITMENUPOPUP.
    invoke CreatePopupMenu              ; Create Theme submenu
    mov hThemeMenu, eax                 ; Store Theme submenu handle
    invoke AppendMenu, hThemeMenu, MF_STRING, IDM_VIEWTHEMESYSTEM, offset MenuThemeSystem
    invoke AppendMenu, hThemeMenu, MF_STRING, IDM_VIEWTHEMELIGHT, offset MenuThemeLight
    invoke AppendMenu, hThemeMenu, MF_STRING, IDM_VIEWTHEMEDARK, offset MenuThemeDark
    invoke AppendMenu, hViewMenu, MF_POPUP, hThemeMenu, offset MenuTheme

    invoke AppendMenu, hMenu, MF_POPUP, hViewMenu, offset MenuView              ; Attach to menu bar

    invoke CreatePopupMenu              ; Create Help popup menu
    mov hHelpMenu, eax                  ; Store Help menu handle
    invoke AppendMenu, hHelpMenu, MF_STRING, IDM_HELPABOUT, offset MenuAbout    ; Add "About" item
    invoke AppendMenu, hMenu, MF_POPUP, hHelpMenu, offset MenuHelp              ; Attach to menu bar

    invoke CheckMenuItem, hMenu, IDM_VIEWSTATUSBAR, MF_BYCOMMAND or MF_CHECKED  ; Check "Status Bar" by default
    invoke CheckMenuItem, hMenu, IDM_FORMATWORDWRAP, MF_BYCOMMAND or MF_CHECKED ; Check "Word Wrap" by default

    invoke GetSystemMetrics, SM_CXSCREEN  ; Get screen width in pixels
    sub eax, 800                        ; screen_width - window_width (800)
    shr eax, 1                          ; Divide by 2 to center horizontally
    mov x, eax                          ; Store X position

    invoke GetSystemMetrics, SM_CYSCREEN  ; Get screen height in pixels
    sub eax, 600                        ; screen_height - window_height (600)
    shr eax, 1                          ; Divide by 2 to center vertically
    mov y, eax                          ; Store Y position

    ;-------------------------------------------------------------------------
    ; Editor font - built BEFORE the main window.
    ; CreateWindowEx below raises WM_CREATE, and that handler hands hFont to
    ; the RichEdit control. Building the font afterwards passed a null handle
    ; and left the editor on the system default face.
    ; There is no window to ask about DPI yet, so this uses the system value;
    ; ThemeApply corrects it below once the window exists.
    ;-------------------------------------------------------------------------
    invoke ThemeInitFont

    invoke CreateWindowEx, NULL, addr ClassName, addr WindowTitle, WS_OVERLAPPEDWINDOW, x, y, 800, 600, NULL, hMenu, hInstParam, NULL
    mov hWnd, eax                       ; Store main window handle globally
    test eax, eax                       ; Check if window creation succeeded
    jz WinMain_Exit                     ; Exit if window creation failed

    ; Title bar, backdrop, font scale and editor colours in one pass
    invoke ThemeApply

    invoke ShowWindow, hWnd, CmdShow    ; Make window visible
    invoke UpdateWindow, hWnd           ; Send WM_PAINT immediately
    invoke UpdateStatusBar              ; Initialize status bar text

WinMain_MessageLoop:
    invoke GetMessage, addr wm, NULL, 0, 0  ; Get message from queue (blocks if empty)
    test eax, eax                       ; Check for WM_QUIT (returns 0)
    jz WinMain_Exit                     ; Exit message loop on WM_QUIT
    cmp eax, -1                         ; Check for error (-1)
    je WinMain_Exit                     ; Exit on error

    .if hFindReplaceDlg != 0            ; If Find/Replace dialog is open
        invoke IsDialogMessage, hFindReplaceDlg, addr wm  ; Let dialog handle message
        test eax, eax                   ; Check if dialog processed it
        jnz WinMain_MessageLoop         ; If handled, get next message
    .endif

    mov eax, wm.message                 ; Get message type
    cmp eax, WM_KEYDOWN                 ; Is it a key press?
    jne NormalMsg                       ; If not, process normally
    mov eax, wm.wParam                  ; Get virtual key code
    .if eax == VK_A                     ; 'A' key pressed
        invoke GetKeyState, VK_CONTROL  ; Check if Ctrl is down
        test ax, 8000h                  ; High bit set = key down
        jz NormalMsg                    ; No Ctrl, process normally
        invoke GetKeyState, VK_MENU     ; Check if Alt is down
        test ax, 8000h                  ; High bit set = key down
        jnz NormalMsg                   ; Alt down, not our shortcut
        invoke EditSelectAll            ; Ctrl+A: Select All
        jmp WinMain_MessageLoop         ; Get next message
    .elseif eax == VK_N                 ; 'N' key pressed
        invoke GetKeyState, VK_CONTROL  ; Check Ctrl key
        test ax, 8000h                  ; High bit = pressed
        jz NormalMsg                    ; No Ctrl, skip
        invoke GetKeyState, VK_MENU     ; Check Alt key
        test ax, 8000h                  ; High bit = pressed
        jnz NormalMsg                   ; Alt pressed, skip
        invoke FileNew                  ; Ctrl+N: New file
        jmp WinMain_MessageLoop         ; Get next message
    .elseif eax == VK_F                 ; 'F' key pressed
        invoke GetKeyState, VK_CONTROL  ; Check Ctrl
        test ax, 8000h                  ; Pressed?
        jz NormalMsg                    ; No, skip
        invoke GetKeyState, VK_MENU     ; Check Alt
        test ax, 8000h                  ; Pressed?
        jnz NormalMsg                   ; Yes, skip
        invoke EditFind                 ; Ctrl+F: Find
        jmp WinMain_MessageLoop         ; Get next message
    .elseif eax == VK_H                 ; 'H' key pressed
        invoke GetKeyState, VK_CONTROL  ; Check Ctrl
        test ax, 8000h                  ; Pressed?
        jz NormalMsg                    ; No, skip
        invoke GetKeyState, VK_MENU     ; Check Alt
        test ax, 8000h                  ; Pressed?
        jnz NormalMsg                   ; Yes, skip
        invoke EditReplace              ; Ctrl+H: Replace
        jmp WinMain_MessageLoop         ; Get next message
    .elseif eax == VK_F3                ; F3 key pressed
        invoke GetKeyState, VK_SHIFT    ; Check Shift key
        test ax, 8000h                  ; Pressed?
        jnz DoFindPrev                  ; Shift+F3: Find Previous
        invoke EditFindNext             ; F3: Find Next
        jmp WinMain_MessageLoop         ; Get next message
    DoFindPrev:
        invoke EditFindPrev             ; Shift+F3: Find Previous
        jmp WinMain_MessageLoop         ; Get next message
    .elseif eax == VK_O                 ; 'O' key pressed
        invoke GetKeyState, VK_CONTROL  ; Check Ctrl
        test ax, 8000h                  ; Pressed?
        jz NormalMsg                    ; No, skip
        invoke GetKeyState, VK_MENU     ; Check Alt
        test ax, 8000h                  ; Pressed?
        jnz NormalMsg                   ; Yes, skip
        invoke FileOpen                 ; Ctrl+O: Open
        jmp WinMain_MessageLoop         ; Get next message
    .elseif eax == VK_S                 ; 'S' key pressed
        invoke GetKeyState, VK_CONTROL  ; Check Ctrl
        test ax, 8000h                  ; Pressed?
        jz NormalMsg                    ; No, skip
        invoke GetKeyState, VK_MENU     ; Check Alt
        test ax, 8000h                  ; Pressed?
        jnz NormalMsg                   ; Yes, skip
        invoke GetKeyState, VK_SHIFT    ; Check Shift
        test ax, 8000h                  ; Pressed?
        jnz CheckSaveAs                 ; Ctrl+Shift+S: Save As
        invoke FileSave                 ; Ctrl+S: Save
        jmp WinMain_MessageLoop         ; Get next message
    CheckSaveAs:
        invoke FileSaveAs               ; Ctrl+Shift+S: Save As
        jmp WinMain_MessageLoop         ; Get next message
    .elseif eax == VK_P                 ; 'P' key pressed
        invoke GetKeyState, VK_CONTROL  ; Check Ctrl
        test ax, 8000h                  ; Pressed?
        jz NormalMsg                    ; No, skip
        invoke FilePrint                ; Ctrl+P: Print
        jmp WinMain_MessageLoop         ; Get next message
    .endif

NormalMsg:
    invoke TranslateMessage, addr wm    ; Translate virtual-key to character messages
    invoke DispatchMessage, addr wm     ; Send message to window procedure
    jmp WinMain_MessageLoop             ; Continue message loop

WinMain_Exit:
    mov eax, wm.wParam                  ; Get exit code from WM_QUIT
    ret                                 ; Return exit code
WinMain endp


WndProc proc hwnd:DWORD, uMsg:DWORD, wp:DWORD, lp:DWORD
    LOCAL statusRect:RECT              ; Rectangle for status bar size
    LOCAL statusHeight:DWORD           ; Height of status bar

    .if uMsg == WM_CREATE               ; Window is being created
        invoke CreateWindowEx, WS_EX_CLIENTEDGE, offset RichEditClassName, NULL, WS_CHILD or WS_VISIBLE or WS_VSCROLL or ES_MULTILINE or ES_AUTOVSCROLL or ES_NOHIDESEL, 0, 0, 0, 0, hwnd, IDC_EDITTEXT, hInstance, NULL
        mov hEdit, eax                  ; Store RichEdit control handle

        invoke SendMessage, hEdit, EM_SETEVENTMASK, 0, ENM_CHANGE  ; Request EN_CHANGE notifications
        invoke SendMessage, hEdit, WM_SETFONT, hFont, TRUE         ; Set editor font

        mov WordWrap, 1                 ; Word wrap enabled by default

        invoke CreateWindowEx, 0, offset StatusBarClassName, NULL, WS_CHILD or WS_VISIBLE or SBARS_SIZEGRIP, 0, 0, 0, 0, hwnd, IDC_STATUSBAR, hInstance, NULL
        mov hStatusBar, eax             ; Store status bar handle
        mov StatusBarVisible, 1         ; Status bar visible by default

        invoke SetFocus, hEdit          ; Give keyboard focus to editor

    .elseif uMsg == WM_SIZE             ; Window size changed
        mov eax, lp                     ; lParam contains new size
        and eax, 0FFFFh                 ; LOWORD = new width
        mov winWidth, eax               ; Store width
        mov eax, lp                     ; Get lParam again
        shr eax, 16                     ; HIWORD = new height
        mov winHeight, eax              ; Store height

        .if StatusBarVisible != 0       ; If status bar is visible
            invoke SendMessage, hStatusBar, WM_SIZE, 0, 0  ; Tell status bar to resize
            invoke GetClientRect, hStatusBar, addr statusRect  ; Get status bar size
            mov eax, statusRect.bottom  ; Get bottom position
            sub eax, statusRect.top     ; Calculate height
            mov statusHeight, eax       ; Store status bar height
            sub winHeight, eax          ; Reduce available height for editor
        .endif

        invoke MoveWindow, hEdit, 0, 0, winWidth, winHeight, TRUE  ; Resize edit control

    .elseif uMsg == WM_SETFOCUS         ; Main window received focus
        invoke SetFocus, hEdit          ; Redirect focus to editor

    .elseif uMsg == WM_INITMENUPOPUP    ; Menu is about to be displayed
        invoke UpdateMenuState          ; Enable/disable menu items

    .elseif uMsg == WM_COMMAND          ; Menu command or control notification
        mov eax, wp                     ; Get wParam
        and eax, 0FFFFh                 ; LOWORD = command ID
        .if eax == IDM_FILENEW          ; File > New
            invoke FileNew
        .elseif eax == IDM_FILEOPEN     ; File > Open
            invoke FileOpen
        .elseif eax == IDM_FILESAVE     ; File > Save
            invoke FileSave
        .elseif eax == IDM_FILESAVEAS   ; File > Save As
            invoke FileSaveAs
        .elseif eax == IDM_FILEPRINT    ; File > Print
            invoke FilePrint
        .elseif eax == IDM_FILEEXIT     ; File > Exit
            invoke SendMessage, hWnd, WM_CLOSE, 0, 0  ; Trigger close
        .elseif eax == IDM_EDITUNDO     ; Edit > Undo
            invoke SendMessage, hEdit, EM_UNDO, 0, 0  ; RichEdit handles undo
            invoke UpdateStatusBar      ; Update word/char count
        .elseif eax == IDM_EDITCUT      ; Edit > Cut
            invoke SendMessage, hEdit, WM_CUT, 0, 0   ; Cut to clipboard
            invoke UpdateStatusBar      ; Update counts
        .elseif eax == IDM_EDITCOPY     ; Edit > Copy
            invoke SendMessage, hEdit, WM_COPY, 0, 0  ; Copy to clipboard
        .elseif eax == IDM_EDITPASTE    ; Edit > Paste
            invoke SendMessage, hEdit, WM_PASTE, 0, 0 ; Paste from clipboard
            invoke UpdateStatusBar      ; Update counts
        .elseif eax == IDM_EDITDELETE   ; Edit > Delete
            invoke SendMessage, hEdit, WM_CLEAR, 0, 0 ; Delete selection
            invoke UpdateStatusBar      ; Update counts
        .elseif eax == IDM_EDITSELECTALL  ; Edit > Select All
            invoke EditSelectAll
        .elseif eax == IDM_EDITFIND     ; Edit > Find
            invoke EditFind
        .elseif eax == IDM_EDITFINDNEXT ; Edit > Find Next
            invoke EditFindNext
        .elseif eax == IDM_EDITFINDPREV ; Edit > Find Previous
            invoke EditFindPrev
        .elseif eax == IDM_EDITREPLACE  ; Edit > Replace
            invoke EditReplace
        .elseif eax == IDM_FORMATWORDWRAP  ; Format > Word Wrap
            invoke EditWordWrap         ; Toggle word wrap
        .elseif eax == IDM_VIEWSTATUSBAR   ; View > Status Bar
            invoke ViewStatusBar        ; Toggle status bar
        .elseif eax == IDM_VIEWTHEMESYSTEM ; View > Theme > Use System Setting
            invoke ThemeSetMode, THEME_MODE_SYSTEM
        .elseif eax == IDM_VIEWTHEMELIGHT  ; View > Theme > Light
            invoke ThemeSetMode, THEME_MODE_LIGHT
        .elseif eax == IDM_VIEWTHEMEDARK   ; View > Theme > Dark
            invoke ThemeSetMode, THEME_MODE_DARK
        .elseif eax == IDM_HELPABOUT    ; Help > About
            invoke ShowAbout
        .else
            mov eax, wp                 ; Get wParam again
            shr eax, 16                 ; HIWORD = notification code
            .if eax == EN_CHANGE        ; Text content changed
                invoke UpdateStatusBar  ; Update word/char count
                invoke UpdateWindowTitle  ; Update title with * if modified
            .endif
        .endif

    .elseif uMsg == WM_SYSCOMMAND       ; System menu / caption button
        ; Shift+Minimise goes to the notification area; everything else,
        ; including a plain minimise, is left to the default handler.
        invoke TrayOnSysCommand, wp
        .if eax == 0
            invoke DefWindowProc, hwnd, uMsg, wp, lp
            ret
        .endif

    .elseif uMsg == WM_TRAY             ; Mouse event on the tray icon
        invoke TrayOnMessage, lp

    .elseif uMsg == WM_SETTINGCHANGE    ; Windows changed a setting
        ; The theme may be one of them. Only the mode that follows Windows
        ; reacts; an explicit Light or Dark choice stays put. The default
        ; handler still wants to see this message, so fall through to it.
        invoke ThemeOnSettingChange
        invoke DefWindowProc, hwnd, uMsg, wp, lp
        ret

    .elseif uMsg == WM_DPICHANGED       ; Monitor DPI changed
        ; The manifest declares PerMonitorV2, so Windows scales nothing for us
        ; and sends this instead. Ignoring it is what leaves such a window half
        ; size on a high-DPI monitor.
        invoke ThemeOnDpiChanged, wp, lp

    .elseif uMsg == WM_DRAWITEM         ; Owner-drawn control needs painting
        ; Only the status bar is owner-drawn, and only in dark mode.
        invoke ThemeDrawStatusBar, lp
        mov eax, TRUE                   ; Report the item as painted
        ret

    .elseif uMsg == WM_CLOSE            ; User requested close
        invoke SendMessage, hEdit, EM_GETMODIFY, 0, 0  ; Check if modified
        test eax, eax                   ; 0 = not modified
        jz DoDestroy                    ; Not modified, close directly
        invoke MessageBox, hwnd, offset SavePromptText, offset SavePromptTitle, MB_YESNOCANCEL or MB_ICONQUESTION
        .if eax == IDYES                ; User wants to save
            invoke FileSave             ; Save the file
            test eax, eax               ; Check if save succeeded
            jz WndProcDone              ; Save cancelled, don't close
            invoke DestroyWindow, hwnd  ; Save OK, destroy window
        .elseif eax == IDNO             ; User doesn't want to save
            invoke DestroyWindow, hwnd  ; Destroy without saving
        .endif                          ; IDCANCEL = do nothing
        jmp WndProcDone
    DoDestroy:
        invoke DestroyWindow, hwnd      ; Destroy the window

	.elseif uMsg == WM_DESTROY          ; Window is being destroyed
			invoke TrayCleanup          ; An icon left behind outlives the process
			invoke ThemeCleanup         ; Free the status bar brush
			invoke DeleteObject, hFont  ; Free font resource
			.if hFindReplaceDlg != 0    ; If Find/Replace dialog exists
				invoke DestroyWindow, hFindReplaceDlg  ; Destroy it
				mov hFindReplaceDlg, 0  ; Clear handle
			.endif
			.if hEdit != 0              ; If edit control exists
				invoke DestroyWindow, hEdit  ; Destroy it
				mov hEdit, 0            ; Clear handle
			.endif
			.if hRichEdit != 0          ; If RichEdit library loaded
				invoke FreeLibrary, hRichEdit  ; Unload it
				mov hRichEdit, 0        ; Clear handle
			.endif
			invoke PostQuitMessage, 0   ; Post WM_QUIT to exit message loop

    .else
        mov eax, uMsg                   ; Get message type
        cmp eax, uFindReplaceMsg        ; Is it our Find/Replace message?
        jne DefWndProc                  ; No, use default handler

        mov eax, lp                     ; Get lParam (pointer to FINDREPLACE)
        mov ecx, (FINDREPLACE ptr [eax]).Flags  ; Get Flags member

        test ecx, FR_DIALOGTERM         ; Dialog closing?
        jz CheckFindNext                ; No, check other actions
        mov hFindReplaceDlg, 0          ; Clear dialog handle
        jmp WndProcDone

    CheckFindNext:
        test ecx, FR_FINDNEXT           ; Find Next clicked?
        jz CheckReplace                 ; No, check Replace
        invoke EditFindNext             ; Do Find Next
        jmp WndProcDone

    CheckReplace:
        test ecx, FR_REPLACE            ; Replace clicked?
        jz CheckReplaceAll              ; No, check Replace All
        invoke EditReplaceOne           ; Replace one occurrence
        jmp WndProcDone

    CheckReplaceAll:
        test ecx, FR_REPLACEALL         ; Replace All clicked?
        jz WndProcDone                  ; No action needed
        invoke EditReplaceAll           ; Replace all occurrences
        jmp WndProcDone

    DefWndProc:
        invoke DefWindowProc, hwnd, uMsg, wp, lp  ; Default message handling
        ret                             ; Return DefWindowProc's result
    .endif

WndProcDone:
    xor eax, eax                        ; Return 0 (message handled)
    ret
WndProc endp

end start
