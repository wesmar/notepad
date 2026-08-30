; Windows/Notepad constants shared by the native ARM64 modules.

NULL                    EQU 0
TRUE                    EQU 1
FALSE                   EQU 0

WM_CREATE               EQU 1
WM_DESTROY              EQU 2
WM_SIZE                 EQU 5
WM_SETFOCUS             EQU 7
WM_CLOSE                EQU 0x10
WM_COMMAND              EQU 0x111
WM_SYSCOMMAND           EQU 0x112
WM_INITMENUPOPUP         EQU 0x117
WM_SETTINGCHANGE        EQU 0x1A
WM_DRAWITEM             EQU 0x2B
WM_DPICHANGED           EQU 0x2E0
WM_TRAY                 EQU 0x8001
WM_NULL                 EQU 0
WM_KEYDOWN              EQU 0x100
WM_SETTEXT               EQU 0x000C
WM_GETTEXT               EQU 0x000D
WM_GETTEXTLENGTH         EQU 0x000E
WM_SETFONT               EQU 0x0030
WM_CUT                   EQU 0x0300
WM_COPY                  EQU 0x0301
WM_PASTE                 EQU 0x0302
WM_CLEAR                 EQU 0x0303
WM_LBUTTONDBLCLK         EQU 0x0203
WM_RBUTTONUP             EQU 0x0205

EM_GETSEL                EQU 0x00B0
EM_SETSEL                EQU 0x00B1
EM_GETLINECOUNT          EQU 0x00BA
EM_REPLACESEL            EQU 0x00C2
EM_GETMODIFY             EQU 0x00B8
EM_SETMODIFY             EQU 0x00B9
EM_LINEFROMCHAR          EQU 0x00C9
EM_LINEINDEX             EQU 0x00BB
EM_UNDO                  EQU 0x00C7
EM_CANUNDO               EQU 0x00C6
EM_SETEVENTMASK          EQU 0x0445
ENM_CHANGE               EQU 1
EN_CHANGE                EQU 0x0300

WS_OVERLAPPEDWINDOW      EQU 0x00CF0000
WS_CHILD                 EQU 0x40000000
WS_VISIBLE               EQU 0x10000000
WS_VSCROLL               EQU 0x00200000
WS_EX_CLIENTEDGE         EQU 0x00000200
ES_MULTILINE             EQU 4
ES_AUTOVSCROLL           EQU 0x40
ES_AUTOHSCROLL           EQU 0x80
ES_NOHIDESEL             EQU 0x100
SBARS_SIZEGRIP           EQU 0x100

CS_VREDRAW               EQU 1
CS_HREDRAW               EQU 2
IDC_ARROW                EQU 32512
IDI_APPLICATION          EQU 32512
COLOR_WINDOW             EQU 5
SW_HIDE                  EQU 0
SW_SHOWDEFAULT           EQU 10
SW_RESTORE               EQU 9
SM_CXSCREEN              EQU 0
SM_CYSCREEN              EQU 1

MF_STRING                EQU 0
MF_SEPARATOR             EQU 0x800
MF_POPUP                 EQU 0x10
MF_BYCOMMAND             EQU 0
MF_CHECKED               EQU 8
MF_UNCHECKED             EQU 0
MF_ENABLED               EQU 0
MF_GRAYED                EQU 1

MB_OK                    EQU 0
MB_ICONERROR             EQU 0x10
MB_ICONINFORMATION       EQU 0x40
MB_ICONQUESTION          EQU 0x20
MB_YESNOCANCEL           EQU 3
IDYES                    EQU 6
IDNO                     EQU 7
IDCANCEL                 EQU 2

VK_SHIFT                 EQU 0x10
VK_CONTROL               EQU 0x11
VK_MENU                  EQU 0x12
VK_A                     EQU 0x41
VK_F                     EQU 0x46
VK_H                     EQU 0x48
VK_N                     EQU 0x4E
VK_O                     EQU 0x4F
VK_P                     EQU 0x50
VK_S                     EQU 0x53
VK_F3                    EQU 0x72

GENERIC_READ             EQU 0x80000000
GENERIC_WRITE            EQU 0x40000000
FILE_SHARE_READ          EQU 1
CREATE_ALWAYS            EQU 2
OPEN_EXISTING            EQU 3
FILE_ATTRIBUTE_NORMAL    EQU 0x80
INVALID_HANDLE_VALUE     EQU -1
HEAP_ZERO_MEMORY         EQU 8
CP_ACP                  EQU 0
CP_UTF8                 EQU 65001

OFN_READONLY             EQU 1
OFN_OVERWRITEPROMPT      EQU 2
OFN_HIDEREADONLY         EQU 4
OFN_PATHMUSTEXIST        EQU 0x800
OFN_FILEMUSTEXIST        EQU 0x1000

SC_MINIMIZE              EQU 0xF020
NIM_ADD                  EQU 0
NIM_DELETE               EQU 2
NIF_MESSAGE              EQU 1
NIF_ICON                 EQU 2
NIF_TIP                  EQU 4
TPM_RIGHTBUTTON          EQU 2
TPM_RETURNCMD            EQU 0x100

IDM_FILENEW              EQU 1001
IDM_FILEOPEN             EQU 1002
IDM_FILESAVE             EQU 1003
IDM_FILESAVEAS           EQU 1004
IDM_FILEPRINT            EQU 1005
IDM_FILEEXIT             EQU 1006
IDM_EDITUNDO             EQU 1101
IDM_EDITCUT              EQU 1102
IDM_EDITCOPY             EQU 1103
IDM_EDITPASTE            EQU 1104
IDM_EDITDELETE           EQU 1105
IDM_EDITSELECTALL        EQU 1106
IDM_EDITFIND             EQU 1107
IDM_EDITFINDNEXT         EQU 1108
IDM_EDITFINDPREV         EQU 1109
IDM_EDITREPLACE          EQU 1110
IDM_FORMATWORDWRAP       EQU 1201
IDM_VIEWSTATUSBAR        EQU 1301
IDM_VIEWTHEMESYSTEM      EQU 1302
IDM_VIEWTHEMELIGHT       EQU 1303
IDM_VIEWTHEMEDARK        EQU 1304
IDM_HELPABOUT            EQU 1401
IDM_TRAY_RESTORE         EQU 1501
IDM_TRAY_EXIT            EQU 1502
IDC_EDITTEXT             EQU 2001
IDC_STATUSBAR            EQU 2002

THEME_MODE_SYSTEM        EQU 0
THEME_MODE_LIGHT         EQU 1
THEME_MODE_DARK          EQU 2

; Native 64-bit Windows structure sizes/offsets (ARM64 has x64 layouts).
WNDCLASSEX_SIZE          EQU 80
WC_cbSize                EQU 0
WC_style                 EQU 4
WC_lpfnWndProc           EQU 8
WC_cbClsExtra            EQU 16
WC_cbWndExtra            EQU 20
WC_hInstance             EQU 24
WC_hIcon                 EQU 32
WC_hCursor               EQU 40
WC_hbrBackground         EQU 48
WC_lpszMenuName          EQU 56
WC_lpszClassName         EQU 64
WC_hIconSm               EQU 72

MSG_SIZE                 EQU 48
MSG_hwnd                 EQU 0
MSG_message              EQU 8
MSG_wParam               EQU 16
MSG_lParam               EQU 24

OFN_SIZE                 EQU 152
OFN_lStructSize          EQU 0
OFN_hwndOwner            EQU 8
OFN_hInstance            EQU 16
OFN_lpstrFilter          EQU 24
OFN_lpstrCustomFilter    EQU 32
OFN_nMaxCustFilter       EQU 40
OFN_nFilterIndex         EQU 44
OFN_lpstrFile            EQU 48
OFN_nMaxFile             EQU 56
OFN_lpstrFileTitle       EQU 64
OFN_nMaxFileTitle        EQU 72
OFN_lpstrInitialDir      EQU 80
OFN_lpstrTitle           EQU 88
OFN_Flags                EQU 96
OFN_nFileOffset          EQU 100
OFN_nFileExtension       EQU 102
OFN_lpstrDefExt          EQU 104

NID_SIZE                 EQU 168
    END
