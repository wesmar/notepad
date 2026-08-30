; ==============================================================================
; NOTEPAD - native Windows ARM64 entry point and window module
; Ported from the current x64 implementation in the ARMASM64 style used by CmdT.
; ==============================================================================

    INCLUDE constants.inc

    IMPORT GetModuleHandleW
    IMPORT GetCommandLineW
    IMPORT LoadLibraryW
    IMPORT FreeLibrary
    IMPORT ExitProcess
    IMPORT LoadCursorW
    IMPORT LoadIconW
    IMPORT RegisterClassExW
    IMPORT CreateWindowExW
    IMPORT DestroyWindow
    IMPORT DefWindowProcW
    IMPORT ShowWindow
    IMPORT UpdateWindow
    IMPORT GetMessageW
    IMPORT TranslateMessage
    IMPORT DispatchMessageW
    IMPORT IsDialogMessageW
    IMPORT PostQuitMessage
    IMPORT CreateMenu
    IMPORT CreatePopupMenu
    IMPORT AppendMenuW
    IMPORT CheckMenuItem
    IMPORT SendMessageW
    IMPORT PostMessageW
    IMPORT SetFocus
    IMPORT GetClientRect
    IMPORT MoveWindow
    IMPORT MessageBoxW
    IMPORT GetSystemMetrics
    IMPORT GetKeyState
    IMPORT DeleteObject

    IMPORT FileNew
    IMPORT FileOpen
    IMPORT FileSave
    IMPORT FileSaveAs
    IMPORT FilePrint
    IMPORT EditSelectAll
    IMPORT EditWordWrap
    IMPORT EditFind
    IMPORT EditFindNext
    IMPORT EditFindPrev
    IMPORT EditReplace
    IMPORT UpdateStatusBar
    IMPORT UpdateMenuState
    IMPORT UpdateWindowTitle
    IMPORT ViewStatusBar
    IMPORT ShowAbout
    IMPORT uFindReplaceMsg
    IMPORT hFindReplaceDlg
    IMPORT HandleFindReplaceMessage
    IMPORT ThemeInitFont
    IMPORT ThemeApply
    IMPORT ThemeSetMode
    IMPORT ThemeOnSettingChange
    IMPORT ThemeOnDpiChanged
    IMPORT ThemeDrawStatusBar
    IMPORT ThemeCleanup
    IMPORT TrayOnSysCommand
    IMPORT TrayOnMessage
    IMPORT TrayCleanup

    AREA |.const|, DATA, READONLY, ALIGN=3

    EXPORT ClassName
    EXPORT WindowTitle
    EXPORT RichEditClassName
    EXPORT RichEditLib
    EXPORT StatusBarClassName
    EXPORT FilterText
    EXPORT DefExt
    EXPORT EmptyString
    EXPORT SavePromptText
    EXPORT SavePromptTitle
    EXPORT AboutTitle
    EXPORT AboutText
    EXPORT OutOfMemoryText
    EXPORT OutOfMemoryTitle
    EXPORT MenuTrayRestore
    EXPORT MenuTrayExit

ClassName          DCW 'N','o','t','e','p','a','d','C','l','a','s','s',0
WindowTitle        DCW 'U','n','t','i','t','l','e','d',' ','-',' ','N','o','t','e','p','a','d',0
RichEditClassName  DCW 'R','i','c','h','E','d','i','t','2','0','W',0
RichEditLib        DCW 'R','i','c','h','e','d','2','0','.','d','l','l',0
StatusBarClassName DCW 'm','s','c','t','l','s','_','s','t','a','t','u','s','b','a','r','3','2',0
DefExt             DCW 't','x','t',0
EmptyString        DCW 0
FilterText         DCW 'T','e','x','t',' ','F','i','l','e','s',' ','(','*','.','t','x','t',')',0
                   DCW '*','.','t','x','t',0
                   DCW 'A','l','l',' ','F','i','l','e','s',' ','(','*','.','*',')',0
                   DCW '*','.','*',0,0
SavePromptText     DCW 'T','h','e',' ','t','e','x','t',' ','h','a','s',' ','c','h','a','n','g','e','d','.',13,10
                   DCW 'D','o',' ','y','o','u',' ','w','a','n','t',' ','t','o',' ','s','a','v','e',' ','t','h','e',' ','c','h','a','n','g','e','s','?',0
SavePromptTitle    DCW 'N','o','t','e','p','a','d',0
AboutTitle         DCW 'A','b','o','u','t',' ','N','o','t','e','p','a','d',0
AboutText          DCW 'N','o','t','e','p','a','d',' ','A','R','M','6','4',' ','A','S','M',13,10,13,10
                   DCW 'A','u','t','h','o','r',':',' ','M','a','r','e','k',' ','W','e','s','o','l','o','w','s','k','i',13,10
                   DCW 'h','t','t','p','s',':','/','/','k','v','c','.','p','l',0
OutOfMemoryText    DCW 'N','o','t',' ','e','n','o','u','g','h',' ','m','e','m','o','r','y','.',0
OutOfMemoryTitle   DCW 'N','o','t','e','p','a','d',0
MenuTrayRestore    DCW '&','R','e','s','t','o','r','e',0
MenuTrayExit       DCW 'E','&','x','i','t',0

MenuFile           DCW '&','F','i','l','e',0
MenuEdit           DCW '&','E','d','i','t',0
MenuFormat         DCW 'F','&','o','r','m','a','t',0
MenuView           DCW '&','V','i','e','w',0
MenuHelp           DCW '&','H','e','l','p',0
MenuNew            DCW '&','N','e','w',9,'C','t','r','l','+','N',0
MenuOpen           DCW '&','O','p','e','n','.','.','.',9,'C','t','r','l','+','O',0
MenuSave           DCW '&','S','a','v','e',9,'C','t','r','l','+','S',0
MenuSaveAs         DCW 'S','a','v','e',' ','&','A','s','.','.','.',0
MenuPrint          DCW '&','P','r','i','n','t','.','.','.',0
MenuExit           DCW 'E','&','x','i','t',0
MenuUndo           DCW '&','U','n','d','o',0
MenuCut            DCW 'C','u','&','t',0
MenuCopy           DCW '&','C','o','p','y',0
MenuPaste          DCW '&','P','a','s','t','e',0
MenuDelete         DCW 'D','e','&','l','e','t','e',0
MenuSelectAll      DCW 'S','e','l','e','c','t',' ','&','A','l','l',0
MenuFind           DCW '&','F','i','n','d','.','.','.',0
MenuFindNext       DCW 'F','i','n','d',' ','&','N','e','x','t',9,'F','3',0
MenuFindPrev       DCW 'F','i','n','d',' ','P','r','e','&','v','i','o','u','s',0
MenuReplace        DCW '&','R','e','p','l','a','c','e','.','.','.',0
MenuWordWrap       DCW '&','W','o','r','d',' ','W','r','a','p',0
MenuStatusBar      DCW 'S','t','a','t','u','s',' ','&','B','a','r',0
MenuTheme          DCW '&','T','h','e','m','e',0
MenuThemeSystem    DCW 'U','s','e',' ','&','S','y','s','t','e','m',' ','S','e','t','t','i','n','g',0
MenuThemeLight     DCW '&','L','i','g','h','t',0
MenuThemeDark      DCW '&','D','a','r','k',0
MenuAbout          DCW '&','A','b','o','u','t',0

    AREA |.data|, DATA, READWRITE, ALIGN=3
    EXPORT hInstance
    EXPORT hWnd
    EXPORT hEdit
    EXPORT hStatusBar
    EXPORT hMenu
    EXPORT hFont
    EXPORT hRichEdit
    EXPORT WordWrap
    EXPORT StatusBarVisible

hInstance          DCQ 0
hWnd               DCQ 0
hEdit              DCQ 0
hStatusBar         DCQ 0
hMenu              DCQ 0
hFont              DCQ 0
hRichEdit          DCQ 0
WordWrap           DCD 1
StatusBarVisible   DCD 1

    AREA |.bss|, DATA, READWRITE, NOINIT, ALIGN=3
    EXPORT OpenFilename
    EXPORT SaveFilename
    EXPORT FileTitle
OpenFilename       SPACE 520
SaveFilename       SPACE 520
FileTitle          SPACE 520
msgBuffer          SPACE MSG_SIZE
wndClass           SPACE WNDCLASSEX_SIZE

    AREA |.text|, CODE, READONLY, ALIGN=4
    EXPORT start
    EXPORT WinMain
    EXPORT WndProc

; x19-x28 are deliberately used for values which must survive Win32 calls.
start PROC
    STP x29, x30, [sp, #-16]!
    MOV x29, sp
    BL WinMain
    MOV w0, w0
    BL ExitProcess
    BRK #0
start ENDP

WinMain PROC
    STP x29, x30, [sp, #-16]!
    MOV x29, sp
    STP x19, x20, [sp, #-16]!
    SUB sp, sp, #96

    MOV x0, #0
    BL GetModuleHandleW
    ADRP x9, hInstance
    ADD x9, x9, hInstance
    STR x0, [x9]

    ADRP x0, RichEditLib
    ADD x0, x0, RichEditLib
    BL LoadLibraryW
    ADRP x9, hRichEdit
    ADD x9, x9, hRichEdit
    STR x0, [x9]
    CBZ x0, wm_fail

    BL GetCommandLineW

    ADRP x19, wndClass
    ADD x19, x19, wndClass
    MOV w9, #WNDCLASSEX_SIZE
    STR w9, [x19, #WC_cbSize]
    MOV w9, #(CS_HREDRAW + CS_VREDRAW)
    STR w9, [x19, #WC_style]
    ADRP x9, WndProc
    ADD x9, x9, WndProc
    STR x9, [x19, #WC_lpfnWndProc]
    ADRP x10, hInstance
    ADD x10, x10, hInstance
    LDR x10, [x10]
    STR x10, [x19, #WC_hInstance]
    MOV x0, #0
    MOV w1, #IDC_ARROW
    BL LoadCursorW
    STR x0, [x19, #WC_hCursor]
    MOV x0, #0
    MOV w1, #IDI_APPLICATION
    BL LoadIconW
    STR x0, [x19, #WC_hIcon]
    STR x0, [x19, #WC_hIconSm]
    MOV x9, #(COLOR_WINDOW + 1)
    STR x9, [x19, #WC_hbrBackground]
    ADRP x9, ClassName
    ADD x9, x9, ClassName
    STR x9, [x19, #WC_lpszClassName]
    MOV x0, x19
    BL RegisterClassExW
    CBZ w0, wm_fail

    BL BuildMenus
    BL ThemeInitFont

    MOV w0, #SM_CXSCREEN
    BL GetSystemMetrics
    SUB w19, w0, #800
    ASR w19, w19, #1
    MOV w0, #SM_CYSCREEN
    BL GetSystemMetrics
    SUB w20, w0, #600
    ASR w20, w20, #1

    ; CreateWindowExW: ARM64 passes x0-x7, arguments 9-12 at [sp,#0..24].
    MOV x0, #0
    ADRP x1, ClassName
    ADD x1, x1, ClassName
    ADRP x2, WindowTitle
    ADD x2, x2, WindowTitle
    MOV w3, #0xCF0000
    SXTW x4, w19
    SXTW x5, w20
    MOV w6, #800
    MOV w7, #600
    STR xzr, [sp, #0]
    ADRP x9, hMenu
    ADD x9, x9, hMenu
    LDR x9, [x9]
    STR x9, [sp, #8]
    ADRP x9, hInstance
    ADD x9, x9, hInstance
    LDR x9, [x9]
    STR x9, [sp, #16]
    STR xzr, [sp, #24]
    BL CreateWindowExW
    ADRP x9, hWnd
    ADD x9, x9, hWnd
    STR x0, [x9]
    CBZ x0, wm_fail

    BL ThemeApply
    ADRP x9, hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    MOV w1, #SW_SHOWDEFAULT
    BL ShowWindow
    ADRP x9, hWnd
    ADD x9, x9, hWnd
    LDR x0, [x9]
    BL UpdateWindow
    BL UpdateStatusBar

wm_loop
    ADRP x0, msgBuffer
    ADD x0, x0, msgBuffer
    MOV x1, #0
    MOV w2, #0
    MOV w3, #0
    BL GetMessageW
    CMP w0, #0
    BLE wm_done
    ADRP x19, msgBuffer
    ADD x19, x19, msgBuffer
    ADRP x9, hFindReplaceDlg
    ADD x9, x9, hFindReplaceDlg
    LDR x0, [x9]
    CBZ x0, wm_not_dialog
    MOV x1, x19
    BL IsDialogMessageW
    CBNZ w0, wm_loop
wm_not_dialog
    LDR w9, [x19, #MSG_message]
    CMP w9, #WM_KEYDOWN
    B.NE wm_normal
    LDR w20, [x19, #MSG_wParam]
    CMP w20, #VK_F3
    B.EQ key_f3
    MOV w0, #VK_CONTROL
    BL GetKeyState
    TBZ w0, #15, wm_normal
    CMP w20, #VK_A
    B.EQ key_a
    CMP w20, #VK_N
    B.EQ key_n
    CMP w20, #VK_O
    B.EQ key_o
    CMP w20, #VK_S
    B.EQ key_s
    CMP w20, #VK_F
    B.EQ key_f
    CMP w20, #VK_H
    B.EQ key_h
    CMP w20, #VK_P
    B.EQ key_p
    B wm_normal
key_a BL EditSelectAll
    B wm_loop
key_n BL FileNew
    B wm_loop
key_o BL FileOpen
    B wm_loop
key_f BL EditFind
    B wm_loop
key_h BL EditReplace
    B wm_loop
key_p BL FilePrint
    B wm_loop
key_s
    MOV w0, #VK_SHIFT
    BL GetKeyState
    TBNZ w0, #15, key_save_as
    BL FileSave
    B wm_loop
key_save_as BL FileSaveAs
    B wm_loop
key_f3
    MOV w0, #VK_SHIFT
    BL GetKeyState
    TBNZ w0, #15, key_prev
    BL EditFindNext
    B wm_loop
key_prev BL EditFindPrev
    B wm_loop
wm_normal
    MOV x0, x19
    BL TranslateMessage
    MOV x0, x19
    BL DispatchMessageW
    B wm_loop
wm_done
    ADRP x9, msgBuffer
    ADD x9, x9, msgBuffer
    LDR w0, [x9, #MSG_wParam]
    B wm_exit
wm_fail
    MOV w0, #0
wm_exit
    ADD sp, sp, #96
    LDP x19, x20, [sp], #16
    LDP x29, x30, [sp], #16
    RET
WinMain ENDP

; Menu construction is kept in assembly, matching the x64 dynamic-menu design.
BuildMenus PROC
    STP x29, x30, [sp, #-16]!
    MOV x29, sp
    STP x19, x20, [sp, #-16]!
    STP x21, x22, [sp, #-16]!
    BL CreateMenu
    MOV x19, x0
    ADRP x9, hMenu
    ADD x9, x9, hMenu
    STR x19, [x9]
    BL CreatePopupMenu
    MOV x20, x0
    MOV x0, x20
    MOV w1, #MF_STRING
    MOV w2, #IDM_FILENEW
    ADRP x3, MenuNew
    ADD x3, x3, MenuNew
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_FILEOPEN
    ADRP x3,MenuOpen
    ADD x3,x3,MenuOpen
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_FILESAVE
    ADRP x3,MenuSave
    ADD x3,x3,MenuSave
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_FILESAVEAS
    ADRP x3,MenuSaveAs
    ADD x3,x3,MenuSaveAs
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_FILEPRINT
    ADRP x3,MenuPrint
    ADD x3,x3,MenuPrint
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_SEPARATOR
    MOV x2,#0
    MOV x3,#0
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_FILEEXIT
    ADRP x3,MenuExit
    ADD x3,x3,MenuExit
    BL AppendMenuW
    MOV x0,x19
    MOV w1,#MF_POPUP
    MOV x2,x20
    ADRP x3,MenuFile
    ADD x3,x3,MenuFile
    BL AppendMenuW

    BL CreatePopupMenu
    MOV x20,x0
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_EDITUNDO
    ADRP x3,MenuUndo
    ADD x3,x3,MenuUndo
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_EDITCUT
    ADRP x3,MenuCut
    ADD x3,x3,MenuCut
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_EDITCOPY
    ADRP x3,MenuCopy
    ADD x3,x3,MenuCopy
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_EDITPASTE
    ADRP x3,MenuPaste
    ADD x3,x3,MenuPaste
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_EDITDELETE
    ADRP x3,MenuDelete
    ADD x3,x3,MenuDelete
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_EDITSELECTALL
    ADRP x3,MenuSelectAll
    ADD x3,x3,MenuSelectAll
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_EDITFIND
    ADRP x3,MenuFind
    ADD x3,x3,MenuFind
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_EDITFINDNEXT
    ADRP x3,MenuFindNext
    ADD x3,x3,MenuFindNext
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_EDITFINDPREV
    ADRP x3,MenuFindPrev
    ADD x3,x3,MenuFindPrev
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_EDITREPLACE
    ADRP x3,MenuReplace
    ADD x3,x3,MenuReplace
    BL AppendMenuW
    MOV x0,x19
    MOV w1,#MF_POPUP
    MOV x2,x20
    ADRP x3,MenuEdit
    ADD x3,x3,MenuEdit
    BL AppendMenuW

    BL CreatePopupMenu
    MOV x20,x0
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_FORMATWORDWRAP
    ADRP x3,MenuWordWrap
    ADD x3,x3,MenuWordWrap
    BL AppendMenuW
    MOV x0,x19
    MOV w1,#MF_POPUP
    MOV x2,x20
    ADRP x3,MenuFormat
    ADD x3,x3,MenuFormat
    BL AppendMenuW

    BL CreatePopupMenu
    MOV x20,x0
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_VIEWSTATUSBAR
    ADRP x3,MenuStatusBar
    ADD x3,x3,MenuStatusBar
    BL AppendMenuW
    BL CreatePopupMenu
    MOV x21,x0
    MOV x0,x21
    MOV w1,#MF_STRING
    MOV w2,#IDM_VIEWTHEMESYSTEM
    ADRP x3,MenuThemeSystem
    ADD x3,x3,MenuThemeSystem
    BL AppendMenuW
    MOV x0,x21
    MOV w1,#MF_STRING
    MOV w2,#IDM_VIEWTHEMELIGHT
    ADRP x3,MenuThemeLight
    ADD x3,x3,MenuThemeLight
    BL AppendMenuW
    MOV x0,x21
    MOV w1,#MF_STRING
    MOV w2,#IDM_VIEWTHEMEDARK
    ADRP x3,MenuThemeDark
    ADD x3,x3,MenuThemeDark
    BL AppendMenuW
    MOV x0,x20
    MOV w1,#MF_POPUP
    MOV x2,x21
    ADRP x3,MenuTheme
    ADD x3,x3,MenuTheme
    BL AppendMenuW
    MOV x0,x19
    MOV w1,#MF_POPUP
    MOV x2,x20
    ADRP x3,MenuView
    ADD x3,x3,MenuView
    BL AppendMenuW

    BL CreatePopupMenu
    MOV x20,x0
    MOV x0,x20
    MOV w1,#MF_STRING
    MOV w2,#IDM_HELPABOUT
    ADRP x3,MenuAbout
    ADD x3,x3,MenuAbout
    BL AppendMenuW
    MOV x0,x19
    MOV w1,#MF_POPUP
    MOV x2,x20
    ADRP x3,MenuHelp
    ADD x3,x3,MenuHelp
    BL AppendMenuW
    LDP x21,x22,[sp],#16
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
BuildMenus ENDP

WndProc PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    STP x21,x22,[sp,#-16]!
    SUB sp,sp,#64
    MOV x19,x0
    MOV w20,w1
    MOV x21,x2
    MOV x22,x3
    CMP w20,#WM_CREATE
    B.EQ wp_create
    CMP w20,#WM_SIZE
    B.EQ wp_size
    CMP w20,#WM_SETFOCUS
    B.EQ wp_focus
    CMP w20,#WM_INITMENUPOPUP
    B.EQ wp_menu
    CMP w20,#WM_COMMAND
    B.EQ wp_command
    CMP w20,#WM_CLOSE
    B.EQ wp_close
    CMP w20,#WM_DESTROY
    B.EQ wp_destroy
    CMP w20,#WM_SETTINGCHANGE
    B.EQ wp_setting
    CMP w20,#WM_DPICHANGED
    B.EQ wp_dpi
    CMP w20,#WM_DRAWITEM
    B.EQ wp_draw
    CMP w20,#WM_SYSCOMMAND
    B.EQ wp_sys
    MOV w9,#WM_TRAY
    CMP w20,w9
    B.EQ wp_tray
    ADRP x9,uFindReplaceMsg
    ADD x9,x9,uFindReplaceMsg
    LDR w9,[x9]
    CMP w20,w9
    B.EQ wp_find_message
wp_default
    MOV x0,x19
    MOV w1,w20
    MOV x2,x21
    MOV x3,x22
    BL DefWindowProcW
    B wp_return
wp_create
    MOV w0,#WS_EX_CLIENTEDGE
    ADRP x1,RichEditClassName
    ADD x1,x1,RichEditClassName
    MOV x2,#0
    MOV w3,#0x0144
    MOVK w3,#0x5020,LSL #16
    MOV w4,#0
    MOV w5,#0
    MOV w6,#0
    MOV w7,#0
    STR x19,[sp,#0]
    MOV x9,#IDC_EDITTEXT
    STR x9,[sp,#8]
    ADRP x9,hInstance
    ADD x9, x9, hInstance
    LDR x9, [x9]
    STR x9,[sp,#16]
    STR xzr,[sp,#24]
    BL CreateWindowExW
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    STR x0, [x9]
    MOV x10,x0
    MOV w1,#EM_SETEVENTMASK
    MOV x2,#0
    MOV w3,#ENM_CHANGE
    BL SendMessageW
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#WM_SETFONT
    ADRP x9,hFont
    ADD x9, x9, hFont
    LDR x2, [x9]
    MOV w3,#TRUE
    BL SendMessageW
    MOV x0,#0
    ADRP x1,StatusBarClassName
    ADD x1,x1,StatusBarClassName
    MOV x2,#0
    MOV w3,#0x0100
    MOVK w3,#0x5000,LSL #16
    MOV w4,#0
    MOV w5,#0
    MOV w6,#0
    MOV w7,#0
    STR x19,[sp,#0]
    MOV x9,#IDC_STATUSBAR
    STR x9,[sp,#8]
    ADRP x9,hInstance
    ADD x9, x9, hInstance
    LDR x9, [x9]
    STR x9,[sp,#16]
    STR xzr,[sp,#24]
    BL CreateWindowExW
    ADRP x9,hStatusBar
    ADD x9, x9, hStatusBar
    STR x0, [x9]
    B wp_zero
wp_size
    AND w9,w22,#0xFFFF
    LSR x10,x22,#16
    AND w10,w10,#0xFFFF
    STR w9,[sp,#56]
    STR w10,[sp,#60]
    ADRP x11,StatusBarVisible
    ADD x11, x11, StatusBarVisible
    LDR w11, [x11]
    CBZ w11,wp_move_edit
    ADRP x11,hStatusBar
    ADD x11, x11, hStatusBar
    LDR x0, [x11]
    MOV w1,#WM_SIZE
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    ADRP x11,hStatusBar
    ADD x11, x11, hStatusBar
    LDR x0, [x11]
    ADD x1,sp,#32
    BL GetClientRect
    LDR w11,[sp,#44]
    LDR w12,[sp,#36]
    SUB w11,w11,w12
    SUB w10,w10,w11
wp_move_edit
    ADRP x11,hEdit
    ADD x11, x11, hEdit
    LDR x0, [x11]
    MOV w1,#0
    MOV w2,#0
    LDR w3,[sp,#56]
    LDR w4,[sp,#60]
    MOV w5,#TRUE
    BL MoveWindow
    B wp_zero
wp_focus
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    BL SetFocus
    B wp_zero
wp_menu
    BL UpdateMenuState
    B wp_zero
wp_command
    AND w9,w21,#0xFFFF
    CMP w9,#IDM_FILENEW
    B.EQ c_new
    CMP w9,#IDM_FILEOPEN
    B.EQ c_open
    CMP w9,#IDM_FILESAVE
    B.EQ c_save
    CMP w9,#IDM_FILESAVEAS
    B.EQ c_saveas
    CMP w9,#IDM_FILEPRINT
    B.EQ c_print
    CMP w9,#IDM_FILEEXIT
    B.EQ c_exit
    CMP w9,#IDM_EDITUNDO
    B.EQ c_undo
    CMP w9,#IDM_EDITCUT
    B.EQ c_cut
    CMP w9,#IDM_EDITCOPY
    B.EQ c_copy
    CMP w9,#IDM_EDITPASTE
    B.EQ c_paste
    CMP w9,#IDM_EDITDELETE
    B.EQ c_delete
    CMP w9,#IDM_EDITSELECTALL
    B.EQ c_all
    CMP w9,#IDM_EDITFIND
    B.EQ c_find
    CMP w9,#IDM_EDITFINDNEXT
    B.EQ c_next
    CMP w9,#IDM_EDITFINDPREV
    B.EQ c_prev
    CMP w9,#IDM_EDITREPLACE
    B.EQ c_replace
    CMP w9,#IDM_FORMATWORDWRAP
    B.EQ c_wrap
    CMP w9,#IDM_VIEWSTATUSBAR
    B.EQ c_status
    CMP w9,#IDM_VIEWTHEMESYSTEM
    B.EQ c_ts
    CMP w9,#IDM_VIEWTHEMELIGHT
    B.EQ c_tl
    CMP w9,#IDM_VIEWTHEMEDARK
    B.EQ c_td
    CMP w9,#IDM_HELPABOUT
    B.EQ c_about
    LSR x9,x21,#16
    CMP w9,#EN_CHANGE
    B.NE wp_zero
    BL UpdateStatusBar
    BL UpdateWindowTitle
    B wp_zero
c_new BL FileNew
    B wp_zero
c_open BL FileOpen
    B wp_zero
c_save BL FileSave
    B wp_zero
c_saveas BL FileSaveAs
    B wp_zero
c_print BL FilePrint
    B wp_zero
c_all BL EditSelectAll
    B wp_zero
c_find BL EditFind
    B wp_zero
c_next BL EditFindNext
    B wp_zero
c_prev BL EditFindPrev
    B wp_zero
c_replace BL EditReplace
    B wp_zero
c_wrap BL EditWordWrap
    B wp_zero
c_status BL ViewStatusBar
    B wp_zero
c_about BL ShowAbout
    B wp_zero
c_ts MOV w0,#THEME_MODE_SYSTEM
    BL ThemeSetMode
    B wp_zero
c_tl MOV w0,#THEME_MODE_LIGHT
    BL ThemeSetMode
    B wp_zero
c_td MOV w0,#THEME_MODE_DARK
    BL ThemeSetMode
    B wp_zero
c_exit
    MOV x0,x19
    MOV w1,#WM_CLOSE
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    B wp_zero
c_undo MOV w1,#EM_UNDO
    B c_editmsg
c_cut MOV w1,#WM_CUT
    B c_editmsg
c_copy MOV w1,#WM_COPY
    B c_editmsg
c_paste MOV w1,#WM_PASTE
    B c_editmsg
c_delete MOV w1,#WM_CLEAR
c_editmsg
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    BL UpdateStatusBar
    B wp_zero
wp_close
    ADRP x9,hEdit
    ADD x9, x9, hEdit
    LDR x0, [x9]
    MOV w1,#EM_GETMODIFY
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    CBZ w0,wp_do_destroy
    MOV x0,x19
    ADRP x1,SavePromptText
    ADD x1,x1,SavePromptText
    ADRP x2,SavePromptTitle
    ADD x2,x2,SavePromptTitle
    MOV w3,#(MB_YESNOCANCEL+MB_ICONQUESTION)
    BL MessageBoxW
    CMP w0,#IDCANCEL
    B.EQ wp_zero
    CMP w0,#IDYES
    B.NE wp_do_destroy
    BL FileSave
    CBZ w0,wp_zero
wp_do_destroy
    MOV x0,x19
    BL DestroyWindow
    B wp_zero
wp_destroy
    BL TrayCleanup
    BL ThemeCleanup
    ADRP x9,hFont
    ADD x9, x9, hFont
    LDR x0, [x9]
    CBZ x0,wp_no_font
    BL DeleteObject
wp_no_font
    ADRP x9,hRichEdit
    ADD x9, x9, hRichEdit
    LDR x0, [x9]
    CBZ x0,wp_no_lib
    BL FreeLibrary
wp_no_lib
    MOV w0,#0
    BL PostQuitMessage
    B wp_zero
wp_setting
    BL ThemeOnSettingChange
    B wp_default
wp_dpi
    MOV x0,x21
    MOV x1,x22
    BL ThemeOnDpiChanged
    B wp_zero
wp_draw
    MOV x0,x22
    BL ThemeDrawStatusBar
    B wp_return
wp_sys
    MOV x0,x21
    BL TrayOnSysCommand
    CBNZ w0,wp_zero
    B wp_default
wp_tray
    MOV x0,x22
    BL TrayOnMessage
    B wp_zero
wp_find_message
    MOV x0,x22
    BL HandleFindReplaceMessage
wp_zero
    MOV x0,#0
wp_return
    ADD sp,sp,#64
    LDP x21,x22,[sp],#16
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
WndProc ENDP

    END
