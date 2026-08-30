;=============================================================================
; NOTEPAD x86 - Data Definitions (data.inc)
;=============================================================================
; This file contains:
;   - Library imports (includelib directives)
;   - Win32 API function prototypes
;   - Unicode/ANSI text equates
;   - Constant definitions (window styles, messages, etc.)
;   - Structure definitions (WNDCLASSEX, MSG, etc.)
;   - Global variable declarations (EXTERNDEF)
;   - Actual data definitions (strings, variables) when MAIN_FILE is defined
;
; The MAIN_FILE conditional allows this file to be included in multiple
; source files without duplicate symbol errors.
;
; Architecture: x86 (32-bit)
;=============================================================================

;-----------------------------------------------------------------------------
; Import Libraries
; These link to Windows DLLs at compile time
;-----------------------------------------------------------------------------
includelib kernel32.lib   ; Core OS functions (memory, process, file I/O)
includelib user32.lib     ; Window management, messages, UI
includelib gdi32.lib      ; Graphics Device Interface (fonts, drawing)
includelib comdlg32.lib   ; Common dialogs (Open, Save, Print, Find)
includelib shell32.lib    ; Shell functions (file paths)
includelib shlwapi.lib    ; Shell Lightweight API (PathFindFileName)
includelib advapi32.lib   ; Registry access (theme.asm reads the Windows theme)

;-----------------------------------------------------------------------------
; Win32 API Function Prototypes
; These declare the functions we import from Windows DLLs
; In 32-bit, all parameters are DWORDs (4 bytes) pushed on stack
;-----------------------------------------------------------------------------
GetModuleHandleW proto :DWORD
GetCommandLineW proto
ExitProcess proto :DWORD
RegisterClassExW proto :DWORD
CreateWindowExW proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
ShowWindow proto :DWORD, :DWORD
UpdateWindow proto :DWORD
GetMessageW proto :DWORD, :DWORD, :DWORD, :DWORD
TranslateMessage proto :DWORD
DispatchMessageW proto :DWORD
DefWindowProcW proto :DWORD, :DWORD, :DWORD, :DWORD
LoadIconW proto :DWORD, :DWORD
LoadCursorW proto :DWORD, :DWORD
CreateMenu proto
CreatePopupMenu proto
AppendMenuW proto :DWORD, :DWORD, :DWORD, :DWORD
GetSystemMetrics proto :DWORD
SendMessageW proto :DWORD, :DWORD, :DWORD, :DWORD
MoveWindow proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
EnableMenuItem proto :DWORD, :DWORD, :DWORD
GetMenu proto :DWORD
DrawMenuBar proto :DWORD
CheckMenuItem proto :DWORD, :DWORD, :DWORD
IsClipboardFormatAvailable proto :DWORD
MessageBoxW proto :DWORD, :DWORD, :DWORD, :DWORD
PostQuitMessage proto :DWORD
DeleteObject proto :DWORD
GetObjectW proto :DWORD, :DWORD, :DWORD
GetOpenFileNameW proto :DWORD
GetSaveFileNameW proto :DWORD
CreateFileW proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
GetFileSize proto :DWORD, :DWORD
GetProcessHeap proto
HeapAlloc proto :DWORD, :DWORD, :DWORD
HeapFree proto :DWORD, :DWORD, :DWORD
ReadFile proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
WriteFile proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
CloseHandle proto :DWORD
SetWindowTextW proto :DWORD, :DWORD
CreateFontIndirectW proto :DWORD
lstrcpyW proto :DWORD, :DWORD
lstrcmpW proto :DWORD, :DWORD
DestroyWindow proto :DWORD
SetFocus proto :DWORD
GetKeyState proto :DWORD
GetClientRect proto :DWORD, :DWORD
LoadLibraryW proto :DWORD
FreeLibrary proto :DWORD
GetProcAddress proto :DWORD, :DWORD
wsprintfW proto C :DWORD, :DWORD, :VARARG
PrintDlgW proto :DWORD
StartDocW proto :DWORD, :DWORD
StartPage proto :DWORD
EndPage proto :DWORD
EndDoc proto :DWORD
TextOutW proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
DeleteDC proto :DWORD
RtlZeroMemory proto :DWORD, :DWORD
MessageBeep proto :DWORD
lstrlenW proto :DWORD
MultiByteToWideChar proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
PathFindFileNameW proto :DWORD

;-----------------------------------------------------------------------------
; Theme, DPI and owner-drawn status bar (theme.asm)
;-----------------------------------------------------------------------------
RegOpenKeyExW proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
RegQueryValueExW proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
RegCloseKey proto :DWORD
CheckMenuRadioItem proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
InvalidateRect proto :DWORD, :DWORD, :DWORD
GetDC proto :DWORD
ReleaseDC proto :DWORD, :DWORD
GetDeviceCaps proto :DWORD, :DWORD
SetWindowPos proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
MulDiv proto :DWORD, :DWORD, :DWORD
FillRect proto :DWORD, :DWORD, :DWORD
SetTextColor proto :DWORD, :DWORD
SetBkMode proto :DWORD, :DWORD
DrawTextW proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
CreateSolidBrush proto :DWORD
Shell_NotifyIconW proto :DWORD, :DWORD
TrackPopupMenu proto :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
SetForegroundWindow proto :DWORD
GetCursorPos proto :DWORD
DestroyMenu proto :DWORD
PostMessageW proto :DWORD, :DWORD, :DWORD, :DWORD
Shell_NotifyIcon TEXTEQU <Shell_NotifyIconW>
PostMessage TEXTEQU <PostMessageW>
DrawText TEXTEQU <DrawTextW>

;-----------------------------------------------------------------------------
; Unicode/ANSI Text Equates
; These map generic function names to their Unicode (W) versions
; Windows has both ANSI (A) and Unicode (W) versions of most API functions
; We use Unicode throughout for full character support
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
lstrcmp TEXTEQU <lstrcmpW>
LoadLibrary TEXTEQU <LoadLibraryW>
PrintDlg TEXTEQU <PrintDlgW>
StartDoc TEXTEQU <StartDocW>
TextOut TEXTEQU <TextOutW>
wsprintf TEXTEQU <wsprintfW>
lstrlen TEXTEQU <lstrlenW>

;-----------------------------------------------------------------------------
; Type Definitions
; In 32-bit Windows, handles and pointers are 4 bytes (DWORD)
;-----------------------------------------------------------------------------
HANDLE             typedef DWORD
LPWSTR             typedef DWORD
LPCWSTR            typedef DWORD
LPVOID             typedef DWORD
HFONT              typedef DWORD
HMENU              typedef DWORD
WCHAR              typedef WORD

;-----------------------------------------------------------------------------
; Boolean and Common Constants
;-----------------------------------------------------------------------------
NULL               equ 0             ; Null pointer value
TRUE               equ 1             ; Boolean true
FALSE              equ 0             ; Boolean false
IDYES              equ 6             ; MessageBox Yes button result
IDNO               equ 7             ; MessageBox No button result
IDCANCEL           equ 2             ; MessageBox Cancel button result
INVALID_HANDLE_VALUE equ -1          ; CreateFile failure return value

;-----------------------------------------------------------------------------
; Memory and Codepage Constants
;-----------------------------------------------------------------------------
HEAP_ZERO_MEMORY   equ 8             ; Zero-initialize allocated memory
CP_ACP             equ 0             ; System default ANSI codepage
CP_UTF8            equ 65001         ; UTF-8 codepage for file encoding

;-----------------------------------------------------------------------------
; Window Style Constants
; These are combined with OR to create the desired window appearance
;-----------------------------------------------------------------------------
WS_OVERLAPPEDWINDOW equ 00CF0000h    ; Standard window with title, border, resize
WS_CHILD           equ 40000000h     ; Child window (must have parent)
WS_VISIBLE         equ 10000000h     ; Window is initially visible
WS_VSCROLL         equ 00200000h     ; Vertical scrollbar
WS_HSCROLL         equ 00100000h     ; Horizontal scrollbar
WS_EX_CLIENTEDGE   equ 00000200h     ; 3D sunken border (extended style)
CS_HREDRAW         equ 0002h         ; Redraw entire window on width change
CS_VREDRAW         equ 0001h         ; Redraw entire window on height change
SW_SHOWDEFAULT     equ 10            ; Use STARTUPINFO show state
COLOR_WINDOW       equ 5             ; System window background color

;-----------------------------------------------------------------------------
; Edit Control Style Constants
;-----------------------------------------------------------------------------
ES_MULTILINE       equ 4h            ; Allow multiple lines of text
ES_AUTOVSCROLL     equ 40h           ; Auto-scroll vertically
ES_AUTOHSCROLL     equ 80h           ; Auto-scroll horizontally
ES_NOHIDESEL       equ 100h          ; Don't hide selection when focus lost

;-----------------------------------------------------------------------------
; Window Messages
; Sent by Windows to notify windows of events
;-----------------------------------------------------------------------------
WM_CREATE          equ 1             ; Window is being created
WM_SIZE            equ 5             ; Window size changed
WM_INITMENUPOPUP   equ 27h           ; Popup menu about to be displayed
WM_COMMAND         equ 111h          ; Menu item or control notification
WM_CLOSE           equ 10h           ; Request to close window
WM_DESTROY         equ 2             ; Window is being destroyed
WM_SETFOCUS        equ 7             ; Window received keyboard focus
WM_KEYDOWN         equ 100h          ; Key was pressed

;-----------------------------------------------------------------------------
; Virtual Key Codes
; Used to identify keyboard keys in WM_KEYDOWN messages
;-----------------------------------------------------------------------------
VK_SHIFT           equ 10h           ; Shift key
VK_CONTROL         equ 11h           ; Ctrl key
VK_MENU            equ 12h           ; Alt key (MENU is the Windows name)
VK_A               equ 41h           ; A key (for Ctrl+A select all)
VK_F               equ 46h           ; F key (for Ctrl+F find)
VK_H               equ 48h           ; H key (for Ctrl+H replace)
VK_N               equ 4Eh           ; N key (for Ctrl+N new)
VK_O               equ 4Fh           ; O key (for Ctrl+O open)
VK_P               equ 50h           ; P key (for Ctrl+P print)
VK_S               equ 53h           ; S key (for Ctrl+S save)
VK_F3              equ 72h           ; F3 key (find next/previous)

;-----------------------------------------------------------------------------
; Text Control Messages
; For getting/setting text in windows and controls
;-----------------------------------------------------------------------------
WM_SETTEXT         equ 0Ch           ; Set window/control text
WM_GETTEXT         equ 0Dh           ; Get window/control text
WM_GETTEXTLENGTH   equ 0Eh           ; Get text length in characters
WM_SETFONT         equ 30h           ; Set control's font
WM_CUT             equ 300h          ; Cut selection to clipboard
WM_COPY            equ 301h          ; Copy selection to clipboard
WM_PASTE           equ 302h          ; Paste from clipboard
WM_CLEAR           equ 303h          ; Delete selection

;-----------------------------------------------------------------------------
; Edit Control Messages (EM_*)
; Specific to edit controls and RichEdit controls
;-----------------------------------------------------------------------------
EM_GETSEL          equ 0B0h          ; Get selection start and end positions
EM_SETSEL          equ 0B1h          ; Set selection range
EM_CANUNDO         equ 0B6h          ; Check if undo is available
EM_UNDO            equ 0B7h          ; Perform undo operation
EM_GETMODIFY       equ 0B8h          ; Check if text has been modified
EM_SETMODIFY       equ 0B9h          ; Set/clear modified flag
EM_GETLINECOUNT    equ 0BAh          ; Get number of lines
EM_LINEINDEX       equ 0BBh          ; Get character index of line start
EM_REPLACESEL      equ 0C2h          ; Replace selected text
EM_LINEFROMCHAR    equ 0C9h          ; Get line number from character position
EM_SCROLLCARET     equ 0431h         ; Scroll caret into view

;-----------------------------------------------------------------------------
; RichEdit Extended Messages
; Used by RichEdit 2.0 controls for advanced text editing
;-----------------------------------------------------------------------------
EM_EXGETSEL        equ 0434h         ; Get selection as CHARRANGE
EM_EXSETSEL        equ 0437h         ; Set selection from CHARRANGE
EM_FINDTEXTEX      equ 044Fh         ; Find text with extended options
EM_GETCHARFORMAT   equ 1082          ; Get character formatting
EM_SETCHARFORMAT   equ 1092          ; Set character formatting
EM_SETEVENTMASK    equ 1093          ; Set which notifications to receive
EM_GETTEXTLENGTHEX equ 1095          ; Get text length with options

;-----------------------------------------------------------------------------
; GetTextLengthEx Flags
;-----------------------------------------------------------------------------
GTL_DEFAULT        equ 0             ; Default behavior
GTL_USECRLF        equ 1             ; Count CR/LF as 2 characters
GTL_PRECISE        equ 2             ; Exact count (slower)
GTL_CLOSE          equ 4             ; Fast approximate count
GTL_NUMCHARS       equ 8             ; Return character count
GTL_NUMBYTES       equ 16            ; Return byte count

;-----------------------------------------------------------------------------
; Character Format Constants
;-----------------------------------------------------------------------------
SCF_SELECTION      equ 1             ; Apply to selection only
SCF_ALL            equ 4             ; Apply to all text
EN_CHANGE          equ 300h          ; Edit control text changed notification
ENM_CHANGE         equ 1h            ; Request EN_CHANGE notifications

; Character format mask - which attributes to get/set
CFM_BOLD           equ 1h            ; Bold attribute
CFM_ITALIC         equ 2h            ; Italic attribute
CFM_UNDERLINE      equ 4h            ; Underline attribute
CFM_STRIKEOUT      equ 8h            ; Strikeout attribute
CFM_FACE           equ 20000000h     ; Font face name
CFM_SIZE           equ 80000000h     ; Font size
CFM_CHARSET        equ 8000000h      ; Character set

; Character format effects - actual values
CFE_BOLD           equ 1h            ; Bold effect on
CFE_ITALIC         equ 2h            ; Italic effect on
CFE_UNDERLINE      equ 4h            ; Underline effect on
CFE_STRIKEOUT      equ 8h            ; Strikeout effect on

;-----------------------------------------------------------------------------
; Status Bar and Screen Metrics
;-----------------------------------------------------------------------------
SB_SETTEXT         equ 40Bh          ; Set status bar text
SM_CXSCREEN        equ 0             ; Primary screen width
SM_CYSCREEN        equ 1             ; Primary screen height

;-----------------------------------------------------------------------------
; Menu Flags
;-----------------------------------------------------------------------------
MF_STRING          equ 0h            ; Item is a text string
MF_ENABLED         equ 0h            ; Item is enabled
MF_GRAYED          equ 1h            ; Item is grayed (disabled)
MF_CHECKED         equ 8h            ; Item has checkmark
MF_UNCHECKED       equ 0h            ; Item has no checkmark
MF_POPUP           equ 10h           ; Item opens a submenu
MF_SEPARATOR       equ 800h          ; Item is a separator line
MF_BYCOMMAND       equ 0h            ; Identify item by command ID

;-----------------------------------------------------------------------------
; MessageBox Flags
;-----------------------------------------------------------------------------
MB_OK              equ 0h            ; OK button only
MB_YESNOCANCEL     equ 3h            ; Yes, No, Cancel buttons
MB_ICONQUESTION    equ 20h           ; Question mark icon
MB_ICONINFORMATION equ 40h           ; Information icon
MB_ICONERROR       equ 10h           ; Error icon

;-----------------------------------------------------------------------------
; Resource and File Constants
;-----------------------------------------------------------------------------
IDI_APPLICATION    equ 32512         ; Default application icon
IDC_ARROW          equ 32512         ; Standard arrow cursor
GENERIC_READ       equ 80000000h     ; Read access for CreateFile
GENERIC_WRITE      equ 40000000h     ; Write access for CreateFile
FILE_SHARE_READ    equ 1h            ; Allow other processes to read
CREATE_ALWAYS      equ 2h            ; Always create new file (overwrite)
OPEN_EXISTING      equ 3h            ; Open only if file exists
FILE_ATTRIBUTE_NORMAL equ 80h        ; Normal file attributes

;-----------------------------------------------------------------------------
; Open/Save File Dialog Flags
;-----------------------------------------------------------------------------
OFN_OVERWRITEPROMPT equ 2h           ; Prompt before overwriting existing file
OFN_HIDEREADONLY   equ 4h            ; Hide "Open as Read-Only" checkbox
OFN_PATHMUSTEXIST  equ 800h          ; Path must exist
OFN_FILEMUSTEXIST  equ 1000h         ; File must exist (for Open)

;-----------------------------------------------------------------------------
; Clipboard and Print Dialog Constants
;-----------------------------------------------------------------------------
CF_UNICODETEXT     equ 13            ; Unicode text clipboard format

PD_RETURNDC        equ 100h          ; Return printer device context
PD_NOPAGENUMS      equ 8h            ; Disable page range selection
PD_NOSELECTION     equ 4h            ; Disable "Selection" radio button

;-----------------------------------------------------------------------------
; Status Bar and ShowWindow Constants
;-----------------------------------------------------------------------------
SBARS_SIZEGRIP     equ 100h          ; Status bar has sizing grip
SW_HIDE            equ 0             ; Hide window
SW_SHOW            equ 5             ; Show window

DWMWA_SYSTEMBACKDROP_TYPE equ 38
DWMWA_MICA_EFFECT  equ 1029
DWMSBT_MAINWINDOW  equ 2

;-----------------------------------------------------------------------------
; Menu Command IDs
; These identify menu items in WM_COMMAND messages
;-----------------------------------------------------------------------------
IDM_FILENEW        equ 1001          ; File > New
IDM_FILEOPEN       equ 1002          ; File > Open
IDM_FILESAVE       equ 1003          ; File > Save
IDM_FILESAVEAS     equ 1004          ; File > Save As
IDM_FILEPRINT      equ 1005          ; File > Print
IDM_FILEEXIT       equ 1006          ; File > Exit
IDM_EDITUNDO       equ 2001          ; Edit > Undo
IDM_EDITCUT        equ 2002          ; Edit > Cut
IDM_EDITCOPY       equ 2003          ; Edit > Copy
IDM_EDITPASTE      equ 2004          ; Edit > Paste
IDM_EDITDELETE     equ 2005          ; Edit > Delete
IDM_EDITSELECTALL  equ 2006          ; Edit > Select All
IDM_EDITFIND       equ 2007          ; Edit > Find
IDM_EDITFINDNEXT   equ 2008          ; Edit > Find Next
IDM_EDITFINDPREV   equ 2010          ; Edit > Find Previous
IDM_EDITREPLACE    equ 2011          ; Edit > Replace
IDM_FORMATWORDWRAP equ 3001          ; Format > Word Wrap
IDM_VIEWSTATUSBAR  equ 4001          ; View > Status Bar
IDM_VIEWTHEMESYSTEM equ 4002      ; Keep 4002..4004 consecutive - see THEME_MODE_*
IDM_VIEWTHEMELIGHT  equ 4003
IDM_VIEWTHEMEDARK   equ 4004
IDM_HELPABOUT      equ 5001          ; Help > About
IDC_EDITTEXT       equ 100           ; Main edit control ID
IDC_STATUSBAR      equ 101           ; Status bar control ID

;-----------------------------------------------------------------------------
; Find/Replace Dialog Flags
;-----------------------------------------------------------------------------
FR_DOWN            equ 00000001h     ; Search direction: forward
FR_WHOLEWORD       equ 00000002h     ; Match whole words only
FR_MATCHCASE       equ 00000004h     ; Case-sensitive search
FR_FINDNEXT        equ 00000008h     ; Find Next button clicked
FR_REPLACE         equ 00000010h     ; Replace button clicked
FR_REPLACEALL      equ 00000020h     ; Replace All button clicked
FR_DIALOGTERM      equ 00000040h     ; Dialog is closing

;=============================================================================
; STRUCTURE DEFINITIONS
;=============================================================================
; These structures match the Windows SDK definitions for 32-bit
; In 32-bit, all handles and pointers are DWORD (4 bytes)
;=============================================================================

;-----------------------------------------------------------------------------
; WNDCLASSEX - Extended Window Class Structure
; Used with RegisterClassEx to define a window class
;-----------------------------------------------------------------------------
WNDCLASSEX struc
    cbSize          dd ?              ; Size of structure (for versioning)
    style           dd ?              ; Class style flags (CS_*)
    lpfnWndProc     dd ?              ; Pointer to window procedure
    cbClsExtra      dd ?              ; Extra bytes after class
    cbWndExtra      dd ?              ; Extra bytes after window instance
    hInstance       dd ?              ; Module instance handle
    hIcon           dd ?              ; Large icon handle
    hCursor         dd ?              ; Cursor handle
    hbrBackground   dd ?              ; Background brush handle
    lpszMenuName    dd ?              ; Menu resource name
    lpszClassName   dd ?              ; Class name string
    hIconSm         dd ?              ; Small icon handle (16x16)
WNDCLASSEX ends

;-----------------------------------------------------------------------------
; MSG - Message Structure
; Used in the message loop with GetMessage/DispatchMessage
;-----------------------------------------------------------------------------
MSG struc
    hwnd            dd ?              ; Window handle this message is for
    message         dd ?              ; Message identifier (WM_*)
    wParam          dd ?              ; First message parameter
    lParam          dd ?              ; Second message parameter
    time            dd ?              ; Time message was posted
    pt_x            dd ?              ; Cursor X position when posted
    pt_y            dd ?              ; Cursor Y position when posted
MSG ends

;-----------------------------------------------------------------------------
; OPENFILENAME - Open/Save File Dialog Structure
; Used with GetOpenFileName and GetSaveFileName
;-----------------------------------------------------------------------------
OPENFILENAME struc
    lStructSize     dd ?              ; Size of structure
    hwndOwner       dd ?              ; Parent window handle
    hInstance       dd ?              ; Instance for custom template
    lpstrFilter     dd ?              ; File type filter string
    lpstrCustomFilter dd ?            ; Custom filter buffer
    nMaxCustFilter  dd ?              ; Size of custom filter buffer
    nFilterIndex    dd ?              ; Default filter index (1-based)
    lpstrFile       dd ?              ; Buffer for selected filename
    nMaxFile        dd ?              ; Size of filename buffer
    lpstrFileTitle  dd ?              ; Buffer for filename without path
    nMaxFileTitle   dd ?              ; Size of file title buffer
    lpstrInitialDir dd ?              ; Initial directory
    lpstrTitle      dd ?              ; Dialog title
    Flags           dd ?              ; Dialog flags (OFN_*)
    nFileOffset     dw ?              ; Offset to filename in lpstrFile
    nFileExtension  dw ?              ; Offset to extension in lpstrFile
    lpstrDefExt     dd ?              ; Default extension
    lCustData       dd ?              ; Application-defined data
    lpfnHook        dd ?              ; Hook procedure
    lpTemplateName  dd ?              ; Custom dialog template
OPENFILENAME ends

;-----------------------------------------------------------------------------
; LOGFONT - Logical Font Structure
; Describes a font for CreateFontIndirect
;-----------------------------------------------------------------------------
LOGFONT struc
    lfHeight        dd ?              ; Font height (negative = char height)
    lfWidth         dd ?              ; Average character width
    lfEscapement    dd ?              ; Angle of rotation (in 0.1 degrees)
    lfOrientation   dd ?              ; Character orientation
    lfWeight        dd ?              ; Font weight (400=normal, 700=bold)
    lfItalic        db ?              ; Italic flag
    lfUnderline     db ?              ; Underline flag
    lfStrikeOut     db ?              ; Strikeout flag
    lfCharSet       db ?              ; Character set (1=DEFAULT_CHARSET)
    lfOutPrecision  db ?              ; Output precision
    lfClipPrecision db ?              ; Clipping precision
    lfQuality       db ?              ; Output quality
    lfPitchAndFamily db ?             ; Pitch and family
    lfFaceName      db 64 dup(?)      ; Font face name (LF_FACESIZE=32 chars)
LOGFONT ends

;-----------------------------------------------------------------------------
; PRINTDLG - Print Dialog Structure
; Used with PrintDlg to show the print dialog
;-----------------------------------------------------------------------------
PRINTDLG struc
    lStructSize     dd ?              ; Size of structure
    hwndOwner       dd ?              ; Parent window handle
    hDevMode        dd ?              ; Handle to DEVMODE structure
    hDevNames       dd ?              ; Handle to DEVNAMES structure
    hDC             dd ?              ; Printer device context (if PD_RETURNDC)
    Flags           dd ?              ; Dialog flags (PD_*)
    nFromPage       dw ?              ; Start page for print range
    nToPage         dw ?              ; End page for print range
    nMinPage        dw ?              ; Minimum page number
    nMaxPage        dw ?              ; Maximum page number
    nCopies         dw ?              ; Number of copies
    hInstance       dd ?              ; Instance for custom template
    lCustData       dd ?              ; Application-defined data
    lpfnPrintHook   dd ?              ; Print dialog hook
    lpfnSetupHook   dd ?              ; Setup dialog hook
    lpPrintTemplateName dd ?          ; Print template name
    lpSetupTemplateName dd ?          ; Setup template name
    hPrintTemplate  dd ?              ; Custom print template handle
    hSetupTemplate  dd ?              ; Custom setup template handle
PRINTDLG ends

;-----------------------------------------------------------------------------
; DOCINFO - Document Information Structure
; Used with StartDoc to begin a print job
;-----------------------------------------------------------------------------
DOCINFO struc
    cbSize          dd ?              ; Size of structure
    lpszDocName     dd ?              ; Document name (shown in print queue)
    lpszOutput      dd ?              ; Output file name (NULL for printer)
    lpszDatatype    dd ?              ; Data type (usually NULL)
    fwType          dd ?              ; Flags (usually 0)
DOCINFO ends

;-----------------------------------------------------------------------------
; RECT - Rectangle Structure
; Defines a rectangle by its corners
;-----------------------------------------------------------------------------
RECT struc
    left            dd ?              ; X coordinate of upper-left corner
    top             dd ?              ; Y coordinate of upper-left corner
    right           dd ?              ; X coordinate of lower-right corner
    bottom          dd ?              ; Y coordinate of lower-right corner
RECT ends

;-----------------------------------------------------------------------------
; CHARRANGE - Character Range Structure
; Specifies a range of characters in a RichEdit control
;-----------------------------------------------------------------------------
CHARRANGE struc
    cpMin           dd ?              ; Start of range (character position)
    cpMax           dd ?              ; End of range (exclusive)
CHARRANGE ends

;-----------------------------------------------------------------------------
; CHARFORMAT2 - Character Formatting Structure
; Used with EM_GETCHARFORMAT/EM_SETCHARFORMAT for RichEdit
;-----------------------------------------------------------------------------
CHARFORMAT2 struc
    cbSize          dd ?              ; Size of structure
    dwMask          dd ?              ; Which attributes are valid (CFM_*)
    dwEffects       dd ?              ; Character effects (CFE_*)
    yHeight         dd ?              ; Character height in twips
    yOffset         dd ?              ; Character offset from baseline
    crTextColor     dd ?              ; Text color (COLORREF)
    bCharSet        db ?              ; Character set
    bPitchAndFamily db ?              ; Pitch and font family
    szFaceName      db 64 dup(?)      ; Font face name
    wWeight         dw ?              ; Font weight
    sSpacing        dw ?              ; Character spacing
    wPad            dw ?              ; Padding
    crBackColor     dd ?              ; Background color
    lcid            dd ?              ; Locale ID
    dwReserved      dd ?              ; Reserved
    sStyle          dw ?              ; Style
    wKerning        dw ?              ; Kerning size
    bUnderlineType  db ?              ; Underline type
    bAnimation      db ?              ; Animation type
    bRevAuthor      db ?              ; Revision author index
    bReserved1      db ?              ; Reserved
CHARFORMAT2 ends

;-----------------------------------------------------------------------------
; FINDREPLACE - Find/Replace Dialog Structure
; Used with FindText/ReplaceText for modeless dialogs
;-----------------------------------------------------------------------------
FINDREPLACE struc
    lStructSize     dd ?              ; Size of structure
    hwndOwner       dd ?              ; Parent window (receives messages)
    hInstance       dd ?              ; Instance for custom template
    Flags           dd ?              ; Dialog flags (FR_*)
    lpstrFindWhat   dd ?              ; Search string buffer
    lpstrReplaceWith dd ?             ; Replace string buffer
    wFindWhatLen    dw ?              ; Size of find buffer
    wReplaceWithLen dw ?              ; Size of replace buffer
    lCustData       dd ?              ; Application-defined data
    lpfnHook        dd ?              ; Hook procedure
    lpTemplateName  dd ?              ; Custom template name
FINDREPLACE ends

;-----------------------------------------------------------------------------
; FINDTEXTEX - Extended Find Text Structure
; Used with EM_FINDTEXTEX for RichEdit search operations
;-----------------------------------------------------------------------------
FINDTEXTEX struc
    chrg            CHARRANGE <>      ; Range to search within
    lpstrText       dd ?              ; Text to search for
    chrgText        CHARRANGE <>      ; Range of found text (output)
FINDTEXTEX ends

;-----------------------------------------------------------------------------
; GETTEXTLENGTHEX - Get Text Length Extended Structure
; Used with EM_GETTEXTLENGTHEX for precise text length
;-----------------------------------------------------------------------------
GETTEXTLENGTHEX struc
    flags           dd ?              ; Flags (GTL_*)
    codepage        dd ?              ; Codepage for conversion
GETTEXTLENGTHEX ends

;=============================================================================
; DATA SECTION
;=============================================================================
; EXTERNDEF declares variables that may be defined in another module
; This allows multiple .asm files to share the same global variables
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
THEME_DARK_BG      equ 001E1E1Eh
THEME_DARK_TEXT    equ 00DCDCDCh
THEME_LIGHT_BG     equ 00FFFFFFh
THEME_LIGHT_TEXT   equ 000000000h
THEME_DARK_SB_BG   equ 002D2D2Dh  ; Status bar background, dark
THEME_DARK_SB_TEXT equ 00C8C8C8h  ; Status bar text, dark
SB_TEXT_INSET      equ 6          ; Left margin comctl32 itself uses

; DwmSetWindowAttribute: 20 is current, 19 is the pre-19041 spelling
DWMWA_USE_IMMERSIVE_DARK_MODE     equ 20
DWMWA_USE_IMMERSIVE_DARK_MODE_OLD equ 19

EM_SETBKGNDCOLOR   equ 1091       ; WM_USER+67, RichEdit background
CFM_COLOR          equ 40000000h  ; CHARFORMAT2: crTextColor is valid
WM_SETTINGCHANGE   equ 1Ah

HKEY_CURRENT_USER  equ 80000001h
KEY_READ           equ 20019h

; The manifest declares PerMonitorV2, which tells Windows to stop scaling the
; window on our behalf. WM_DPICHANGED is where that job comes back to us.
WM_DPICHANGED      equ 02E0h
LOGPIXELSX         equ 88         ; GetDeviceCaps index: horizontal DPI
BASE_DPI           equ 96         ; The DPI the hardcoded sizes were written for
BASE_FONT_HEIGHT   equ 16         ; Editor font height at BASE_DPI, in pixels
SWP_NOZORDER       equ 4
SWP_NOACTIVATE     equ 10h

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
; NOTIFYICONDATAW V1: 152 bytes in 32-bit (24 bytes of fields + 64 WCHARs of
; tip). This is the size every Windows since 2000 accepts.
NID_CBSIZE         equ 152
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
; comctl32 fills the status bar background from a system colour that no message
; overrides, so in dark mode the part is marked SBT_OWNERDRAW and painted here.
WM_DRAWITEM        equ 2Bh
SBT_OWNERDRAW      equ 1000h
TRANSPARENT        equ 1
DT_LEFT            equ 0
DT_VCENTER         equ 4
DT_SINGLELINE      equ 20h
DT_NOPREFIX        equ 800h

; DRAWITEMSTRUCT field offsets, 32-bit layout
DIS_HDC            equ 24
DIS_RCITEM         equ 28
DIS_ITEMDATA       equ 44

.data

;-----------------------------------------------------------------------------
; Global Handle Variables
; In 32-bit Windows, handles are 4 bytes (DWORD)
;-----------------------------------------------------------------------------
EXTERNDEF hInstance:DWORD         ; Application instance handle
EXTERNDEF hWnd:DWORD              ; Main window handle
EXTERNDEF hEdit:DWORD             ; RichEdit control handle
EXTERNDEF hStatusBar:DWORD        ; Status bar control handle
EXTERNDEF hMenu:DWORD             ; Main menu handle
EXTERNDEF hFont:DWORD             ; Editor font handle
EXTERNDEF hRichEdit:DWORD         ; RichEdit library handle
EXTERNDEF CommandLine:DWORD       ; Command line string pointer

;-----------------------------------------------------------------------------
; Window Position and Size
;-----------------------------------------------------------------------------
EXTERNDEF x:DWORD                 ; Window X position
EXTERNDEF y:DWORD                 ; Window Y position
EXTERNDEF winWidth:DWORD          ; Client area width
EXTERNDEF winHeight:DWORD         ; Client area height (minus status bar)

;-----------------------------------------------------------------------------
; Application State Variables
;-----------------------------------------------------------------------------
EXTERNDEF WordWrap:DWORD          ; Word wrap enabled flag (0 or 1)
EXTERNDEF StatusBarVisible:DWORD  ; Status bar visible flag (0 or 1)

;-----------------------------------------------------------------------------
; File Name Buffers
; WORD arrays for Unicode strings (2 bytes per character)
;-----------------------------------------------------------------------------
EXTERNDEF OpenFilename:WORD       ; Currently open file path (520 chars)
EXTERNDEF SaveFilename:WORD       ; Save dialog file path buffer
EXTERNDEF FileTitle:WORD          ; Filename without path

;-----------------------------------------------------------------------------
; Dialog Structures
;-----------------------------------------------------------------------------
EXTERNDEF OFNOpen:OPENFILENAME    ; Open File dialog structure
EXTERNDEF OFNSave:OPENFILENAME    ; Save File dialog structure
EXTERNDEF LOGFONTStruct:LOGFONT   ; Font specification structure

;-----------------------------------------------------------------------------
; Find/Replace Dialog Variables
;-----------------------------------------------------------------------------
EXTERNDEF FindReplaceStruct:FINDREPLACE  ; Find/Replace dialog structure
EXTERNDEF FindBuffer:WORD         ; Search text buffer (256 chars)
EXTERNDEF ReplaceBuffer:WORD      ; Replace text buffer (256 chars)
EXTERNDEF uFindReplaceMsg:DWORD   ; Registered message ID for Find/Replace
EXTERNDEF hFindReplaceDlg:DWORD   ; Find/Replace dialog handle (0 if closed)

;-----------------------------------------------------------------------------
; String Constants (Unicode)
; These are declared here for all modules, defined in MAIN_FILE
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
EXTERNDEF MenuTheme:WORD
EXTERNDEF MenuThemeSystem:WORD
EXTERNDEF MenuThemeLight:WORD
EXTERNDEF MenuThemeDark:WORD
EXTERNDEF g_themeMode:DWORD
EXTERNDEF g_isDark:DWORD
EXTERNDEF MenuTrayRestore:WORD
EXTERNDEF MenuTrayExit:WORD
EXTERNDEF TrayTipText:WORD
EXTERNDEF MenuStatusBar:WORD      ; "Status &Bar"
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
; Each character is specified individually for clarity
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
	AboutText          dw "N", "o", "t", "e", "p", "a", "d", " ", "x", "8", "6", " ", "A", "S", "M", 13, 10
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
    ; Uninitialized Data Section (.data?)
    ; Variables here don't take space in the executable file
    ; They are allocated in memory when the program loads
    ;-------------------------------------------------------------------------
    .data?
    hInstance          dd ?           ; Application instance handle
    hWnd               dd ?           ; Main window handle
    hEdit              dd ?           ; RichEdit control handle
    hStatusBar         dd ?           ; Status bar handle
    hMenu              dd ?           ; Menu bar handle
    hFont              dd ?           ; Editor font handle
    hRichEdit          dd ?           ; RichEdit20.dll library handle
    CommandLine        dd ?           ; Pointer to command line string
    x                  dd ?           ; Window X position (centered)
    y                  dd ?           ; Window Y position (centered)
    winWidth           dd ?           ; Client area width in pixels
    winHeight          dd ?           ; Client area height (minus status bar)
    WordWrap           dd ?           ; Word wrap state (0=off, 1=on)
    StatusBarVisible   dd ?           ; Status bar state (0=hidden, 1=visible)
    OpenFilename       dw 520 dup(?)  ; Current file path (MAX_PATH * 2)
    SaveFilename       dw 520 dup(?)  ; Save dialog file path buffer
    FileTitle          dw 520 dup(?)  ; Filename without path
    OFNOpen            OPENFILENAME <> ; Open File dialog structure
    OFNSave            OPENFILENAME <> ; Save File dialog structure
    LOGFONTStruct      LOGFONT <>     ; Font specification for editor
    FindReplaceStruct  FINDREPLACE <> ; Find/Replace dialog structure
    FindBuffer         dw 256 dup(?)  ; Search text (256 Unicode chars)
    ReplaceBuffer      dw 256 dup(?)  ; Replace text (256 Unicode chars)
    uFindReplaceMsg    dd ?           ; Registered Find/Replace message ID
    hFindReplaceDlg    dd ?           ; Find/Replace dialog handle
ENDIF
