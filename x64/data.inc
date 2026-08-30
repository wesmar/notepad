;=============================================================================
; NOTEPAD x64 - Data Definitions (data.inc)
;=============================================================================
; This file contains:
;   - Library imports (includelib directives)
;   - Win64 API external declarations
;   - Unicode/ANSI text equates
;   - Constant definitions (window styles, messages, etc.)
;   - Structure definitions (WNDCLASSEX, MSG, etc.)
;   - Global variable declarations (EXTERNDEF)
;   - Actual data definitions (strings, variables) when MAIN_FILE is defined
;
; KEY DIFFERENCES FROM x86:
;   - Handles and pointers are 64-bit (QWORD instead of DWORD)
;   - Structures have different layouts due to pointer size and alignment
;   - EXTERN is used instead of proto for external functions
;   - Microsoft x64 ABI: first 4 args in RCX, RDX, R8, R9, rest on stack
;
; Architecture: x86-64 (AMD64)
;=============================================================================

;-----------------------------------------------------------------------------
; Import Libraries
; These link to 64-bit Windows DLLs at compile time
;-----------------------------------------------------------------------------
includelib kernel32.lib   ; Core OS functions (memory, process, file I/O)
includelib user32.lib     ; Window management, messages, UI
includelib gdi32.lib      ; Graphics Device Interface (fonts, drawing)
includelib comdlg32.lib   ; Common dialogs (Open, Save, Print, Find)
includelib shell32.lib    ; Shell functions (file paths)
includelib shlwapi.lib    ; Shell Lightweight API (PathFindFileName)
includelib advapi32.lib   ; Registry access (theme.asm reads the Windows theme)

;-----------------------------------------------------------------------------
; Win64 API External Function Declarations
; In x64 MASM, we use EXTERN instead of proto
; The :PROC suffix indicates it's a procedure
;-----------------------------------------------------------------------------
EXTERN GetModuleHandleW:PROC
EXTERN GetCommandLineW:PROC
EXTERN ExitProcess:PROC
EXTERN RegisterClassExW:PROC
EXTERN CreateWindowExW:PROC
EXTERN ShowWindow:PROC
EXTERN UpdateWindow:PROC
EXTERN GetMessageW:PROC
EXTERN TranslateMessage:PROC
EXTERN DispatchMessageW:PROC
EXTERN DefWindowProcW:PROC
EXTERN LoadIconW:PROC
EXTERN LoadCursorW:PROC
EXTERN CreateMenu:PROC
EXTERN CreatePopupMenu:PROC
EXTERN AppendMenuW:PROC
EXTERN GetSystemMetrics:PROC
EXTERN SendMessageW:PROC
EXTERN MoveWindow:PROC
EXTERN EnableMenuItem:PROC
EXTERN GetMenu:PROC
EXTERN DrawMenuBar:PROC
EXTERN CheckMenuItem:PROC
EXTERN IsClipboardFormatAvailable:PROC
EXTERN MessageBoxW:PROC
EXTERN PostQuitMessage:PROC
EXTERN DeleteObject:PROC
EXTERN GetObjectW:PROC
EXTERN GetOpenFileNameW:PROC
EXTERN GetSaveFileNameW:PROC
EXTERN CreateFileW:PROC
EXTERN GetFileSize:PROC
EXTERN GetProcessHeap:PROC
EXTERN HeapAlloc:PROC
EXTERN HeapFree:PROC
EXTERN ReadFile:PROC
EXTERN WriteFile:PROC
EXTERN CloseHandle:PROC
EXTERN SetWindowTextW:PROC
EXTERN CreateFontIndirectW:PROC
EXTERN lstrcpyW:PROC
EXTERN lstrcmpW:PROC
EXTERN DestroyWindow:PROC
EXTERN SetFocus:PROC
EXTERN GetKeyState:PROC
EXTERN GetClientRect:PROC
EXTERN LoadLibraryW:PROC
EXTERN FreeLibrary:PROC
EXTERN wsprintfW:PROC
EXTERN PrintDlgW:PROC
EXTERN StartDocW:PROC
EXTERN StartPage:PROC
EXTERN EndPage:PROC
EXTERN EndDoc:PROC
EXTERN TextOutW:PROC
EXTERN DeleteDC:PROC
EXTERN RtlZeroMemory:PROC
EXTERN MessageBeep:PROC
EXTERN lstrlenW:PROC
EXTERN MultiByteToWideChar:PROC
EXTERN PathFindFileNameW:PROC
EXTERN RegisterWindowMessageW:PROC
EXTERN FindTextW:PROC
EXTERN ReplaceTextW:PROC
EXTERN IsDialogMessageW:PROC
EXTERN GetProcAddress:PROC
EXTERN RegOpenKeyExW:PROC
EXTERN RegQueryValueExW:PROC
EXTERN RegCloseKey:PROC
EXTERN CheckMenuRadioItem:PROC
EXTERN InvalidateRect:PROC
EXTERN GetDC:PROC
EXTERN ReleaseDC:PROC
EXTERN GetDeviceCaps:PROC
EXTERN SetWindowPos:PROC
EXTERN MulDiv:PROC
EXTERN FillRect:PROC
EXTERN SetTextColor:PROC
EXTERN SetBkMode:PROC
EXTERN DrawTextW:PROC
EXTERN CreateSolidBrush:PROC
EXTERN Shell_NotifyIconW:PROC
EXTERN TrackPopupMenu:PROC
EXTERN SetForegroundWindow:PROC
EXTERN GetCursorPos:PROC
EXTERN DestroyMenu:PROC
EXTERN PostMessageW:PROC

;-----------------------------------------------------------------------------
; Unicode/ANSI Text Equates
; These map generic function names to their Unicode (W) versions
;-----------------------------------------------------------------------------
GetModuleHandle TEXTEQU <GetModuleHandleW>
GetCommandLine TEXTEQU <GetCommandLineW>
RegisterClassEx TEXTEQU <RegisterClassExW>
CreateWindowEx TEXTEQU <CreateWindowExW>
GetMessage TEXTEQU <GetMessageW>
DispatchMessage TEXTEQU <DispatchMessageW>
DefWindowProc TEXTEQU <DefWindowProcW>
LoadIcon TEXTEQU <LoadIconW>
LoadCursor TEXTEQU <LoadCursorW>
AppendMenu TEXTEQU <AppendMenuW>
SendMessage TEXTEQU <SendMessageW>
MessageBox TEXTEQU <MessageBoxW>
GetOpenFileName TEXTEQU <GetOpenFileNameW>
GetSaveFileName TEXTEQU <GetSaveFileNameW>
CreateFile TEXTEQU <CreateFileW>
SetWindowText TEXTEQU <SetWindowTextW>
CreateFontIndirect TEXTEQU <CreateFontIndirectW>
lstrcpy TEXTEQU <lstrcpyW>
lstrcmp TEXTEQU <lstrcmpW>
GetObject TEXTEQU <GetObjectW>
LoadLibrary TEXTEQU <LoadLibraryW>
PrintDlg TEXTEQU <PrintDlgW>
StartDoc TEXTEQU <StartDocW>
TextOut TEXTEQU <TextOutW>
wsprintf TEXTEQU <wsprintfW>
lstrlen TEXTEQU <lstrlenW>
RegisterWindowMessage TEXTEQU <RegisterWindowMessageW>
FindText TEXTEQU <FindTextW>
ReplaceText TEXTEQU <ReplaceTextW>
IsDialogMessage TEXTEQU <IsDialogMessageW>

;-----------------------------------------------------------------------------
; Boolean and Common Constants
;-----------------------------------------------------------------------------
NULL               equ 0
TRUE               equ 1
FALSE              equ 0
IDYES              equ 6
IDNO               equ 7
IDCANCEL           equ 2
INVALID_HANDLE_VALUE equ -1
HEAP_ZERO_MEMORY   equ 8
CP_ACP             equ 0
CP_UTF8            equ 65001
WS_OVERLAPPEDWINDOW equ 00CF0000h
WS_CHILD           equ 40000000h
WS_VISIBLE         equ 10000000h
WS_VSCROLL         equ 00200000h
WS_HSCROLL         equ 00100000h
WS_EX_CLIENTEDGE   equ 00000200h
CS_HREDRAW         equ 0002h
CS_VREDRAW         equ 0001h
SW_SHOWDEFAULT     equ 10
COLOR_WINDOW       equ 5
ES_MULTILINE       equ 4h
ES_AUTOVSCROLL     equ 40h
ES_AUTOHSCROLL     equ 80h
ES_NOHIDESEL       equ 100h
WM_CREATE          equ 1
WM_SIZE            equ 5
WM_INITMENUPOPUP   equ 27h
WM_COMMAND         equ 111h
WM_CLOSE           equ 10h
WM_DESTROY         equ 2
WM_SETFOCUS        equ 7
WM_KEYDOWN         equ 100h

VK_SHIFT           equ 10h
VK_CONTROL         equ 11h
VK_MENU            equ 12h
VK_A               equ 41h
VK_F               equ 46h
VK_H               equ 48h
VK_N               equ 4Eh
VK_O               equ 4Fh
VK_P               equ 50h
VK_S               equ 53h
VK_F3              equ 72h

WM_SETTEXT         equ 0Ch
WM_GETTEXT         equ 0Dh
WM_GETTEXTLENGTH   equ 0Eh
WM_SETFONT         equ 30h
WM_CUT             equ 300h
WM_COPY            equ 301h
WM_PASTE           equ 302h
WM_CLEAR           equ 303h

EM_GETSEL          equ 0B0h
EM_SETSEL          equ 0B1h
EM_CANUNDO         equ 0B6h
EM_UNDO            equ 0B7h
EM_GETMODIFY       equ 0B8h
EM_SETMODIFY       equ 0B9h
EM_GETLINECOUNT    equ 0BAh
EM_LINEINDEX       equ 0BBh
EM_REPLACESEL      equ 0C2h
EM_LINEFROMCHAR    equ 0C9h
EM_SCROLLCARET     equ 0431h
EM_EXGETSEL        equ 0434h
EM_EXSETSEL        equ 0437h
EM_FINDTEXTEX      equ 044Fh
EM_GETCHARFORMAT   equ 1082
EM_SETCHARFORMAT   equ 1092
EM_SETEVENTMASK    equ 1093
EM_GETTEXTLENGTHEX equ 1095

GTL_DEFAULT        equ 0
GTL_USECRLF        equ 1
GTL_PRECISE        equ 2
GTL_CLOSE          equ 4
GTL_NUMCHARS       equ 8
GTL_NUMBYTES       equ 16

SCF_SELECTION      equ 1
SCF_ALL            equ 4
EN_CHANGE          equ 300h
ENM_CHANGE         equ 1h

CFM_BOLD           equ 1h
CFM_ITALIC         equ 2h
CFM_UNDERLINE      equ 4h
CFM_STRIKEOUT      equ 8h
CFM_FACE           equ 20000000h
CFM_SIZE           equ 80000000h
CFM_CHARSET        equ 8000000h

CFE_BOLD           equ 1h
CFE_ITALIC         equ 2h
CFE_UNDERLINE      equ 4h
CFE_STRIKEOUT      equ 8h

SB_SETTEXT         equ 40Bh
SM_CXSCREEN        equ 0
SM_CYSCREEN        equ 1

MF_STRING          equ 0h
MF_ENABLED         equ 0h
MF_GRAYED          equ 1h
MF_CHECKED         equ 8h
MF_UNCHECKED       equ 0h
MF_POPUP           equ 10h
MF_SEPARATOR       equ 800h
MF_BYCOMMAND       equ 0h

MB_OK              equ 0h
MB_YESNOCANCEL     equ 3h
MB_ICONQUESTION    equ 20h
MB_ICONINFORMATION equ 40h
MB_ICONERROR       equ 10h

IDI_APPLICATION    equ 32512
IDC_ARROW          equ 32512
GENERIC_READ       equ 80000000h
GENERIC_WRITE      equ 40000000h
FILE_SHARE_READ    equ 1h
CREATE_ALWAYS      equ 2h
OPEN_EXISTING      equ 3h
FILE_ATTRIBUTE_NORMAL equ 80h

OFN_OVERWRITEPROMPT equ 2h
OFN_HIDEREADONLY   equ 4h
OFN_PATHMUSTEXIST  equ 800h
OFN_FILEMUSTEXIST  equ 1000h

CF_UNICODETEXT     equ 13

PD_RETURNDC        equ 100h
PD_NOPAGENUMS      equ 8h
PD_NOSELECTION     equ 4h

SBARS_SIZEGRIP     equ 100h
SW_HIDE            equ 0
SW_SHOW            equ 5

DWMWA_SYSTEMBACKDROP_TYPE equ 38
DWMWA_MICA_EFFECT  equ 1029
DWMSBT_MAINWINDOW  equ 2

IDM_FILENEW        equ 1001
IDM_FILEOPEN       equ 1002
IDM_FILESAVE       equ 1003
IDM_FILESAVEAS     equ 1004
IDM_FILEPRINT      equ 1005
IDM_FILEEXIT       equ 1006
IDM_EDITUNDO       equ 2001
IDM_EDITCUT        equ 2002
IDM_EDITCOPY       equ 2003
IDM_EDITPASTE      equ 2004
IDM_EDITDELETE     equ 2005
IDM_EDITSELECTALL  equ 2006
IDM_EDITFIND       equ 2007
IDM_EDITFINDNEXT   equ 2008
IDM_EDITFINDPREV   equ 2010
IDM_EDITREPLACE    equ 2011
IDM_FORMATWORDWRAP equ 3001
IDM_VIEWSTATUSBAR  equ 4001
IDM_VIEWTHEMESYSTEM equ 4002      ; Keep 4002..4004 consecutive - see THEME_MODE_*
IDM_VIEWTHEMELIGHT  equ 4003
IDM_VIEWTHEMEDARK   equ 4004
IDM_HELPABOUT      equ 5001
IDC_EDITTEXT       equ 100
IDC_STATUSBAR      equ 101

FR_DOWN            equ 00000001h
FR_WHOLEWORD       equ 00000002h
FR_MATCHCASE       equ 00000004h
FR_FINDNEXT        equ 00000008h
FR_REPLACE         equ 00000010h
FR_REPLACEALL      equ 00000020h
FR_DIALOGTERM      equ 00000040h

;=============================================================================
; STRUCTURE DEFINITIONS (64-bit)
;=============================================================================
; These structures match the Windows SDK definitions for 64-bit
; KEY DIFFERENCES FROM 32-bit:
;   - All handles and pointers are QWORD (8 bytes) instead of DWORD (4 bytes)
;   - Padding fields are required for proper alignment
;   - 64-bit pointers must be 8-byte aligned
;=============================================================================

;-----------------------------------------------------------------------------
; WNDCLASSEX - Extended Window Class Structure (64-bit)
; Note: lpfnWndProc and all handles are 64-bit pointers
;-----------------------------------------------------------------------------
WNDCLASSEX STRUCT
    cbSize          dd ?              ; Size of structure
    style           dd ?              ; Class style flags (CS_*)
    lpfnWndProc     dq ?              ; 64-bit pointer to window procedure
    cbClsExtra      dd ?              ; Extra bytes after class
    cbWndExtra      dd ?              ; Extra bytes after window instance
    hInstance       dq ?              ; 64-bit module instance handle
    hIcon           dq ?              ; 64-bit large icon handle
    hCursor         dq ?              ; 64-bit cursor handle
    hbrBackground   dq ?              ; 64-bit background brush handle
    lpszMenuName    dq ?              ; 64-bit pointer to menu name
    lpszClassName   dq ?              ; 64-bit pointer to class name
    hIconSm         dq ?              ; 64-bit small icon handle
WNDCLASSEX ENDS

;-----------------------------------------------------------------------------
; MSG - Message Structure (64-bit)
; Note: hwnd, wParam, and lParam are 64-bit
;-----------------------------------------------------------------------------
MSG STRUCT
    hwnd            dq ?              ; 64-bit window handle
    message         dd ?              ; Message identifier (WM_*)
    padding1        dd ?              ; Padding for alignment
    wParam          dq ?              ; 64-bit first message parameter
    lParam          dq ?              ; 64-bit second message parameter
    time            dd ?              ; Time message was posted
    pt_x            dd ?              ; Cursor X position
    pt_y            dd ?              ; Cursor Y position
    padding2        dd ?              ; Padding for 8-byte alignment
MSG ENDS

;-----------------------------------------------------------------------------
; OPENFILENAMESTRUCT - Open/Save File Dialog Structure (64-bit)
; Note: Multiple padding fields for 64-bit pointer alignment
;-----------------------------------------------------------------------------
OPENFILENAMESTRUCT STRUCT
    lStructSize     dd ?              ; Size of structure
    padding1        dd ?              ; Padding before 64-bit hwndOwner
    hwndOwner       dq ?              ; 64-bit parent window handle
    hInstance       dq ?              ; 64-bit instance for template
    lpstrFilter     dq ?              ; 64-bit pointer to filter string
    lpstrCustomFilter dq ?            ; 64-bit custom filter buffer
    nMaxCustFilter  dd ?              ; Size of custom filter buffer
    nFilterIndex    dd ?              ; Default filter index
    lpstrFile       dq ?              ; 64-bit pointer to filename buffer
    nMaxFile        dd ?              ; Size of filename buffer
    padding2        dd ?              ; Padding
    lpstrFileTitle  dq ?              ; 64-bit pointer to file title buffer
    nMaxFileTitle   dd ?              ; Size of file title buffer
    padding3        dd ?              ; Padding
    lpstrInitialDir dq ?              ; 64-bit pointer to initial directory
    lpstrTitle      dq ?              ; 64-bit pointer to dialog title
    Flags           dd ?              ; Dialog flags (OFN_*)
    nFileOffset     dw ?              ; Offset to filename in lpstrFile
    nFileExtension  dw ?              ; Offset to extension
    lpstrDefExt     dq ?              ; 64-bit pointer to default extension
    lCustData       dq ?              ; 64-bit application-defined data
    lpfnHook        dq ?              ; 64-bit hook procedure
    lpTemplateName  dq ?              ; 64-bit custom template name
    pvReserved      dq ?              ; Reserved (Vista+)
    dwReserved      dd ?              ; Reserved
    FlagsEx         dd ?              ; Extended flags (Vista+)
OPENFILENAMESTRUCT ENDS

;-----------------------------------------------------------------------------
; LOGFONT - Logical Font Structure
; Same layout as 32-bit (no pointers)
;-----------------------------------------------------------------------------
LOGFONT STRUCT
    lfHeight        dd ?              ; Font height (negative = char height)
    lfWidth         dd ?              ; Average character width
    lfEscapement    dd ?              ; Angle of rotation
    lfOrientation   dd ?              ; Character orientation
    lfWeight        dd ?              ; Font weight (400=normal, 700=bold)
    lfItalic        db ?              ; Italic flag
    lfUnderline     db ?              ; Underline flag
    lfStrikeOut     db ?              ; Strikeout flag
    lfCharSet       db ?              ; Character set
    lfOutPrecision  db ?              ; Output precision
    lfClipPrecision db ?              ; Clipping precision
    lfQuality       db ?              ; Output quality
    lfPitchAndFamily db ?             ; Pitch and font family
    lfFaceName      db 64 dup(?)      ; Font face name
LOGFONT ENDS

;-----------------------------------------------------------------------------
; PRINTDLGSTRUCT - Print Dialog Structure (64-bit)
;-----------------------------------------------------------------------------
PRINTDLGSTRUCT STRUCT
    lStructSize     dd ?              ; Size of structure
    padding1        dd ?              ; Padding for alignment
    hwndOwner       dq ?              ; 64-bit parent window handle
    hDevMode        dq ?              ; 64-bit DEVMODE handle
    hDevNames       dq ?              ; 64-bit DEVNAMES handle
    hDC             dq ?              ; 64-bit printer device context
    Flags           dd ?              ; Dialog flags (PD_*)
    nFromPage       dw ?              ; Start page
    nToPage         dw ?              ; End page
    nMinPage        dw ?              ; Minimum page
    nMaxPage        dw ?              ; Maximum page
    nCopies         dw ?              ; Number of copies
    padding2        dw ?              ; Padding for alignment
    hInstance       dq ?              ; 64-bit instance for template
    lCustData       dq ?              ; 64-bit application data
    lpfnPrintHook   dq ?              ; 64-bit print hook
    lpfnSetupHook   dq ?              ; 64-bit setup hook
    lpPrintTemplateName dq ?          ; 64-bit print template
    lpSetupTemplateName dq ?          ; 64-bit setup template
    hPrintTemplate  dq ?              ; 64-bit print template handle
    hSetupTemplate  dq ?              ; 64-bit setup template handle
PRINTDLGSTRUCT ENDS

;-----------------------------------------------------------------------------
; DOCINFOSTRUCT - Document Information Structure (64-bit)
;-----------------------------------------------------------------------------
DOCINFOSTRUCT STRUCT
    cbSize          dd ?              ; Size of structure
    padding1        dd ?              ; Padding for alignment
    lpszDocName     dq ?              ; 64-bit pointer to document name
    lpszOutput      dq ?              ; 64-bit pointer to output file
    lpszDatatype    dq ?              ; 64-bit pointer to data type
    fwType          dd ?              ; Flags
    padding2        dd ?              ; Padding for alignment
DOCINFOSTRUCT ENDS

;-----------------------------------------------------------------------------
; RECTSTRUCT - Rectangle Structure
; Same layout as 32-bit (no pointers)
;-----------------------------------------------------------------------------
RECTSTRUCT STRUCT
    left            dd ?              ; X coordinate of upper-left
    top             dd ?              ; Y coordinate of upper-left
    right           dd ?              ; X coordinate of lower-right
    bottom          dd ?              ; Y coordinate of lower-right
RECTSTRUCT ENDS

;-----------------------------------------------------------------------------
; CHARRANGE - Character Range Structure
; Same layout as 32-bit (no pointers)
;-----------------------------------------------------------------------------
CHARRANGE STRUCT
    cpMin           dd ?              ; Start of range
    cpMax           dd ?              ; End of range
CHARRANGE ENDS

;-----------------------------------------------------------------------------
; CHARFORMAT2 - Character Formatting Structure
; Same layout as 32-bit (no pointers in this struct)
;-----------------------------------------------------------------------------
CHARFORMAT2 STRUCT
    cbSize          dd ?              ; Size of structure
    dwMask          dd ?              ; Which attributes are valid
    dwEffects       dd ?              ; Character effects
    yHeight         dd ?              ; Character height in twips
    yOffset         dd ?              ; Character offset from baseline
    crTextColor     dd ?              ; Text color
    bCharSet        db ?              ; Character set
    bPitchAndFamily db ?              ; Pitch and font family
    szFaceName      db 64 dup(?)      ; Font face name
    wWeight         dw ?              ; Font weight
    sSpacing        dw ?              ; Character spacing
    crBackColor     dd ?              ; Background color
    lcid            dd ?              ; Locale ID
    dwReserved      dd ?              ; Reserved
    sStyle          dw ?              ; Style
    wKerning        dw ?              ; Kerning size
    bUnderlineType  db ?              ; Underline type
    bAnimation      db ?              ; Animation type
    bRevAuthor      db ?              ; Revision author
    bReserved1      db ?              ; Reserved
CHARFORMAT2 ENDS

;-----------------------------------------------------------------------------
; FINDREPLACE - Find/Replace Dialog Structure (64-bit)
;-----------------------------------------------------------------------------
FINDREPLACE STRUCT
    lStructSize     dd ?              ; Size of structure
    padding1        dd ?              ; Padding for alignment
    hwndOwner       dq ?              ; 64-bit parent window handle
    hInstance       dq ?              ; 64-bit instance handle
    Flags           dd ?              ; Dialog flags (FR_*)
    padding2        dd ?              ; Padding for alignment
    lpstrFindWhat   dq ?              ; 64-bit pointer to search buffer
    lpstrReplaceWith dq ?             ; 64-bit pointer to replace buffer
    wFindWhatLen    dw ?              ; Size of find buffer
    wReplaceWithLen dw ?              ; Size of replace buffer
    padding3        dd ?              ; Padding for alignment
    lCustData       dq ?              ; 64-bit application data
    lpfnHook        dq ?              ; 64-bit hook procedure
    lpTemplateName  dq ?              ; 64-bit template name
FINDREPLACE ENDS

;-----------------------------------------------------------------------------
; FINDTEXTEX - Extended Find Text Structure (64-bit)
; Note: lpstrText is a 64-bit pointer
;-----------------------------------------------------------------------------
FINDTEXTEX STRUCT
    chrg            CHARRANGE <>      ; Range to search within
    lpstrText       dq ?              ; 64-bit pointer to search text
    chrgText        CHARRANGE <>      ; Range of found text (output)
FINDTEXTEX ENDS

;-----------------------------------------------------------------------------
; GETTEXTLENGTHEX - Get Text Length Extended Structure
; Same layout as 32-bit (no pointers)
;-----------------------------------------------------------------------------
GETTEXTLENGTHEX STRUCT
    flags           dd ?              ; Flags (GTL_*)
    codepage        dd ?              ; Codepage for conversion
GETTEXTLENGTHEX ENDS

;=============================================================================
; DATA SECTION (64-bit)
;=============================================================================
; EXTERNDEF declares variables that may be defined in another module
; Note: Handles and pointers are QWORD (8 bytes) in 64-bit
;=============================================================================
;-----------------------------------------------------------------------------
; Theme constants (theme.asm)
;-----------------------------------------------------------------------------
; Selected mode. The three values are consecutive and are added to
; IDM_VIEWTHEMESYSTEM to reach the matching menu command, so keep them so.
THEME_MODE_SYSTEM  equ 0          ; Follow the Windows setting (default)
THEME_MODE_LIGHT   equ 1          ; Always light, ignore Windows
THEME_MODE_DARK    equ 2          ; Always dark, ignore Windows

; Editor colours, COLORREF (0x00BBGGRR)
THEME_DARK_BG      equ 001E1E1Eh  ; Editor background, dark
THEME_DARK_TEXT    equ 00DCDCDCh  ; Editor text, dark
THEME_LIGHT_BG     equ 00FFFFFFh  ; Editor background, light
THEME_LIGHT_TEXT   equ 000000000h ; Editor text, light

; DwmSetWindowAttribute: 20 is current, 19 is the pre-19041 spelling
DWMWA_USE_IMMERSIVE_DARK_MODE     equ 20
DWMWA_USE_IMMERSIVE_DARK_MODE_OLD equ 19

EM_SETBKGNDCOLOR   equ 1091       ; WM_USER+67, RichEdit background
CFM_COLOR          equ 40000000h  ; CHARFORMAT2: crTextColor is valid
WM_SETTINGCHANGE   equ 1Ah        ; Windows setting changed, theme included

;-----------------------------------------------------------------------------
; Per-monitor DPI (theme.asm)
;-----------------------------------------------------------------------------
; The manifest declares PerMonitorV2, which tells Windows to stop scaling the
; window on our behalf. Everything the window draws must therefore follow the
; DPI itself, and WM_DPICHANGED is where that happens.
WM_DPICHANGED      equ 02E0h

;-----------------------------------------------------------------------------
; System tray (tray.asm)
;-----------------------------------------------------------------------------
; Shift+Minimise hides the window to the notification area instead of the task
; bar. Plain Minimise keeps its ordinary meaning - the shortcut is an addition,
; never a replacement, so nobody loses a window by reflex.
WM_SYSCOMMAND      equ 112h
SC_MINIMIZE        equ 0F020h     ; wParam of WM_SYSCOMMAND, low 4 bits reserved
WM_TRAY            equ 8001h      ; WM_APP+1, our own tray callback message
SW_RESTORE         equ 9
WM_LBUTTONDBLCLK   equ 203h
WM_RBUTTONUP       equ 205h

; Shell_NotifyIcon
; NOTIFYICONDATAW V1: 168 bytes on x64, the size every Windows since 2000
; accepts. Nothing here needs a field beyond it.
NID_CBSIZE         equ 168
NIM_ADD            equ 0
NIM_DELETE         equ 2
NIF_MESSAGE        equ 1
NIF_ICON           equ 2
NIF_TIP            equ 4

; TrackPopupMenu
TPM_RIGHTBUTTON    equ 2
TPM_RETURNCMD      equ 100h

IDM_TRAY_RESTORE   equ 6001
IDM_TRAY_EXIT      equ 6002
;-----------------------------------------------------------------------------
; Owner-drawn status bar (theme.asm)
;-----------------------------------------------------------------------------
; comctl32 fills the status bar background from a system colour that no message
; overrides, so in dark mode the part is marked SBT_OWNERDRAW and painted here.
; In light mode the control is left to draw itself, which it does correctly.
WM_DRAWITEM        equ 2Bh
SBT_OWNERDRAW      equ 1000h      ; SB_SETTEXT: lParam is app data, not text
TRANSPARENT        equ 1          ; SetBkMode: leave the background alone
DT_LEFT            equ 0
DT_VCENTER         equ 4
DT_SINGLELINE      equ 20h
DT_NOPREFIX        equ 800h       ; An ampersand in a path is not an accelerator

; DRAWITEMSTRUCT field offsets, x64 layout
DIS_HDC            equ 32
DIS_RCITEM         equ 40
DIS_ITEMDATA       equ 56

THEME_DARK_SB_BG   equ 002D2D2Dh  ; Status bar background, dark
THEME_DARK_SB_TEXT equ 00C8C8C8h  ; Status bar text, dark
SB_TEXT_INSET      equ 6          ; Left margin comctl32 itself uses
LOGPIXELSX         equ 88         ; GetDeviceCaps index: horizontal DPI
BASE_DPI           equ 96         ; The DPI the hardcoded sizes were written for
BASE_FONT_HEIGHT   equ 16         ; Editor font height at BASE_DPI, in pixels
SWP_NOZORDER       equ 4
SWP_NOACTIVATE     equ 10h

HKEY_CURRENT_USER  equ 80000001h
KEY_READ           equ 20019h
.DATA

;-----------------------------------------------------------------------------
; Global Handle Variables (64-bit)
; In 64-bit Windows, handles are 8 bytes (QWORD)
;-----------------------------------------------------------------------------
EXTERNDEF hInstance:QWORD         ; 64-bit application instance handle
EXTERNDEF hWnd:QWORD              ; 64-bit main window handle
EXTERNDEF hEdit:QWORD             ; 64-bit RichEdit control handle
EXTERNDEF hStatusBar:QWORD        ; 64-bit status bar control handle
EXTERNDEF hMenu:QWORD             ; 64-bit main menu handle
EXTERNDEF hFont:QWORD             ; 64-bit editor font handle
EXTERNDEF hRichEdit:QWORD         ; 64-bit RichEdit library handle
EXTERNDEF CommandLine:QWORD       ; 64-bit command line string pointer

;-----------------------------------------------------------------------------
; Window Position and Size (still DWORD - pixel values)
;-----------------------------------------------------------------------------
EXTERNDEF x:DWORD                 ; Window X position
EXTERNDEF y:DWORD                 ; Window Y position
EXTERNDEF winWidth:DWORD          ; Client area width
EXTERNDEF winHeight:DWORD         ; Client area height (minus status bar)

;-----------------------------------------------------------------------------
; Application State Variables (still DWORD - flags)
;-----------------------------------------------------------------------------
EXTERNDEF WordWrap:DWORD          ; Word wrap enabled flag (0 or 1)
EXTERNDEF StatusBarVisible:DWORD  ; Status bar visible flag (0 or 1)

;-----------------------------------------------------------------------------
; File Name Buffers (Unicode WORD arrays)
;-----------------------------------------------------------------------------
EXTERNDEF OpenFilename:WORD       ; Currently open file path (520 chars)
EXTERNDEF SaveFilename:WORD       ; Save dialog file path buffer
EXTERNDEF FileTitle:WORD          ; Filename without path

;-----------------------------------------------------------------------------
; Dialog Structures (64-bit versions)
;-----------------------------------------------------------------------------
EXTERNDEF OFNOpen:OPENFILENAMESTRUCT    ; Open File dialog structure
EXTERNDEF OFNSave:OPENFILENAMESTRUCT    ; Save File dialog structure
EXTERNDEF LOGFONTStruct:LOGFONT         ; Font specification structure

;-----------------------------------------------------------------------------
; Find/Replace Dialog Variables
;-----------------------------------------------------------------------------
EXTERNDEF FindReplaceStruct:FINDREPLACE  ; Find/Replace dialog structure
EXTERNDEF FindBuffer:WORD         ; Search text buffer (256 chars)
EXTERNDEF ReplaceBuffer:WORD      ; Replace text buffer (256 chars)
EXTERNDEF uFindReplaceMsg:DWORD   ; Registered message ID (still DWORD)
EXTERNDEF hFindReplaceDlg:QWORD   ; 64-bit Find/Replace dialog handle

;-----------------------------------------------------------------------------
; String Constants (Unicode WORD arrays)
;-----------------------------------------------------------------------------
EXTERNDEF ClassName:WORD          ; Window class name
EXTERNDEF WindowTitle:WORD        ; Default window title
EXTERNDEF RichEditClassName:WORD  ; RichEdit control class name
EXTERNDEF RichEditLib:WORD        ; RichEdit DLL name
EXTERNDEF StatusBarClassName:WORD ; Status bar class name
EXTERNDEF DefaultFontName:WORD    ; Default editor font name
EXTERNDEF FallbackFontName:WORD   ; Fallback editor font name
EXTERNDEF FilterText:WORD         ; File dialog filter string
EXTERNDEF DefExt:WORD             ; Default file extension
EXTERNDEF SavePromptText:WORD     ; "Save changes?" message
EXTERNDEF SavePromptTitle:WORD    ; Save prompt dialog title
EXTERNDEF EmptyString:WORD        ; Empty string (just null terminator)
EXTERNDEF AboutTitle:WORD         ; About dialog title
EXTERNDEF AboutText:WORD          ; About dialog message

;-----------------------------------------------------------------------------
; Menu Item Strings
;-----------------------------------------------------------------------------
EXTERNDEF MenuFile:WORD           ; "&File" menu
EXTERNDEF MenuEdit:WORD           ; "&Edit" menu
EXTERNDEF MenuFormat:WORD         ; "F&ormat" menu
EXTERNDEF MenuView:WORD           ; "&View" menu
EXTERNDEF MenuHelp:WORD           ; "&Help" menu
EXTERNDEF MenuNew:WORD            ; "&New\tCtrl+N"
EXTERNDEF MenuOpen:WORD           ; "&Open...\tCtrl+O"
EXTERNDEF MenuSave:WORD           ; "&Save\tCtrl+S"
EXTERNDEF MenuSaveAs:WORD         ; "Save &As...\tCtrl+Shift+S"
EXTERNDEF MenuPrint:WORD          ; "&Print...\tCtrl+P"
EXTERNDEF MenuExit:WORD           ; "E&xit"
EXTERNDEF MenuUndo:WORD           ; "&Undo\tCtrl+Z"
EXTERNDEF MenuCut:WORD            ; "Cu&t\tCtrl+X"
EXTERNDEF MenuCopy:WORD           ; "&Copy\tCtrl+C"
EXTERNDEF MenuPaste:WORD          ; "&Paste\tCtrl+V"
EXTERNDEF MenuDelete:WORD         ; "De&lete\tDel"
EXTERNDEF MenuSelectAll:WORD      ; "Select &All\tCtrl+A"
EXTERNDEF MenuWordWrap:WORD       ; "&Word Wrap"
EXTERNDEF MenuStatusBar:WORD      ; "Status &Bar"
EXTERNDEF MenuTheme:WORD          ; "&Theme" submenu
EXTERNDEF MenuThemeSystem:WORD    ; "Use &System Setting"
EXTERNDEF MenuThemeLight:WORD     ; "&Light"
EXTERNDEF MenuThemeDark:WORD      ; "&Dark"
EXTERNDEF g_themeMode:DWORD       ; THEME_MODE_* currently selected
EXTERNDEF g_isDark:DWORD          ; Resolved: 1 = paint dark, 0 = paint light
EXTERNDEF MenuTrayRestore:WORD    ; Tray context menu: "Restore"
EXTERNDEF MenuTrayExit:WORD       ; Tray context menu: "Exit"
EXTERNDEF TrayTipText:WORD        ; Tooltip shown over the tray icon
EXTERNDEF MenuAbout:WORD          ; "&About"
EXTERNDEF MenuFind:WORD           ; "&Find...\tCtrl+F"
EXTERNDEF MenuFindNext:WORD       ; "Find &Next\tF3"
EXTERNDEF MenuFindPrev:WORD       ; "Find Pre&vious\tShift+F3"
EXTERNDEF MenuReplace:WORD        ; "&Replace...\tCtrl+H"

;-----------------------------------------------------------------------------
; Miscellaneous Strings
;-----------------------------------------------------------------------------
EXTERNDEF FindReplaceMsgStr:WORD  ; Message name for RegisterWindowMessage
EXTERNDEF DwmApiDllName:WORD      ; "dwmapi.dll"
EXTERNDEF DwmSetWindowAttributeName:BYTE ; "DwmSetWindowAttribute"
EXTERNDEF BOM_UTF16LE:WORD        ; UTF-16 LE Byte Order Mark (0xFEFF)
EXTERNDEF TitleFormat:WORD        ; "%s - Notepad" format string
EXTERNDEF TitleFormatModified:WORD ; "*%s - Notepad" format string
EXTERNDEF UntitledModified:WORD   ; "*Untitled - Notepad"
EXTERNDEF OutOfMemoryText:WORD    ; Out of memory error message
EXTERNDEF OutOfMemoryTitle:WORD   ; Out of memory error title

;=============================================================================
; MAIN_FILE DATA DEFINITIONS
;=============================================================================
; This section is only compiled when MAIN_FILE is defined (in main.asm)
; It contains the actual variable definitions (not just declarations)
;
; Unicode strings are stored as arrays of WORDs (2 bytes per character)
;=============================================================================
IFDEF MAIN_FILE
    ;-------------------------------------------------------------------------
    ; Unicode Constants and Strings
    ;-------------------------------------------------------------------------
    BOM_UTF16LE        dw 0FEFFh      ; UTF-16 Little-Endian Byte Order Mark
    ClassName          dw "N", "o", "t", "e", "p", "a", "d", "C", "l", "a", "s", "s", 0
    WindowTitle        dw "U", "n", "t", "i", "t", "l", "e", "d", " ", "-", " ", "N", "o", "t", "e", "p", "a", "d", 0
    RichEditClassName  dw "R", "i", "c", "h", "E", "d", "i", "t", "2", "0", "W", 0
    RichEditLib        dw "R", "i", "c", "h", "e", "d", "2", "0", ".", "d", "l", "l", 0
    StatusBarClassName dw "m", "s", "c", "t", "l", "s", "_", "s", "t", "a", "t", "u", "s", "b", "a", "r", "3", "2", 0
    DefaultFontName    dw "S", "e", "g", "o", "e", " ", "U", "I", 0
    FallbackFontName   dw "T", "a", "h", "o", "m", "a", 0
    MenuFile           dw "&", "F", "i", "l", "e", 0
    MenuEdit           dw "&", "E", "d", "i", "t", 0
    MenuFormat         dw "F", "&", "o", "r", "m", "a", "t", 0
    MenuView           dw "&", "V", "i", "e", "w", 0
    MenuHelp           dw "&", "H", "e", "l", "p", 0
    SavePromptText     dw "T", "h", "e", " ", "t", "e", "x", "t", " ", "i", "n", " ", "t", "h", "e", " ", "U", "n", "t", "i", "t", "l", "e", "d", " ", "f", "i", "l", "e", " ", "h", "a", "s", " ", "c", "h", "a", "n", "g", "e", "d", ".", 13, 0, 10, 0
                       dw "D", "o", " ", "y", "o", "u", " ", "w", "a", "n", "t", " ", "t", "o", " ", "s", "a", "v", "e", " ", "t", "h", "e", " ", "c", "h", "a", "n", "g", "e", "s", "?", 0
    SavePromptTitle    dw "N", "o", "t", "e", "p", "a", "d", 0
    FilterText         dw "T", "e", "x", "t", " ", "F", "i", "l", "e", "s", " ", "(", "*", ".", "t", "x", "t", ")", 0, 0, "*", ".", "t", "x", "t", 0, 0
                       dw "A", "l", "l", " ", "F", "i", "l", "e", "s", " ", "(", "*", ".", "*", ")", 0, 0, "*", ".", "*", 0, 0, 0, 0
    EmptyString        dw 0
    DefExt             dw "t", "x", "t", 0
    PrintText          dw "P", "r", "i", "n", "t", " ", "f", "e", "a", "t", "u", "r", "e", 0
    PrintTitle         dw "N", "o", "t", "e", "p", "a", "d", 0
    StatusBarText      dw "S", "t", "a", "t", "u", "s", " ", "b", "a", "r", " ", "f", "e", "a", "t", "u", "r", "e", 0
    StatusBarTitle     dw "N", "o", "t", "e", "p", "a", "d", 0
    MenuNew            dw "&", "N", "e", "w", 9, 0, "C", "t", "r", "l", "+", "N", 0
    MenuOpen           dw "&", "O", "p", "e", "n", ".", ".", ".", 9, 0, "C", "t", "r", "l", "+", "O", 0
    MenuSave           dw "&", "S", "a", "v", "e", 9, 0, "C", "t", "r", "l", "+", "S", 0
    MenuSaveAs         dw "S", "a", "v", "e", " ", "&", "A", "s", ".", ".", ".", 9, 0, "C", "t", "r", "l", "+", "S", "h", "i", "f", "t", "+", "S", 0
    MenuPrint          dw "&", "P", "r", "i", "n", "t", ".", ".", ".", 9, 0, "C", "t", "r", "l", "+", "P", 0
    MenuExit           dw "E", "&", "x", "i", "t", 0
    MenuUndo           dw "&", "U", "n", "d", "o", 9, 0, "C", "t", "r", "l", "+", "Z", 0
    MenuCut            dw "C", "u", "&", "t", 9, 0, "C", "t", "r", "l", "+", "X", 0
    MenuCopy           dw "&", "C", "o", "p", "y", 9, 0, "C", "t", "r", "l", "+", "C", 0
    MenuPaste          dw "&", "P", "a", "s", "t", "e", 9, 0, "C", "t", "r", "l", "+", "V", 0
    MenuDelete         dw "D", "e", "&", "l", "e", "t", "e", 9, 0, "D", "e", "l", 0
    MenuSelectAll      dw "S", "e", "l", "e", "c", "t", " ", "&", "A", "l", "l", 9, 0, "C", "t", "r", "l", "+", "A", 0
    MenuFind           dw "&", "F", "i", "n", "d", ".", ".", ".", 9, 0, "C", "t", "r", "l", "+", "F", 0
    MenuFindNext       dw "F", "i", "n", "d", " ", "&", "N", "e", "x", "t", 9, 0, "F", "3", 0
    MenuFindPrev       dw "F", "i", "n", "d", " ", "P", "r", "e", "&", "v", "i", "o", "u", "s", 9, 0, "S", "h", "i", "f", "t", "+", "F", "3", 0
    MenuReplace        dw "&", "R", "e", "p", "l", "a", "c", "e", ".", ".", ".", 9, 0, "C", "t", "r", "l", "+", "H", 0
    MenuSetFont        dw "S", "e", "t", " ", "&", "F", "o", "n", "t", ".", ".", ".", 0
    MenuWordWrap       dw "&", "W", "o", "r", "d", " ", "W", "r", "a", "p", 0
    MenuStatusBar      dw "S", "t", "a", "t", "u", "s", " ", "&", "B", "a", "r", 0
    MenuTheme          dw "&", "T", "h", "e", "m", "e", 0
    MenuThemeSystem    dw "U", "s", "e", " ", "&", "S", "y", "s", "t", "e", "m", " ", "S", "e", "t", "t", "i", "n", "g", 0
    MenuThemeLight     dw "&", "L", "i", "g", "h", "t", 0
    MenuThemeDark      dw "&", "D", "a", "r", "k", 0
    MenuTrayRestore    dw "&", "R", "e", "s", "t", "o", "r", "e", 0
    MenuTrayExit       dw "E", "&", "x", "i", "t", 0
    TrayTipText        dw "N", "o", "t", "e", "p", "a", "d", 0
    MenuAbout          dw "&", "A", "b", "o", "u", "t", 0
    AboutTitle         dw "A", "b", "o", "u", "t", " ", "N", "o", "t", "e", "p", "a", "d", 0
    AboutText          dw "N", "o", "t", "e", "p", "a", "d", " ", "x", "6", "4", " ", "A", "S", "M", 13, 10
                       dw 13, 10
                       dw "A", "u", "t", "h", "o", "r", ":", " ", "M", "a", "r", "e", "k", " ", "W", "e", "s", "o", "l", "o", "w", "s", "k", "i", 13, 10
                       dw "m", "a", "r", "e", "k", "@", "w", "e", "s", "o", "l", "o", "w", "s", "k", "i", ".", "e", "u", ".", "o", "r", "g", 13, 10
                       dw "h", "t", "t", "p", "s", ":", "/", "/", "k", "v", "c", ".", "p", "l", 13, 10
                       dw "T", "e", "l", ".", "/", "W", "h", "a", "t", "s", "a", "p", "p", ":", " ", "+", "4", "8", " ", "6", "0", "7", " ", "4", "4", "0", " ", "2", "8", "3", 0
    FindReplaceMsgStr  dw "c", "o", "m", "m", "d", "l", "g", "_", "F", "i", "n", "d", "R", "e", "p", "l", "a", "c", "e", 0
    DwmApiDllName      dw "d", "w", "m", "a", "p", "i", ".", "d", "l", "l", 0
    DwmSetWindowAttributeName db "DwmSetWindowAttribute", 0
    TitleFormat        dw "%", "s", " ", "-", " ", "N", "o", "t", "e", "p", "a", "d", 0
    TitleFormatModified dw "*", "%", "s", " ", "-", " ", "N", "o", "t", "e", "p", "a", "d", 0
    UntitledModified   dw "*", "U", "n", "t", "i", "t", "l", "e", "d", " ", "-", " ", "N", "o", "t", "e", "p", "a", "d", 0
    OutOfMemoryText    dw "C", "a", "n", "n", "o", "t", " ", "o", "p", "e", "n", " ", "f", "i", "l", "e", ".", " ", "N", "o", "t", " ", "e", "n", "o", "u", "g", "h", " ", "m", "e", "m", "o", "r", "y", ".", 0
    OutOfMemoryTitle   dw "N", "o", "t", "e", "p", "a", "d", 0

    ;-------------------------------------------------------------------------
    ; Uninitialized Data Section (.DATA?)
    ; Variables here don't take space in the executable file
    ; They are allocated in memory when the program loads
    ;
    ; ALIGN 8 ensures 64-bit pointers are properly aligned
    ; (required by x64 ABI for performance and correctness)
    ;-------------------------------------------------------------------------
    .DATA?
    ALIGN 8                           ; Ensure 8-byte alignment for QWORD vars
    hInstance          dq ?           ; 64-bit application instance handle
    hWnd               dq ?           ; 64-bit main window handle
    hEdit              dq ?           ; 64-bit RichEdit control handle
    hStatusBar         dq ?           ; 64-bit status bar handle
    hMenu              dq ?           ; 64-bit menu bar handle
    hFont              dq ?           ; 64-bit editor font handle
    hRichEdit          dq ?           ; 64-bit RichEdit20.dll library handle
    CommandLine        dq ?           ; 64-bit pointer to command line string
    x                  dd ?           ; Window X position (DWORD is enough)
    y                  dd ?           ; Window Y position
    winWidth           dd ?           ; Client area width in pixels
    winHeight          dd ?           ; Client area height (minus status bar)
    WordWrap           dd ?           ; Word wrap state (0=off, 1=on)
    StatusBarVisible   dd ?           ; Status bar state (0=hidden, 1=visible)
    OpenFilename       dw 520 dup(?)  ; Current file path (MAX_PATH * 2)
    SaveFilename       dw 520 dup(?)  ; Save dialog file path buffer
    FileTitle          dw 520 dup(?)  ; Filename without path
    ALIGN 8                           ; Re-align for structures with pointers
    OFNOpen            OPENFILENAMESTRUCT <> ; Open File dialog structure
    OFNSave            OPENFILENAMESTRUCT <> ; Save File dialog structure
    LOGFONTStruct      LOGFONT <>     ; Font specification for editor
    ALIGN 8                           ; Align before Find/Replace structure
    FindReplaceStruct  FINDREPLACE <> ; Find/Replace dialog structure
    FindBuffer         dw 256 dup(?)  ; Search text (256 Unicode chars)
    ReplaceBuffer      dw 256 dup(?)  ; Replace text (256 Unicode chars)
    uFindReplaceMsg    dd ?           ; Registered Find/Replace message ID
    ALIGN 8                           ; Align for 64-bit handle
    hFindReplaceDlg    dq ?           ; 64-bit Find/Replace dialog handle
ENDIF
