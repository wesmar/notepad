;=============================================================================
; NOTEPAD x86 - Theme Module (theme.asm)
;=============================================================================
; Dark mode, Mica backdrop, per-monitor DPI and the owner-drawn status bar.
;
; This is the 32-bit counterpart of x64\theme.asm. Same behaviour, same order of
; operations; only the calling convention differs, so everything here goes
; through INVOKE and stdcall instead of loading RCX, RDX, R8 and R9 by hand.
;
; WHY THIS IS ITS OWN MODULE:
;   A Win32 window gets none of the modern Windows appearance for free, and the
;   surfaces that make it up answer to mechanisms that have nothing to do with
;   each other: the title bar belongs to the Desktop Window Manager, the editor
;   is a RichEdit control coloured through its own EM_ messages, and the status
;   bar is a comctl32 control that has to be painted by hand. Keeping the three
;   together is the only way they stay in step.
;
; NO HARD DEPENDENCY ON DWM:
;   dwmapi.dll is loaded at run time, exactly as the previous ApplyMica did. On
;   a system without it every call degrades to a no-op and the editor still
;   runs, which is what keeps the older-Windows claim in the README true.
;
; NOTHING IS PERSISTED:
;   The README states the program writes nothing to the registry and creates no
;   files of its own. The theme choice therefore lives for the session only; the
;   registry is read, never written.
;
; Architecture: x86 (32-bit)
; Calling Convention: stdcall
;=============================================================================

.386                            ; 32-bit instruction set
.model flat, stdcall            ; Flat memory model, stdcall convention
option casemap:none             ; Case-sensitive symbols

include data.inc                ; Declarations (EXTERNDEF side, no MAIN_FILE)
include proto.inc               ; Function prototypes

;=============================================================================
; MODULE DATA
;=============================================================================
.data

    ; Selected mode, driven by the View -> Theme menu.
    ; THEME_MODE_SYSTEM follows the Windows setting and reacts to changes of it.
    g_themeMode     dd THEME_MODE_SYSTEM

    ; Resolved result of the above: 1 = paint dark, 0 = paint light.
    g_isDark        dd 0

    ; DPI the current hFont was built for. Zero means no font has been made yet,
    ; so ThemeSyncFont can leave GDI alone when nothing has moved.
    g_fontDpi       dd 0

    ; Status bar background brush, rebuilt whenever the mode changes.
    g_hSbBrush      dd 0

    ; HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize
    ThemeRegPath    dw "S","o","f","t","w","a","r","e","\","M","i","c","r","o","s","o","f","t"
                    dw "\","W","i","n","d","o","w","s","\","C","u","r","r","e","n","t","V","e","r"
                    dw "s","i","o","n","\","T","h","e","m","e","s","\","P","e","r","s","o","n"
                    dw "a","l","i","z","e",0

    ; DWORD value: 0 = apps use dark theme, non-zero = light
    ThemeRegValue   dw "A","p","p","s","U","s","e","L","i","g","h","t","T","h","e","m","e",0

    ; GetDpiForWindow lives in user32 from Windows 10 1607 onwards. The module is
    ; already in the process, so it is looked up rather than loaded.
    User32DllName   dw "u","s","e","r","3","2",".","d","l","l",0
    GetDpiForWindowName db "GetDpiForWindow", 0

;=============================================================================
; MODULE SCRATCH
;=============================================================================
.data?

    themeKey        dd ?        ; Registry key handle
    themeValue      dd ?        ; DWORD read back from the value above
    themeType       dd ?        ; Value type reported by the API
    themeSize       dd ?        ; Value size, in and out

    ; Owner-drawn status bar text.
    ; SB_SETTEXT with SBT_OWNERDRAW keeps the pointer rather than the string, and
    ; the control hands it back on every WM_DRAWITEM - long after the caller's
    ; own buffer has gone out of scope. The text therefore has to live here.
    g_statusText    dw 512 dup(?)

.code

;-----------------------------------------------------------------------------
; ThemeReadSystem - Read the Windows app theme setting
;
; Returns EAX = 1 when Windows is set to dark, 0 when light. Any registry
; failure reports light: that is what Windows itself falls back to when the
; value is absent, and it is the safer answer on an older system where the key
; does not exist at all.
;-----------------------------------------------------------------------------
ThemeReadSystem proc
    LOCAL rc:DWORD

    invoke RegOpenKeyExW, HKEY_CURRENT_USER, offset ThemeRegPath, 0, KEY_READ, offset themeKey
    test eax, eax
    jnz ThemeReadSystem_Light

    mov themeSize, 4
    invoke RegQueryValueExW, themeKey, offset ThemeRegValue, 0, offset themeType, offset themeValue, offset themeSize
    mov rc, eax
    invoke RegCloseKey, themeKey
    cmp rc, 0
    jne ThemeReadSystem_Light

    ; AppsUseLightTheme: 0 means dark, anything else means light
    cmp themeValue, 0
    jne ThemeReadSystem_Light
    mov eax, 1
    ret

ThemeReadSystem_Light:
    xor eax, eax
    ret
ThemeReadSystem endp

;-----------------------------------------------------------------------------
; ThemeResolve - Turn the selected mode into the effective dark/light flag
;
; Writes g_isDark. THEME_MODE_SYSTEM consults Windows; the two explicit modes
; answer for themselves without touching the registry.
;-----------------------------------------------------------------------------
ThemeResolve proc
    .if g_themeMode == THEME_MODE_LIGHT
        mov g_isDark, 0
    .elseif g_themeMode == THEME_MODE_DARK
        mov g_isDark, 1
    .else
        invoke ThemeReadSystem
        mov g_isDark, eax
    .endif
    ret
ThemeResolve endp

;-----------------------------------------------------------------------------
; ThemeApplyDwm - Title bar colour and Mica backdrop
;
; dwmapi.dll is resolved at run time and released again, so the import table
; stays free of it and the binary still starts on a system that has no DWM.
;
; Attribute 20 is the documented DWMWA_USE_IMMERSIVE_DARK_MODE. Windows 10
; builds before 19041 used 19 for the same thing, so both are set and the one
; the running build does not recognise is simply refused.
;-----------------------------------------------------------------------------
ThemeApplyDwm proc
    LOCAL hDwm:DWORD
    LOCAL pFunc:DWORD
    LOCAL attrVal:DWORD

    invoke LoadLibrary, offset DwmApiDllName
    test eax, eax
    jz ThemeApplyDwm_Exit
    mov hDwm, eax

    invoke GetProcAddress, hDwm, offset DwmSetWindowAttributeName
    test eax, eax
    jz ThemeApplyDwm_Free
    mov pFunc, eax

    ; Dark title bar, current attribute number
    mov eax, g_isDark
    mov attrVal, eax
    push 4
    lea eax, attrVal
    push eax
    push DWMWA_USE_IMMERSIVE_DARK_MODE
    push hWnd
    call pFunc

    ; Same request under the pre-19041 attribute number
    mov eax, g_isDark
    mov attrVal, eax
    push 4
    lea eax, attrVal
    push eax
    push DWMWA_USE_IMMERSIVE_DARK_MODE_OLD
    push hWnd
    call pFunc

    ; Mica backdrop - correct in both modes, DWM tints it to match
    mov attrVal, DWMSBT_MAINWINDOW
    push 4
    lea eax, attrVal
    push eax
    push DWMWA_SYSTEMBACKDROP_TYPE
    push hWnd
    call pFunc

    ; Legacy Mica flag for builds that predate the backdrop attribute
    mov attrVal, 1
    push 4
    lea eax, attrVal
    push eax
    push DWMWA_MICA_EFFECT
    push hWnd
    call pFunc

ThemeApplyDwm_Free:
    invoke FreeLibrary, hDwm

ThemeApplyDwm_Exit:
    ret
ThemeApplyDwm endp

;-----------------------------------------------------------------------------
; ThemeGetDpi - DPI of the monitor the main window is on
;
; GetDpiForWindow is the only call that answers per monitor, and it arrived in
; Windows 10 1607, so it is resolved at run time. Where it is missing there is
; no per-monitor DPI to report anyway, and the device context answers with the
; system-wide value, which is then the correct one.
;
; Also called before the main window exists, with hWnd still zero. GetDC(NULL)
; returns the screen device context, which is exactly the answer wanted then.
;
; Returns EAX = dots per inch, never zero.
;-----------------------------------------------------------------------------
ThemeGetDpi proc
    LOCAL hUser:DWORD
    LOCAL pFunc:DWORD
    LOCAL hdcScreen:DWORD
    LOCAL dpiVal:DWORD

    mov dpiVal, 0

    .if hWnd != 0
        invoke GetModuleHandle, offset User32DllName
        .if eax != 0
            mov hUser, eax
            invoke GetProcAddress, hUser, offset GetDpiForWindowName
            .if eax != 0
                mov pFunc, eax
                push hWnd
                call pFunc
                mov dpiVal, eax
            .endif
        .endif
    .endif

    .if dpiVal == 0
        invoke GetDC, hWnd
        .if eax != 0
            mov hdcScreen, eax
            invoke GetDeviceCaps, hdcScreen, LOGPIXELSX
            mov dpiVal, eax
            invoke ReleaseDC, hWnd, hdcScreen
        .endif
    .endif

    .if dpiVal == 0
        mov dpiVal, BASE_DPI        ; No answer from anywhere - assume unscaled
    .endif

    mov eax, dpiVal
    ret
ThemeGetDpi endp

;-----------------------------------------------------------------------------
; CreateEditorFont - Build hFont for a given DPI
;
; Replaces whatever hFont held, releasing the old object only once the new one
; is ready, so the control never draws with a handle that no longer names an
; object. The face is checked rather than trusted: CreateFontIndirect never
; fails, it substitutes, so the only way to learn whether the requested face
; exists is to read back what was actually made.
;-----------------------------------------------------------------------------
CreateEditorFont proc dpi:DWORD
    LOCAL oldFont:DWORD
    LOCAL fontH:DWORD

    mov eax, hFont
    mov oldFont, eax

    ; lfHeight = -MulDiv(BASE_FONT_HEIGHT, dpi, BASE_DPI)
    ; Negative asks for character height rather than cell height.
    invoke MulDiv, BASE_FONT_HEIGHT, dpi, BASE_DPI
    neg eax
    mov fontH, eax

    invoke RtlZeroMemory, addr LOGFONTStruct, sizeof LOGFONT
    mov eax, fontH
    mov LOGFONTStruct.lfHeight, eax
    mov LOGFONTStruct.lfWeight, 400
    mov LOGFONTStruct.lfCharSet, 1
    invoke lstrcpy, addr LOGFONTStruct.lfFaceName, offset DefaultFontName
    invoke CreateFontIndirect, addr LOGFONTStruct
    mov hFont, eax
    test eax, eax
    jz CreateEditorFont_Fallback

    ; Read the face back and compare - a substitution means the face is absent
    invoke GetObject, hFont, sizeof LOGFONT, addr LOGFONTStruct
    invoke lstrcmp, addr LOGFONTStruct.lfFaceName, offset DefaultFontName
    test eax, eax
    jz CreateEditorFont_Made
    invoke DeleteObject, hFont

CreateEditorFont_Fallback:
    ; fontH already holds the scaled height - the face is the only thing changing
    invoke RtlZeroMemory, addr LOGFONTStruct, sizeof LOGFONT
    mov eax, fontH
    mov LOGFONTStruct.lfHeight, eax
    mov LOGFONTStruct.lfWeight, 400
    mov LOGFONTStruct.lfCharSet, 1
    invoke lstrcpy, addr LOGFONTStruct.lfFaceName, offset FallbackFontName
    invoke CreateFontIndirect, addr LOGFONTStruct
    mov hFont, eax

CreateEditorFont_Made:
    .if oldFont != 0
        invoke DeleteObject, oldFont
    .endif
    ret
CreateEditorFont endp

;-----------------------------------------------------------------------------
; ThemeInitFont - First font, before the main window exists
;
; Called from WinMain ahead of CreateWindowEx, because WM_CREATE hands hFont to
; the editor and would otherwise be handed nothing. There is no window to ask
; about DPI yet, so ThemeGetDpi answers from the screen device context, which is
; the system-wide value. ThemeSyncFont corrects it once the window is up.
;-----------------------------------------------------------------------------
ThemeInitFont proc
    LOCAL dpi:DWORD

    invoke ThemeGetDpi
    mov dpi, eax
    invoke CreateEditorFont, dpi
    mov eax, dpi
    mov g_fontDpi, eax
    ret
ThemeInitFont endp

;-----------------------------------------------------------------------------
; ThemeSyncFont - Rebuild the font if the window sits at a different DPI
;
; The window can open on a monitor whose DPI differs from the system one the
; first font was built for. Doing nothing here leaves the editor with text at
; the wrong size until the first WM_DPICHANGED, which on a stationary window
; never comes. The DPI is remembered so a theme change alone does not send GDI
; through a needless font rebuild.
;-----------------------------------------------------------------------------
ThemeSyncFont proc
    LOCAL dpi:DWORD

    invoke ThemeGetDpi
    mov dpi, eax
    mov ecx, g_fontDpi
    .if eax != ecx
        invoke CreateEditorFont, dpi
        mov eax, dpi
        mov g_fontDpi, eax
    ; The new font is deliberately not handed to the control here. ThemeApply
    ; calls ThemeApplyEditor immediately after this, and that does it with
    ; EN_CHANGE silenced - sending WM_SETFONT from here would raise the
    ; notification unguarded and mark an untouched document as edited.
    .endif
    ret
ThemeSyncFont endp

;-----------------------------------------------------------------------------
; ThemeApplyEditor - Background and text colour of the RichEdit control
;
; EM_SETBKGNDCOLOR paints the whole client area, including the margin past the
; last line, which is why the window does not end up dark with a white strip
; under the text. The text colour has to travel separately as a CHARFORMAT2
; with SCF_ALL, because the background message says nothing about glyphs.
;-----------------------------------------------------------------------------
ThemeApplyEditor proc
    LOCAL cf:CHARFORMAT2
    LOCAL wasModified:DWORD
    LOCAL oldMask:DWORD

    .if hEdit == 0
        ret
    .endif

    ; EM_SETCHARFORMAT sets the control's modify flag, and a document that
    ; has only been recoloured has not been edited. Without this the title
    ; bar shows the asterisk from the moment the window opens, and closing
    ; an untouched file asks whether to save it.
    ; EM_SETCHARFORMAT also raises EN_CHANGE, and this window's handler for
    ; that reads the modify flag straight back and rewrites the title. The
    ; notification therefore has to be silenced for the duration, not just
    ; the flag restored afterwards - by the time SendMessage returns, the
    ; title already says the document was edited.
    invoke SendMessage, hEdit, EM_SETEVENTMASK, 0, 0
    mov oldMask, eax

    invoke SendMessage, hEdit, EM_GETMODIFY, 0, 0
    mov wasModified, eax

    .if g_isDark != 0
        invoke SendMessage, hEdit, EM_SETBKGNDCOLOR, 0, THEME_DARK_BG
    .else
        invoke SendMessage, hEdit, EM_SETBKGNDCOLOR, 0, THEME_LIGHT_BG
    .endif

    invoke RtlZeroMemory, addr cf, sizeof CHARFORMAT2
    mov cf.cbSize, sizeof CHARFORMAT2
    mov cf.dwMask, CFM_COLOR
    .if g_isDark != 0
        mov cf.crTextColor, THEME_DARK_TEXT
    .else
        mov cf.crTextColor, THEME_LIGHT_TEXT
    .endif
    invoke SendMessage, hEdit, EM_SETCHARFORMAT, SCF_ALL, addr cf

    ; WM_SETFONT belongs inside the silenced region too. Handing a RichEdit
    ; a new font makes it reflow, which raises EN_CHANGE and sets the modify
    ; flag exactly like a character format change does.
    invoke SendMessage, hEdit, WM_SETFONT, hFont, TRUE

    invoke SendMessage, hEdit, EM_SETMODIFY, wasModified, 0
    invoke SendMessage, hEdit, EM_SETEVENTMASK, 0, oldMask
    ret
ThemeApplyEditor endp

;-----------------------------------------------------------------------------
; ThemeEnsureSbBrush - Status bar background brush for the mode in force
;-----------------------------------------------------------------------------
ThemeEnsureSbBrush proc
    .if g_hSbBrush != 0
        invoke DeleteObject, g_hSbBrush
        mov g_hSbBrush, 0
    .endif
    .if g_isDark != 0
        invoke CreateSolidBrush, THEME_DARK_SB_BG
        mov g_hSbBrush, eax
    .endif
    ret
ThemeEnsureSbBrush endp

;-----------------------------------------------------------------------------
; ThemeApply - Resolve the mode and repaint everything that follows it
;
; Safe to call at any time: on window creation, from the menu, and again when
; Windows reports its own setting changed.
;-----------------------------------------------------------------------------
ThemeApply proc
    invoke ThemeResolve
    invoke ThemeApplyDwm
    invoke ThemeSyncFont            ; window may sit at a DPI the font predates
    invoke ThemeApplyEditor
    invoke ThemeEnsureSbBrush

    ; Rebuilding the status text is what flips the part between owner-drawn and
    ; control-drawn; the flag travels with SB_SETTEXT, not separately.
    .if hStatusBar != 0
        invoke UpdateStatusBar
    .endif

    invoke InvalidateRect, hWnd, 0, TRUE
    ret
ThemeApply endp

;-----------------------------------------------------------------------------
; ThemeSetMode - Menu handler, mode is one of the THEME_MODE_* values
;-----------------------------------------------------------------------------
ThemeSetMode proc mode:DWORD
    mov eax, mode
    mov g_themeMode, eax
    invoke ThemeApply
    ret
ThemeSetMode endp

;-----------------------------------------------------------------------------
; ThemeOnSettingChange - WM_SETTINGCHANGE arrived
;
; Only the mode that follows Windows has anything to do here. An explicit Light
; or Dark choice deliberately ignores the system switching underneath it.
;-----------------------------------------------------------------------------
ThemeOnSettingChange proc
    .if g_themeMode == THEME_MODE_SYSTEM
        invoke ThemeApply
    .endif
    ret
ThemeOnSettingChange endp

;-----------------------------------------------------------------------------
; ThemeUpdateMenu - Put the bullet next to the mode in force
;
; Called from UpdateMenuState, which already runs on WM_INITMENUPOPUP, so the
; three items are correct every time the View menu is opened.
;
; Known limitation, unchanged from the previous release: the menu bar strip
; itself stays light in dark mode. Its background is drawn by the window manager
; from a system colour that an application cannot override without owner-drawing
; the entire menu, which would cost more than it buys.
;-----------------------------------------------------------------------------
ThemeUpdateMenu proc
    LOCAL hMenuBar:DWORD
    LOCAL sel:DWORD

    invoke GetMenu, hWnd
    .if eax == 0
        ret
    .endif
    mov hMenuBar, eax

    mov eax, IDM_VIEWTHEMESYSTEM
    add eax, g_themeMode            ; the three IDs are consecutive by design
    mov sel, eax

    invoke CheckMenuRadioItem, hMenuBar, IDM_VIEWTHEMESYSTEM, IDM_VIEWTHEMEDARK, sel, MF_BYCOMMAND
    ret
ThemeUpdateMenu endp

;-----------------------------------------------------------------------------
; ThemeOnDpiChanged - WM_DPICHANGED
;
; wParam carries the new DPI in both halves; lParam points at the window rect
; Windows suggests, already worked out so the window keeps its physical size and
; stays on the monitor that raised the message. Taking that rect verbatim is the
; documented contract - computing our own is how windows end up drifting across
; monitors on every DPI change.
;-----------------------------------------------------------------------------
ThemeOnDpiChanged proc wp:DWORD, lp:DWORD
    LOCAL newDpi:DWORD
    LOCAL newX:DWORD
    LOCAL newY:DWORD
    LOCAL newW:DWORD
    LOCAL newH:DWORD

    mov eax, wp
    and eax, 0FFFFh                 ; LOWORD(wParam) = new DPI
    mov newDpi, eax

    invoke CreateEditorFont, newDpi
    mov eax, newDpi
    mov g_fontDpi, eax              ; keep ThemeSyncFont from redoing this

    ; Through ThemeApplyEditor, so the font change travels with EN_CHANGE
    ; silenced and a DPI change cannot mark the document as edited.
    invoke ThemeApplyEditor

    .if lp != 0
        mov edx, lp
        mov eax, [edx]              ; left
        mov newX, eax
        mov eax, [edx+4]            ; top
        mov newY, eax
        mov eax, [edx+8]            ; right
        sub eax, newX
        mov newW, eax
        mov eax, [edx+12]           ; bottom
        sub eax, newY
        mov newH, eax
        invoke SetWindowPos, hWnd, 0, newX, newY, newW, newH, SWP_NOZORDER or SWP_NOACTIVATE
    .endif
    ret
ThemeOnDpiChanged endp

;-----------------------------------------------------------------------------
; ThemeSetStatusText - Put text in the status bar
;
; Always copies into the module buffer first. In owner-draw mode the control
; keeps the pointer and hands it back on every repaint, so a caller's local
; buffer would be a dangling pointer the moment that caller returned. Copying
; unconditionally means the light and dark paths cannot drift apart.
;-----------------------------------------------------------------------------
ThemeSetStatusText proc pText:DWORD
    LOCAL i:DWORD

    ; Copy at most 511 characters, always null terminated
    mov i, 0
    mov esi, pText
    mov edi, offset g_statusText
ThemeSetStatusText_Copy:
    cmp i, 511
    jae ThemeSetStatusText_Terminate
    mov ecx, i
    mov ax, word ptr [esi+ecx*2]
    mov word ptr [edi+ecx*2], ax
    test ax, ax
    jz ThemeSetStatusText_Copied
    inc i
    jmp ThemeSetStatusText_Copy
ThemeSetStatusText_Terminate:
    mov ecx, i
    mov word ptr [edi+ecx*2], 0
ThemeSetStatusText_Copied:

    .if hStatusBar == 0
        ret
    .endif

    ; wParam carries the part index, with SBT_OWNERDRAW added when we paint
    .if g_isDark != 0
        invoke SendMessage, hStatusBar, SB_SETTEXT, SBT_OWNERDRAW, offset g_statusText
    .else
        invoke SendMessage, hStatusBar, SB_SETTEXT, 0, offset g_statusText
    .endif
    ret
ThemeSetStatusText endp

;-----------------------------------------------------------------------------
; ThemeDrawStatusBar - WM_DRAWITEM for the status bar
;
; The text arrives back as itemData, which is the pointer handed to SB_SETTEXT.
; The rectangle is copied out before use: DrawText adjusts what it is given, and
; the structure belongs to the control.
;-----------------------------------------------------------------------------
ThemeDrawStatusBar proc pDis:DWORD
    LOCAL hdcItem:DWORD
    LOCAL pText:DWORD
    LOCAL rc:RECT

    mov edx, pDis
    mov eax, [edx+DIS_HDC]
    mov hdcItem, eax
    mov eax, [edx+DIS_ITEMDATA]
    mov pText, eax

    ; Copy the rectangle out of the structure
    mov eax, [edx+DIS_RCITEM]
    mov rc.left, eax
    mov eax, [edx+DIS_RCITEM+4]
    mov rc.top, eax
    mov eax, [edx+DIS_RCITEM+8]
    mov rc.right, eax
    mov eax, [edx+DIS_RCITEM+12]
    mov rc.bottom, eax

    .if g_hSbBrush != 0
        invoke FillRect, hdcItem, addr rc, g_hSbBrush
    .endif

    .if pText != 0
        invoke SetBkMode, hdcItem, TRANSPARENT
        invoke SetTextColor, hdcItem, THEME_DARK_SB_TEXT

        ; Same left margin the control uses, so switching modes shifts nothing
        mov eax, rc.left
        add eax, SB_TEXT_INSET
        mov rc.left, eax

        invoke DrawText, hdcItem, pText, -1, addr rc, \
               DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX
    .endif
    ret
ThemeDrawStatusBar endp

;-----------------------------------------------------------------------------
; ThemeCleanup - Release what this module allocated, called from WM_DESTROY
;-----------------------------------------------------------------------------
ThemeCleanup proc
    .if g_hSbBrush != 0
        invoke DeleteObject, g_hSbBrush
        mov g_hSbBrush, 0
    .endif
    ret
ThemeCleanup endp

end
