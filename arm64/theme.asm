; ==============================================================================
; NOTEPAD ARM64 - Theme Module
; ==============================================================================
; Dark mode, Mica backdrop, per-monitor DPI and the owner-drawn status bar.
;
; Behaviour is identical to x86\theme.asm and x64\theme.asm - same colours, same
; order of operations, same decisions. Only the instruction set differs.
;
; NOTHING IS PERSISTED:
;   The README states the program writes nothing to the registry and creates no
;   files of its own. The theme choice therefore lives for the session only; the
;   registry is read, never written.
;
; DWM IS IMPORTED STATICALLY HERE, unlike the other two targets, which resolve
; dwmapi.dll at run time to keep working on a Windows without a compositor.
; Every Windows that runs on ARM64 has one, so the indirection would buy nothing.
; ==============================================================================
    INCLUDE constants.inc
    INCLUDE globals.inc

    IMPORT DwmSetWindowAttribute
    IMPORT SendMessageW
    IMPORT InvalidateRect
    IMPORT CreateFontW
    IMPORT DeleteObject
    IMPORT GetDpiForWindow
    IMPORT SetWindowPos
    IMPORT CheckMenuRadioItem
    IMPORT RegOpenKeyExW
    IMPORT RegQueryValueExW
    IMPORT RegCloseKey
    IMPORT GetDC
    IMPORT ReleaseDC
    IMPORT GetDeviceCaps
    IMPORT CreateSolidBrush
    IMPORT FillRect
    IMPORT SetTextColor
    IMPORT SetBkMode
    IMPORT DrawTextW
    IMPORT UpdateStatusBar

; --- DWM ----------------------------------------------------------------------
; 20 is the documented attribute. Windows 10 builds before 19041 used 19 for the
; same thing, so both are set and the one the running build does not recognise
; is simply refused.
DWMWA_USE_IMMERSIVE_DARK_MODE     EQU 20
DWMWA_USE_IMMERSIVE_DARK_MODE_OLD EQU 19
DWMWA_SYSTEMBACKDROP_TYPE         EQU 38
DWMWA_MICA_EFFECT                 EQU 1029
DWMSBT_MAINWINDOW                 EQU 2

; --- RichEdit -----------------------------------------------------------------
WM_USER                 EQU 0x400
EM_SETBKGNDCOLOR        EQU (WM_USER+67)
EM_SETCHARFORMAT        EQU 0x0444
SCF_ALL                 EQU 4
CFM_COLOR               EQU 0x40000000
CHARFORMAT2_SIZE        EQU 116
CF_dwMask               EQU 4
CF_crTextColor          EQU 20

; --- Registry -----------------------------------------------------------------
KEY_READ                EQU 0x20019

; --- Window placement ---------------------------------------------------------
SWP_NOZORDER            EQU 4
SWP_NOACTIVATE          EQU 0x10

; --- DPI ----------------------------------------------------------------------
; The manifest declares PerMonitorV2, which tells Windows to stop scaling the
; window on our behalf. Declaring it without acting on WM_DPICHANGED is worse
; than not declaring it at all - the window then keeps its 96 DPI pixel sizes on
; a 192 DPI monitor and comes out half size.
LOGPIXELSX              EQU 88
BASE_DPI                EQU 96
BASE_FONT_HEIGHT        EQU 16

; --- Colours, COLORREF (0x00BBGGRR) -------------------------------------------
THEME_DARK_BG           EQU 0x001E1E1E
THEME_DARK_TEXT         EQU 0x00DCDCDC
THEME_LIGHT_BG          EQU 0x00FFFFFF
THEME_LIGHT_TEXT        EQU 0x00000000
THEME_DARK_SB_BG        EQU 0x002D2D2D
THEME_DARK_SB_TEXT      EQU 0x00C8C8C8

; --- Owner-drawn status bar ---------------------------------------------------
; comctl32 fills the status bar background from a system colour that no message
; overrides and SetWindowTheme does not reach, so in dark mode the part is marked
; SBT_OWNERDRAW and painted here. In light mode the control is left to draw
; itself, which it already does correctly.
SB_SETTEXTW             EQU 0x040B
SBT_OWNERDRAW           EQU 0x1000
TRANSPARENT_BK          EQU 1
DT_LEFT                 EQU 0
DT_VCENTER              EQU 4
DT_SINGLELINE           EQU 0x20
DT_NOPREFIX             EQU 0x800
SB_TEXT_INSET           EQU 6
STATUS_TEXT_MAX         EQU 511

; DRAWITEMSTRUCT field offsets, 64-bit layout
DIS_HDC                 EQU 32
DIS_RCITEM              EQU 40
DIS_ITEMDATA            EQU 56

    AREA |.const|, DATA, READONLY, ALIGN=3
SegoeUI     DCW 'S','e','g','o','e',' ','U','I',0
ThemeRegPath DCW 'S','o','f','t','w','a','r','e',92,'M','i','c','r','o','s','o','f','t',92
             DCW 'W','i','n','d','o','w','s',92,'C','u','r','r','e','n','t','V','e','r','s','i','o','n',92
             DCW 'T','h','e','m','e','s',92,'P','e','r','s','o','n','a','l','i','z','e',0
ThemeRegValue DCW 'A','p','p','s','U','s','e','L','i','g','h','t','T','h','e','m','e',0

    AREA |.data|, DATA, READWRITE, ALIGN=3
    EXPORT g_themeMode
    EXPORT g_isDark
g_themeMode DCD THEME_MODE_SYSTEM
g_isDark    DCD 0
; DPI the current hFont was built for. Zero means no font has been made yet, so
; ThemeSyncFont can leave GDI alone when nothing has moved.
g_fontDpi   DCD 0
            DCD 0                       ; pad to 8
; Status bar background brush, rebuilt whenever the mode changes.
g_hSbBrush  DCQ 0

    AREA |.bss|, DATA, READWRITE, NOINIT, ALIGN=3
themeKey    SPACE 8
themeValue  SPACE 4
themeType   SPACE 4
themeSize   SPACE 4
            SPACE 4                     ; pad
themeFormat SPACE CHARFORMAT2_SIZE
            SPACE 4                     ; pad to 8
; Owner-drawn status bar text. SB_SETTEXT with SBT_OWNERDRAW keeps the pointer
; rather than the string, and the control hands it back on every WM_DRAWITEM -
; long after the caller's own buffer has gone out of scope.
g_statusText SPACE 1024

    AREA |.text|, CODE, READONLY, ALIGN=4
    EXPORT ThemeInitFont
    EXPORT ThemeApply
    EXPORT ThemeSetMode
    EXPORT ThemeOnSettingChange
    EXPORT ThemeOnDpiChanged
    EXPORT ThemeSetStatusText
    EXPORT ThemeDrawStatusBar
    EXPORT ThemeCleanup
    EXPORT ThemeApplyEditor
    EXPORT ThemeUpdateMenu

; ------------------------------------------------------------------------------
; ThemeGetDpi -> w0 = dots per inch of the monitor the main window is on
;
; Also called before the main window exists, with hWnd still zero. GetDC(NULL)
; then returns the screen device context, which is the system-wide value and
; exactly the right answer at that moment.
; ------------------------------------------------------------------------------
ThemeGetDpi PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!

    ADRP x9,hWnd
    ADD x9,x9,hWnd
    LDR x19,[x9]
    CBZ x19,tgd_via_dc

    MOV x0,x19
    BL GetDpiForWindow
    CBNZ w0,tgd_done

tgd_via_dc
    MOV x0,x19
    BL GetDC
    CBZ x0,tgd_fallback
    MOV x20,x0
    MOV x0,x20
    MOV w1,#LOGPIXELSX
    BL GetDeviceCaps
    MOV w19,w0                  ; keep across ReleaseDC, x19 is callee-saved
    ADRP x9,hWnd
    ADD x9,x9,hWnd
    LDR x0,[x9]
    MOV x1,x20
    BL ReleaseDC
    MOV w0,w19
    CBNZ w0,tgd_done

tgd_fallback
    MOV w0,#BASE_DPI            ; no answer from anywhere - assume unscaled

tgd_done
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
ThemeGetDpi ENDP

; ------------------------------------------------------------------------------
; CreateEditorFont  w0 = dots per inch
;
; Replaces whatever hFont held, releasing the old object only once the new one is
; ready, so the control never draws with a handle that no longer names anything.
; ------------------------------------------------------------------------------
CreateEditorFont PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    SUB sp,sp,#64

    ; cHeight = -(BASE_FONT_HEIGHT * dpi / BASE_DPI)
    ; Negative asks for character height rather than cell height.
    MOV w1,#BASE_FONT_HEIGHT
    MUL w0,w0,w1
    MOV w1,#BASE_DPI
    SDIV w0,w0,w1
    NEG w0,w0

    MOV w1,#0                   ; cWidth
    MOV w2,#0                   ; cEscapement
    MOV w3,#0                   ; cOrientation
    MOV w4,#400                 ; cWeight = FW_NORMAL
    MOV w5,#0                   ; bItalic
    MOV w6,#0                   ; bUnderline
    MOV w7,#0                   ; bStrikeOut
    MOV w9,#1
    STR w9,[sp,#0]              ; iCharSet = DEFAULT_CHARSET
    STR wzr,[sp,#8]             ; iOutPrecision
    STR wzr,[sp,#16]            ; iClipPrecision
    MOV w9,#5
    STR w9,[sp,#24]             ; iQuality = CLEARTYPE_QUALITY
    STR wzr,[sp,#32]            ; iPitchAndFamily
    ADRP x9,SegoeUI
    ADD x9,x9,SegoeUI
    STR x9,[sp,#40]             ; pszFaceName
    BL CreateFontW
    MOV x19,x0

    ADRP x9,hFont
    ADD x9,x9,hFont
    LDR x0,[x9]
    CBZ x0,cef_store
    BL DeleteObject
cef_store
    ADRP x9,hFont
    ADD x9,x9,hFont
    STR x19,[x9]

    ADD sp,sp,#64
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
CreateEditorFont ENDP

; ------------------------------------------------------------------------------
; ThemeInitFont - first font, before the main window exists
;
; Called from WinMain ahead of CreateWindowExW, because WM_CREATE hands hFont to
; the editor and would otherwise be handed nothing. ThemeSyncFont corrects the
; scale once the window is up.
; ------------------------------------------------------------------------------
ThemeInitFont PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!

    BL ThemeGetDpi
    MOV w19,w0
    MOV w0,w19
    BL CreateEditorFont
    ADRP x9,g_fontDpi
    ADD x9,x9,g_fontDpi
    STR w19,[x9]

    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
ThemeInitFont ENDP

; ------------------------------------------------------------------------------
; ThemeSyncFont - rebuild the font if the window sits at a different DPI
;
; A window can open on a monitor whose DPI differs from the system value the
; first font was built for. Doing nothing leaves the editor at the wrong size
; until the first WM_DPICHANGED, which on a stationary window never comes.
; ------------------------------------------------------------------------------
ThemeSyncFont PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!

    BL ThemeGetDpi
    MOV w19,w0
    ADRP x9,g_fontDpi
    ADD x9,x9,g_fontDpi
    LDR w10,[x9]
    CMP w19,w10
    B.EQ tsf_done

    MOV w0,w19
    BL CreateEditorFont
    ADRP x9,g_fontDpi
    ADD x9,x9,g_fontDpi
    STR w19,[x9]

    ; The new font is deliberately not handed to the control here. ThemeApply
    ; calls ThemeApplyEditor immediately after this, and that does it with
    ; EN_CHANGE silenced - sending WM_SETFONT from here would raise the
    ; notification unguarded and mark an untouched document as edited.

tsf_done
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
ThemeSyncFont ENDP

; ------------------------------------------------------------------------------
; ThemeApplyDwm - title bar colour and Mica backdrop
; ------------------------------------------------------------------------------
ThemeApplyDwm PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    SUB sp,sp,#16

    ADRP x9,hWnd
    ADD x9,x9,hWnd
    LDR x19,[x9]

    ; Dark title bar, current attribute number
    ADRP x9,g_isDark
    ADD x9,x9,g_isDark
    LDR w9,[x9]
    STR w9,[sp,#0]
    MOV x0,x19
    MOV w1,#DWMWA_USE_IMMERSIVE_DARK_MODE
    MOV x2,sp
    MOV w3,#4
    BL DwmSetWindowAttribute

    ; Same request under the pre-19041 attribute number
    MOV x0,x19
    MOV w1,#DWMWA_USE_IMMERSIVE_DARK_MODE_OLD
    MOV x2,sp
    MOV w3,#4
    BL DwmSetWindowAttribute

    ; Mica backdrop - correct in both modes, DWM tints it to match
    MOV w9,#DWMSBT_MAINWINDOW
    STR w9,[sp,#0]
    MOV x0,x19
    MOV w1,#DWMWA_SYSTEMBACKDROP_TYPE
    MOV x2,sp
    MOV w3,#4
    BL DwmSetWindowAttribute

    ; Legacy Mica flag for builds that predate the backdrop attribute
    MOV w9,#1
    STR w9,[sp,#0]
    MOV x0,x19
    MOV w1,#DWMWA_MICA_EFFECT
    MOV x2,sp
    MOV w3,#4
    BL DwmSetWindowAttribute

    ADD sp,sp,#16
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
ThemeApplyDwm ENDP

; ------------------------------------------------------------------------------
; ThemeEnsureSbBrush - status bar background brush for the mode in force
; ------------------------------------------------------------------------------
ThemeEnsureSbBrush PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp

    ADRP x9,g_hSbBrush
    ADD x9,x9,g_hSbBrush
    LDR x0,[x9]
    CBZ x0,tesb_create
    BL DeleteObject
    ADRP x9,g_hSbBrush
    ADD x9,x9,g_hSbBrush
    STR xzr,[x9]

tesb_create
    ADRP x9,g_isDark
    ADD x9,x9,g_isDark
    LDR w9,[x9]
    CBZ w9,tesb_done            ; light mode never paints, so needs no brush
    MOV w0,#(THEME_DARK_SB_BG :AND: 0xFFFF)
    MOVK w0,#(THEME_DARK_SB_BG :SHR: 16),LSL #16
    BL CreateSolidBrush
    ADRP x9,g_hSbBrush
    ADD x9,x9,g_hSbBrush
    STR x0,[x9]

tesb_done
    LDP x29,x30,[sp],#16
    RET
ThemeEnsureSbBrush ENDP

; ------------------------------------------------------------------------------
; ThemeApply - resolve the mode and repaint everything that follows it
; ------------------------------------------------------------------------------
ThemeApply PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp

    ADRP x9,g_themeMode
    ADD x9,x9,g_themeMode
    LDR w10,[x9]
    CMP w10,#THEME_MODE_LIGHT
    B.EQ tap_light
    CMP w10,#THEME_MODE_DARK
    B.EQ tap_dark
    BL ThemeReadSystem
    MOV w10,w0
    B tap_resolved
tap_light
    MOV w10,#0
    B tap_resolved
tap_dark
    MOV w10,#1
tap_resolved
    ADRP x9,g_isDark
    ADD x9,x9,g_isDark
    STR w10,[x9]

    BL ThemeApplyDwm
    BL ThemeSyncFont            ; window may sit at a DPI the font predates
    BL ThemeApplyEditor
    BL ThemeEnsureSbBrush

    ; Rebuilding the status text is what flips the part between owner-drawn and
    ; control-drawn; the flag travels with SB_SETTEXT, not separately.
    ADRP x9,hStatusBar
    ADD x9,x9,hStatusBar
    LDR x9,[x9]
    CBZ x9,tap_no_status
    BL UpdateStatusBar
tap_no_status

    BL ThemeUpdateMenu

    ADRP x9,hWnd
    ADD x9,x9,hWnd
    LDR x0,[x9]
    MOV x1,#0
    MOV w2,#TRUE
    BL InvalidateRect

    LDP x29,x30,[sp],#16
    RET
ThemeApply ENDP

; ------------------------------------------------------------------------------
; ThemeApplyEditor - background and text colour of the RichEdit control
;
; EM_SETCHARFORMAT sets the control's modify flag AND raises EN_CHANGE, whose
; handler reads that flag straight back and rewrites the title. Silencing the
; notification for the duration is therefore not optional: restoring the flag
; afterwards is too late, the title already claims the document was edited.
; ------------------------------------------------------------------------------
ThemeApplyEditor PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    STP x21,x22,[sp,#-16]!

    ADRP x9,hEdit
    ADD x9,x9,hEdit
    LDR x19,[x9]
    CBZ x19,tae_done

    ; Silence EN_CHANGE and remember the modify flag
    MOV x0,x19
    MOV w1,#EM_SETEVENTMASK
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    MOV x20,x0                  ; previous event mask

    MOV x0,x19
    MOV w1,#EM_GETMODIFY
    MOV x2,#0
    MOV x3,#0
    BL SendMessageW
    MOV x21,x0                  ; previous modify flag

    ADRP x22,themeFormat
    ADD x22,x22,themeFormat
    MOV w9,#CHARFORMAT2_SIZE
    STR w9,[x22,#0]
    MOV w9,#CFM_COLOR
    MOVK w9,#(CFM_COLOR :SHR: 16),LSL #16
    STR w9,[x22,#CF_dwMask]

    ADRP x9,g_isDark
    ADD x9,x9,g_isDark
    LDR w9,[x9]
    CBZ w9,tae_light

    MOV x0,x19
    MOV w1,#EM_SETBKGNDCOLOR
    MOV x2,#0
    MOV w3,#(THEME_DARK_BG :AND: 0xFFFF)
    MOVK w3,#(THEME_DARK_BG :SHR: 16),LSL #16
    BL SendMessageW
    MOV w9,#(THEME_DARK_TEXT :AND: 0xFFFF)
    MOVK w9,#(THEME_DARK_TEXT :SHR: 16),LSL #16
    STR w9,[x22,#CF_crTextColor]
    B tae_set

tae_light
    MOV x0,x19
    MOV w1,#EM_SETBKGNDCOLOR
    MOV x2,#0
    MOV w3,#(THEME_LIGHT_BG :AND: 0xFFFF)
    MOVK w3,#(THEME_LIGHT_BG :SHR: 16),LSL #16
    BL SendMessageW
    MOV w9,#THEME_LIGHT_TEXT
    STR w9,[x22,#CF_crTextColor]

tae_set
    MOV x0,x19
    MOV w1,#EM_SETCHARFORMAT
    MOV w2,#SCF_ALL
    MOV x3,x22
    BL SendMessageW

    ; WM_SETFONT belongs inside the silenced region too. Handing a RichEdit a
    ; new font makes it reflow, which raises EN_CHANGE and sets the modify flag
    ; exactly like a character format change does. Sending it after the mask was
    ; restored is what put the asterisk back on an untouched document.
    MOV x0,x19
    MOV w1,#WM_SETFONT
    ADRP x9,hFont
    ADD x9,x9,hFont
    LDR x2,[x9]
    MOV w3,#TRUE
    BL SendMessageW

    ; Restore the flag first, then let notifications through again
    MOV x0,x19
    MOV w1,#EM_SETMODIFY
    MOV x2,x21
    MOV x3,#0
    BL SendMessageW

    MOV x0,x19
    MOV w1,#EM_SETEVENTMASK
    MOV x2,#0
    MOV x3,x20
    BL SendMessageW

tae_done
    LDP x21,x22,[sp],#16
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
ThemeApplyEditor ENDP

; ------------------------------------------------------------------------------
; ThemeSetStatusText  x0 = pointer to a wide string
;
; Always copies into the module buffer first. In owner-draw mode the control
; keeps the pointer and hands it back on every repaint, so a caller's local
; buffer would be dangling the moment that caller returned.
; ------------------------------------------------------------------------------
ThemeSetStatusText PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp

    MOV x9,x0                   ; source
    ADRP x10,g_statusText
    ADD x10,x10,g_statusText
    MOV w11,#0                  ; index
tsst_copy
    CMP w11,#STATUS_TEXT_MAX
    B.HS tsst_terminate
    LDRH w12,[x9,w11,UXTW #1]
    STRH w12,[x10,w11,UXTW #1]
    CBZ w12,tsst_copied
    ADD w11,w11,#1
    B tsst_copy
tsst_terminate
    STRH wzr,[x10,w11,UXTW #1]
tsst_copied

    ADRP x9,hStatusBar
    ADD x9,x9,hStatusBar
    LDR x0,[x9]
    CBZ x0,tsst_done

    ; wParam carries the part index, with SBT_OWNERDRAW added when we paint
    ADRP x9,g_isDark
    ADD x9,x9,g_isDark
    LDR w9,[x9]
    CBZ w9,tsst_plain
    MOV w2,#SBT_OWNERDRAW
    B tsst_send
tsst_plain
    MOV w2,#0
tsst_send
    MOV w1,#SB_SETTEXTW
    ADRP x3,g_statusText
    ADD x3,x3,g_statusText
    BL SendMessageW

tsst_done
    LDP x29,x30,[sp],#16
    RET
ThemeSetStatusText ENDP

; ------------------------------------------------------------------------------
; ThemeDrawStatusBar  x0 = DRAWITEMSTRUCT*
;
; The text arrives back as itemData, which is the pointer handed to SB_SETTEXT.
; The rectangle is copied out before use: DrawText adjusts what it is given, and
; the structure belongs to the control.
; ------------------------------------------------------------------------------
ThemeDrawStatusBar PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!
    STP x21,x22,[sp,#-16]!
    SUB sp,sp,#16               ; RECT scratch

    MOV x19,x0                  ; pDis
    LDR x20,[x19,#DIS_HDC]
    LDR x21,[x19,#DIS_ITEMDATA]

    LDR w9,[x19,#DIS_RCITEM]
    STR w9,[sp,#0]
    LDR w9,[x19,#(DIS_RCITEM+4)]
    STR w9,[sp,#4]
    LDR w9,[x19,#(DIS_RCITEM+8)]
    STR w9,[sp,#8]
    LDR w9,[x19,#(DIS_RCITEM+12)]
    STR w9,[sp,#12]

    ADRP x9,g_hSbBrush
    ADD x9,x9,g_hSbBrush
    LDR x22,[x9]
    CBZ x22,tdsb_text
    MOV x0,x20
    MOV x1,sp
    MOV x2,x22
    BL FillRect

tdsb_text
    CBZ x21,tdsb_done

    MOV x0,x20
    MOV w1,#TRANSPARENT_BK
    BL SetBkMode

    MOV x0,x20
    MOV w1,#(THEME_DARK_SB_TEXT :AND: 0xFFFF)
    MOVK w1,#(THEME_DARK_SB_TEXT :SHR: 16),LSL #16
    BL SetTextColor

    ; Same left margin the control uses, so switching modes shifts nothing
    LDR w9,[sp,#0]
    ADD w9,w9,#SB_TEXT_INSET
    STR w9,[sp,#0]

    MOV x0,x20
    MOV x1,x21
    MOV w2,#-1                  ; null terminated
    MOV x3,sp
    MOV w4,#(DT_LEFT :OR: DT_VCENTER :OR: DT_SINGLELINE :OR: DT_NOPREFIX)
    BL DrawTextW

tdsb_done
    MOV w0,#TRUE
    ADD sp,sp,#16
    LDP x21,x22,[sp],#16
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
ThemeDrawStatusBar ENDP

; ------------------------------------------------------------------------------
; ThemeSetMode  w0 = one of the THEME_MODE_* values
; ------------------------------------------------------------------------------
ThemeSetMode PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,g_themeMode
    ADD x9,x9,g_themeMode
    STR w0,[x9]
    BL ThemeApply
    LDP x29,x30,[sp],#16
    RET
ThemeSetMode ENDP

; ------------------------------------------------------------------------------
; ThemeOnSettingChange - WM_SETTINGCHANGE arrived
;
; Only the mode that follows Windows has anything to do here. An explicit Light
; or Dark choice deliberately ignores the system switching underneath it.
; ------------------------------------------------------------------------------
ThemeOnSettingChange PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,g_themeMode
    ADD x9,x9,g_themeMode
    LDR w9,[x9]
    CBNZ w9,tosc_done
    BL ThemeApply
tosc_done
    LDP x29,x30,[sp],#16
    RET
ThemeOnSettingChange ENDP

; ------------------------------------------------------------------------------
; ThemeOnDpiChanged  x0 = wParam, x1 = lParam
;
; lParam points at the window rect Windows suggests, already worked out so the
; window keeps its physical size and stays on the monitor that raised the
; message. Taking that rect verbatim is the documented contract - computing our
; own is how windows drift across monitors on every DPI change.
; ------------------------------------------------------------------------------
ThemeOnDpiChanged PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!

    MOV x19,x1                  ; suggested RECT
    AND w20,w0,#0xFFFF          ; LOWORD(wParam) = new DPI
    MOV w0,w20
    BL CreateEditorFont
    ADRP x9,g_fontDpi
    ADD x9,x9,g_fontDpi
    STR w20,[x9]                ; keep ThemeSyncFont from redoing this
    BL ThemeApplyEditor

    CBZ x19,todc_done
    LDR w2,[x19,#0]             ; left  -> X
    LDR w3,[x19,#4]             ; top   -> Y
    LDR w4,[x19,#8]
    SUB w4,w4,w2                ; right - left = cx
    LDR w5,[x19,#12]
    SUB w5,w5,w3                ; bottom - top = cy
    ADRP x9,hWnd
    ADD x9,x9,hWnd
    LDR x0,[x9]
    MOV x1,#0
    MOV w6,#(SWP_NOZORDER+SWP_NOACTIVATE)
    BL SetWindowPos

todc_done
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
ThemeOnDpiChanged ENDP

; ------------------------------------------------------------------------------
; ThemeUpdateMenu - put the bullet next to the mode in force
;
; CheckMenuRadioItem does in one call what three CheckMenuItem calls only
; approximate: it clears the other two and draws a bullet rather than a tick,
; which is what a set of mutually exclusive choices should look like.
;
; Known limitation, same as the other two targets: the menu bar strip stays
; light in dark mode. Its background is drawn by the window manager from a
; system colour an application cannot override without owner-drawing the whole
; menu, which would cost more than it buys.
; ------------------------------------------------------------------------------
ThemeUpdateMenu PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp

    ADRP x9,hMenu
    ADD x9,x9,hMenu
    LDR x0,[x9]
    CBZ x0,tum_done

    MOV w1,#IDM_VIEWTHEMESYSTEM
    MOV w2,#IDM_VIEWTHEMEDARK
    ADRP x9,g_themeMode
    ADD x9,x9,g_themeMode
    LDR w9,[x9]
    MOV w3,#IDM_VIEWTHEMESYSTEM
    ADD w3,w3,w9                ; the three IDs are consecutive by design
    MOV w4,#MF_BYCOMMAND
    BL CheckMenuRadioItem

tum_done
    LDP x29,x30,[sp],#16
    RET
ThemeUpdateMenu ENDP

; ------------------------------------------------------------------------------
; ThemeCleanup - release what this module allocated, from WM_DESTROY
; ------------------------------------------------------------------------------
ThemeCleanup PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    ADRP x9,g_hSbBrush
    ADD x9,x9,g_hSbBrush
    LDR x0,[x9]
    CBZ x0,tcl_done
    BL DeleteObject
    ADRP x9,g_hSbBrush
    ADD x9,x9,g_hSbBrush
    STR xzr,[x9]
tcl_done
    LDP x29,x30,[sp],#16
    RET
ThemeCleanup ENDP

; ------------------------------------------------------------------------------
; ThemeReadSystem -> w0 = 1 when Windows is set to dark, 0 when light
;
; Any registry failure reports light: that is what Windows itself falls back to
; when the value is absent, and the safer answer on a system without the key.
;
; HKEY_CURRENT_USER is sign-extended on purpose. The SDK defines it as
; (ULONG_PTR)((LONG)0x80000001), and a LONG cast to a 64-bit unsigned type
; carries its sign bit with it.
; ------------------------------------------------------------------------------
ThemeReadSystem PROC
    STP x29,x30,[sp,#-16]!
    MOV x29,sp
    STP x19,x20,[sp,#-16]!

    MOV w0,#1
    MOVK w0,#0x8000,LSL #16
    SXTW x0,w0
    ADRP x1,ThemeRegPath
    ADD x1,x1,ThemeRegPath
    MOV w2,#0
    MOV w3,#(KEY_READ :AND: 0xFFFF)
    MOVK w3,#(KEY_READ :SHR: 16),LSL #16
    ADRP x4,themeKey
    ADD x4,x4,themeKey
    BL RegOpenKeyExW
    CBNZ w0,trs_light

    MOV w9,#4
    ADRP x10,themeSize
    ADD x10,x10,themeSize
    STR w9,[x10]
    ADRP x9,themeKey
    ADD x9,x9,themeKey
    LDR x0,[x9]
    ADRP x1,ThemeRegValue
    ADD x1,x1,ThemeRegValue
    MOV x2,#0
    ADRP x3,themeType
    ADD x3,x3,themeType
    ADRP x4,themeValue
    ADD x4,x4,themeValue
    MOV x5,x10
    BL RegQueryValueExW
    MOV w19,w0
    ADRP x9,themeKey
    ADD x9,x9,themeKey
    LDR x0,[x9]
    BL RegCloseKey
    CBNZ w19,trs_light

    ; AppsUseLightTheme: 0 means dark, anything else means light
    ADRP x9,themeValue
    ADD x9,x9,themeValue
    LDR w9,[x9]
    CBNZ w9,trs_light
    MOV w0,#1
    B trs_done

trs_light
    MOV w0,#0

trs_done
    LDP x19,x20,[sp],#16
    LDP x29,x30,[sp],#16
    RET
ThemeReadSystem ENDP
    END
