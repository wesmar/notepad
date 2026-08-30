;=============================================================================
; NOTEPAD x64 - Theme Module (theme.asm)
;=============================================================================
; Dark mode, Mica backdrop and the View -> Theme menu.
;
; WHY THIS IS ITS OWN MODULE:
;   A Win32 window gets none of the modern Windows appearance for free, and the
;   three surfaces that make it up are driven by mechanisms that have nothing to
;   do with each other:
;     - the title bar is the Desktop Window Manager's, set through
;       DwmSetWindowAttribute
;     - the editor is a RichEdit control, coloured through its own EM_ messages
;     - the frame backdrop is again DWM, a separate attribute
;   Keeping them together in one file is the only way the three stay in step.
;
; NO HARD DEPENDENCY ON DWM:
;   dwmapi.dll is loaded at run time, exactly as the previous ApplyMica did.
;   On a system without it every call here degrades to a no-op and the editor
;   still runs - which is what keeps the Windows 7 claim in the README true.
;
; NOTHING IS PERSISTED:
;   The README states the program writes nothing to the registry and creates no
;   files of its own. The theme choice therefore lives for the session only; the
;   registry is read, never written.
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

    ; Selected mode, driven by the View -> Theme menu.
    ; THEME_MODE_SYSTEM follows the Windows setting and reacts to changes of it.
    g_themeMode     dd THEME_MODE_SYSTEM

    ; Resolved result of the above: 1 = paint dark, 0 = paint light.
    g_isDark        dd 0

    ; DPI the current hFont was built for. Zero means no font has been made yet.
    ; Kept so ThemeSyncFont can leave GDI alone when nothing has moved.
    g_fontDpi       dd 0

    ; Brush for the status bar background, rebuilt whenever the mode changes.
    ALIGN 8
    g_hSbBrush      dq 0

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
.DATA?

    ALIGN 8
    themeKey        dq ?        ; 64-bit registry key handle
    themeValue      dd ?        ; DWORD read back from the value above
    themeType       dd ?        ; Value type reported by the API
    themeSize       dd ?        ; Value size, in and out
    themeFmt        CHARFORMAT2 <>   ; Reused by ThemeApply, never re-entered

    ; Owner-drawn status bar text.
    ; SB_SETTEXT with SBT_OWNERDRAW keeps the pointer rather than the string, and
    ; the control hands it back in every WM_DRAWITEM - long after the caller's
    ; own buffer has gone out of scope. The text therefore has to live here.
    ALIGN 8
    g_statusText    dw 512 dup(?)

.CODE

;-----------------------------------------------------------------------------
; ThemeReadSystem - Read the Windows app theme setting
;
; Returns EAX = 1 when Windows is set to dark, 0 when light.
; Any registry failure reports light: that is what Windows itself falls back to
; when the value is absent, and it is the safer answer on an older system where
; the key does not exist at all.
;-----------------------------------------------------------------------------
ThemeReadSystem PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 40h

    ; RegOpenKeyExW(HKEY_CURRENT_USER, ThemeRegPath, 0, KEY_READ, &themeKey)
    mov rcx, HKEY_CURRENT_USER
    lea rdx, ThemeRegPath
    xor r8d, r8d
    mov r9d, KEY_READ
    lea rax, themeKey
    mov QWORD PTR [rsp+20h], rax
    call RegOpenKeyExW
    test eax, eax
    jnz @@Light

    ; RegQueryValueExW(themeKey, ThemeRegValue, NULL, &themeType, &themeValue, &themeSize)
    mov themeSize, 4
    mov rcx, themeKey
    lea rdx, ThemeRegValue
    xor r8d, r8d
    lea r9, themeType
    lea rax, themeValue
    mov QWORD PTR [rsp+20h], rax
    lea rax, themeSize
    mov QWORD PTR [rsp+28h], rax
    call RegQueryValueExW
    mov r10d, eax                 ; Keep the result across RegCloseKey

    mov rcx, themeKey
    call RegCloseKey

    test r10d, r10d
    jnz @@Light

    ; AppsUseLightTheme: 0 means dark, anything else means light
    mov eax, themeValue
    test eax, eax
    jnz @@Light
    mov eax, 1
    jmp @@Done

@@Light:
    xor eax, eax

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeReadSystem ENDP

;-----------------------------------------------------------------------------
; ThemeResolve - Turn the selected mode into the effective dark/light flag
;
; Writes g_isDark. THEME_MODE_SYSTEM consults Windows; the two explicit modes
; answer for themselves without touching the registry.
;-----------------------------------------------------------------------------
ThemeResolve PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 20h

    mov eax, g_themeMode
    cmp eax, THEME_MODE_LIGHT
    je @@ForceLight
    cmp eax, THEME_MODE_DARK
    je @@ForceDark

    call ThemeReadSystem
    mov g_isDark, eax
    jmp @@Done

@@ForceLight:
    mov g_isDark, 0
    jmp @@Done

@@ForceDark:
    mov g_isDark, 1

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeResolve ENDP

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
ThemeApplyDwm PROC
    LOCAL hDwm:QWORD
    LOCAL pFunc:QWORD
    LOCAL attrVal:DWORD

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 40h

    lea rcx, DwmApiDllName
    call LoadLibrary
    test rax, rax
    jz @@Exit
    mov hDwm, rax

    mov rcx, hDwm
    lea rdx, DwmSetWindowAttributeName
    call GetProcAddress
    test rax, rax
    jz @@FreeAndExit
    mov pFunc, rax

    ; Dark title bar, current attribute number
    mov eax, g_isDark
    mov attrVal, eax
    mov rcx, hWnd
    mov edx, DWMWA_USE_IMMERSIVE_DARK_MODE
    lea r8, attrVal
    mov r9d, 4
    mov rax, pFunc
    call rax

    ; Same request under the pre-19041 attribute number
    mov eax, g_isDark
    mov attrVal, eax
    mov rcx, hWnd
    mov edx, DWMWA_USE_IMMERSIVE_DARK_MODE_OLD
    lea r8, attrVal
    mov r9d, 4
    mov rax, pFunc
    call rax

    ; Mica backdrop - correct in both modes, DWM tints it to match
    mov attrVal, DWMSBT_MAINWINDOW
    mov rcx, hWnd
    mov edx, DWMWA_SYSTEMBACKDROP_TYPE
    lea r8, attrVal
    mov r9d, 4
    mov rax, pFunc
    call rax

    ; Legacy Mica flag for builds that predate the backdrop attribute
    mov attrVal, 1
    mov rcx, hWnd
    mov edx, DWMWA_MICA_EFFECT
    lea r8, attrVal
    mov r9d, 4
    mov rax, pFunc
    call rax

@@FreeAndExit:
    mov rcx, hDwm
    call FreeLibrary

@@Exit:
    mov rsp, rbp
    pop rbp
    ret
ThemeApplyDwm ENDP

;-----------------------------------------------------------------------------
; ThemeApplyEditor - Background and text colour of the RichEdit control
;
; EM_SETBKGNDCOLOR paints the whole client area, including the margin past the
; last line, which is why the window does not end up dark with a white strip
; under the text. The text colour has to travel separately as a CHARFORMAT2
; with SCF_ALL, because the background message says nothing about glyphs.
;-----------------------------------------------------------------------------
ThemeApplyEditor PROC
    LOCAL wasModified:DWORD
    LOCAL oldMask:DWORD

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 40h

    mov rax, hEdit
    test rax, rax
    jz @@Done

    ; EM_SETCHARFORMAT sets the control's modify flag, and a document that
    ; has only been recoloured has not been edited. Without this the title
    ; bar shows the asterisk from the moment the window opens, and closing
    ; an untouched file asks whether to save it.
    ; EM_SETCHARFORMAT also raises EN_CHANGE, and this window's handler for
    ; that reads the modify flag straight back and rewrites the title. The
    ; notification therefore has to be silenced for the duration, not just
    ; the flag restored afterwards - by the time SendMessage returns, the
    ; title already says the document was edited.
    mov rcx, hEdit
    mov edx, EM_SETEVENTMASK
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov oldMask, eax

    mov rcx, hEdit
    mov edx, EM_GETMODIFY
    xor r8d, r8d
    xor r9d, r9d
    call SendMessage
    mov wasModified, eax

    ; EM_SETBKGNDCOLOR(0 = use the colour given, colour)
    cmp g_isDark, 0
    je @@LightBg
    mov r9d, THEME_DARK_BG
    jmp @@SetBg
@@LightBg:
    mov r9d, THEME_LIGHT_BG
@@SetBg:
    mov rcx, hEdit
    mov edx, EM_SETBKGNDCOLOR
    xor r8d, r8d
    call SendMessage

    ; CHARFORMAT2 carrying nothing but the text colour
    lea rcx, themeFmt
    mov edx, sizeof CHARFORMAT2
    call RtlZeroMemory
    mov themeFmt.cbSize, sizeof CHARFORMAT2
    mov themeFmt.dwMask, CFM_COLOR
    cmp g_isDark, 0
    je @@LightText
    mov themeFmt.crTextColor, THEME_DARK_TEXT
    jmp @@SetText
@@LightText:
    mov themeFmt.crTextColor, THEME_LIGHT_TEXT
@@SetText:
    mov rcx, hEdit
    mov edx, EM_SETCHARFORMAT
    mov r8d, SCF_ALL
    lea r9, themeFmt
    call SendMessage

    ; WM_SETFONT belongs inside the silenced region too. Handing a RichEdit
    ; a new font makes it reflow, which raises EN_CHANGE and sets the modify
    ; flag exactly like a character format change does.
    mov rcx, hEdit
    mov edx, WM_SETFONT
    mov r8, hFont
    mov r9d, TRUE
    call SendMessage

    mov rcx, hEdit
    mov edx, EM_SETMODIFY
    mov r8d, wasModified
    xor r9d, r9d
    call SendMessage

    mov rcx, hEdit
    mov edx, EM_SETEVENTMASK
    xor r8d, r8d
    mov r9d, oldMask
    call SendMessage

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeApplyEditor ENDP

;-----------------------------------------------------------------------------
; ThemeApply - Resolve the mode and repaint everything that follows it
;
; Safe to call at any time: on window creation, from the menu, and again when
; Windows reports its own setting changed.
;-----------------------------------------------------------------------------
ThemeApply PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 30h

    call ThemeResolve
    call ThemeApplyDwm
    call ThemeSyncFont            ; window may sit at a DPI the font predates
    call ThemeApplyEditor
    call ThemeEnsureSbBrush

    ; Rebuilding the status text is what flips the part between owner-drawn
    ; and control-drawn; the flag travels with SB_SETTEXT, not separately.
    mov rax, hStatusBar
    test rax, rax
    jz @@NoStatus
    call UpdateStatusBar
@@NoStatus:

    ; The status bar keeps the system colours; see the note in ThemeUpdateMenu.
    mov rcx, hWnd
    xor edx, edx
    mov r8d, TRUE
    call InvalidateRect

    mov rsp, rbp
    pop rbp
    ret
ThemeApply ENDP

;-----------------------------------------------------------------------------
; ThemeSetMode - Menu handler, RCX = one of the THEME_MODE_* values
;-----------------------------------------------------------------------------
ThemeSetMode PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 20h

    mov g_themeMode, ecx
    call ThemeApply

    mov rsp, rbp
    pop rbp
    ret
ThemeSetMode ENDP

;-----------------------------------------------------------------------------
; ThemeOnSettingChange - WM_SETTINGCHANGE arrived
;
; Only the mode that follows Windows has anything to do here. An explicit Light
; or Dark choice deliberately ignores the system switching underneath it.
;-----------------------------------------------------------------------------
ThemeOnSettingChange PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 20h

    cmp g_themeMode, THEME_MODE_SYSTEM
    jne @@Done
    call ThemeApply

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeOnSettingChange ENDP

;-----------------------------------------------------------------------------
; ThemeUpdateMenu - Put the bullet next to the mode in force
;
; Called from UpdateMenuState, which already runs on WM_INITMENUPOPUP, so the
; three items are correct every time the View menu is opened.
;
; Known limitation, unchanged from the previous release: the menu bar strip
; itself stays light in dark mode. Its background is drawn by the window
; manager from a system colour that an application cannot override without
; owner-drawing the entire menu, which would cost more than it buys.
;-----------------------------------------------------------------------------
ThemeUpdateMenu PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 30h

    mov rcx, hWnd
    call GetMenu
    test rax, rax
    jz @@Done

    ; CheckMenuRadioItem(hMenu, first, last, selected, MF_BYCOMMAND)
    mov rcx, rax
    mov edx, IDM_VIEWTHEMESYSTEM
    mov r8d, IDM_VIEWTHEMEDARK
    mov r9d, IDM_VIEWTHEMESYSTEM
    add r9d, g_themeMode          ; the three IDs are consecutive by design
    mov DWORD PTR [rsp+20h], MF_BYCOMMAND
    call CheckMenuRadioItem

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeUpdateMenu ENDP

;=============================================================================
; PER-MONITOR DPI
;=============================================================================
; The manifest declares PerMonitorV2. That is a promise, not a feature: it tells
; Windows to stop scaling the window on the application's behalf, and hands the
; job over in the form of WM_DPICHANGED. Declaring it without handling the
; message is worse than not declaring it at all - the window then keeps its
; 96 DPI pixel sizes on a 192 DPI monitor and simply comes out half size.
;=============================================================================

;-----------------------------------------------------------------------------
; ThemeGetDpi - DPI of the monitor the main window is on
;
; GetDpiForWindow is the only call that answers per monitor, and it arrived in
; Windows 10 1607, so it is resolved at run time. Where it is missing there is
; no per-monitor DPI to report anyway, and the device context answers with the
; system-wide value, which is then the correct one.
;
; Returns EAX = dots per inch, never zero.
;-----------------------------------------------------------------------------
ThemeGetDpi PROC
    LOCAL hUser:QWORD
    LOCAL pFunc:QWORD
    LOCAL hDC:QWORD
    LOCAL dpiVal:DWORD

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 40h

    lea rcx, User32DllName
    call GetModuleHandle          ; user32 is already loaded - no need to pin it
    test rax, rax
    jz @@ViaDeviceContext
    mov hUser, rax

    mov rcx, hUser
    lea rdx, GetDpiForWindowName
    call GetProcAddress
    test rax, rax
    jz @@ViaDeviceContext
    mov pFunc, rax

    mov rcx, hWnd
    mov rax, pFunc
    call rax
    test eax, eax
    jz @@ViaDeviceContext
    jmp @@Done

@@ViaDeviceContext:
    mov rcx, hWnd
    call GetDC
    test rax, rax
    jz @@Fallback
    mov hDC, rax

    mov rcx, hDC
    mov edx, LOGPIXELSX
    call GetDeviceCaps
    mov dpiVal, eax               ; a local, not a push: pushing here would leave
                                  ; RSP off its 16-byte boundary at the next call

    mov rcx, hWnd
    mov rdx, hDC
    call ReleaseDC

    mov eax, dpiVal
    test eax, eax
    jnz @@Done

@@Fallback:
    mov eax, BASE_DPI             ; No answer from anywhere - assume unscaled

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeGetDpi ENDP

;-----------------------------------------------------------------------------
; CreateEditorFont - Build hFont for a given DPI, RCX = dots per inch
;
; Replaces whatever hFont held, deleting the old object first, so this is also
; the path WM_DPICHANGED takes. The face is checked rather than trusted:
; CreateFontIndirect never fails, it substitutes, so the only way to find out
; whether the requested face exists is to read back what was actually made.
;-----------------------------------------------------------------------------
CreateEditorFont PROC
    LOCAL dpi:DWORD
    LOCAL oldFont:QWORD
    LOCAL fontH:DWORD

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 40h

    mov dpi, ecx
    mov rax, hFont
    mov oldFont, rax

    ; lfHeight = -MulDiv(BASE_FONT_HEIGHT, dpi, BASE_DPI)
    ; Negative asks for character height rather than cell height.
    mov ecx, BASE_FONT_HEIGHT
    mov edx, dpi
    mov r8d, BASE_DPI
    call MulDiv
    neg eax
    mov fontH, eax                ; kept in a local, not a register: RAX, RCX,
                                  ; RDX and R8-R11 are all volatile across the
                                  ; calls below and would not survive

    lea rcx, LOGFONTStruct
    mov edx, sizeof LOGFONT
    call RtlZeroMemory
    mov eax, fontH
    mov LOGFONTStruct.lfHeight, eax
    mov LOGFONTStruct.lfWeight, 400
    mov LOGFONTStruct.lfCharSet, 1
    lea rcx, LOGFONTStruct.lfFaceName
    lea rdx, DefaultFontName
    call lstrcpy
    lea rcx, LOGFONTStruct
    call CreateFontIndirect
    mov hFont, rax
    test rax, rax
    jz @@Fallback

    ; Read the face back and compare - a substitution means the face is absent
    mov rcx, hFont
    mov edx, sizeof LOGFONT
    lea r8, LOGFONTStruct
    call GetObject
    lea rcx, LOGFONTStruct.lfFaceName
    lea rdx, DefaultFontName
    call lstrcmp
    test eax, eax
    jz @@Made
    mov rcx, hFont
    call DeleteObject

@@Fallback:
    ; fontH already holds the scaled height - the face is the only thing changing
    lea rcx, LOGFONTStruct
    mov edx, sizeof LOGFONT
    call RtlZeroMemory
    mov eax, fontH
    mov LOGFONTStruct.lfHeight, eax
    mov LOGFONTStruct.lfWeight, 400
    mov LOGFONTStruct.lfCharSet, 1
    lea rcx, LOGFONTStruct.lfFaceName
    lea rdx, FallbackFontName
    call lstrcpy
    lea rcx, LOGFONTStruct
    call CreateFontIndirect
    mov hFont, rax

@@Made:
    ; The previous font is released only now: the control kept using it until
    ; the replacement was ready, so deleting it earlier would have left the
    ; editor drawing with a handle that no longer names an object.
    mov rax, oldFont
    test rax, rax
    jz @@Done
    mov rcx, oldFont
    call DeleteObject

@@Done:
    mov rsp, rbp
    pop rbp
    ret
CreateEditorFont ENDP

;-----------------------------------------------------------------------------
; ThemeInitFont - First font, before the main window exists
;
; Called from WinMain ahead of CreateWindowEx, because WM_CREATE hands hFont to
; the editor and would otherwise be handed nothing. There is no window to ask
; about DPI yet, so ThemeGetDpi answers from the screen device context, which is
; the system-wide value. ThemeSyncFont corrects it once the window is up.
;-----------------------------------------------------------------------------
ThemeInitFont PROC
    LOCAL dpi:DWORD

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 30h

    call ThemeGetDpi
    mov dpi, eax
    mov ecx, dpi
    call CreateEditorFont
    mov eax, dpi
    mov g_fontDpi, eax

    mov rsp, rbp
    pop rbp
    ret
ThemeInitFont ENDP

;-----------------------------------------------------------------------------
; ThemeSyncFont - Rebuild the font if the window sits at a different DPI
;
; The window can open on a monitor whose DPI differs from the system one the
; first font was built for. Doing nothing here leaves the editor with text at
; the wrong size until the first WM_DPICHANGED, which on a stationary window
; never comes. The DPI is remembered so a theme change alone does not send GDI
; through a needless font rebuild.
;-----------------------------------------------------------------------------
ThemeSyncFont PROC
    LOCAL dpi:DWORD

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 30h

    call ThemeGetDpi
    mov dpi, eax
    cmp eax, g_fontDpi
    je @@Done

    mov ecx, dpi
    call CreateEditorFont
    mov eax, dpi
    mov g_fontDpi, eax

    ; The new font is deliberately not handed to the control here. ThemeApply
    ; calls ThemeApplyEditor immediately after this, and that does it with
    ; EN_CHANGE silenced - sending WM_SETFONT from here would raise the
    ; notification unguarded and mark an untouched document as edited.

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeSyncFont ENDP

;-----------------------------------------------------------------------------
; ThemeOnDpiChanged - WM_DPICHANGED, RCX = wParam, RDX = lParam
;
; wParam carries the new DPI in both halves; lParam points at the window rect
; Windows suggests, already worked out so the window keeps its physical size and
; stays on the monitor that raised the message. Taking that rect verbatim is the
; documented contract - computing our own is how windows end up drifting across
; monitors on every DPI change.
;-----------------------------------------------------------------------------
ThemeOnDpiChanged PROC
    LOCAL newDpi:DWORD
    LOCAL pRect:QWORD
    LOCAL newX:DWORD
    LOCAL newY:DWORD
    LOCAL newW:DWORD
    LOCAL newH:DWORD

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 60h

    movzx eax, cx                 ; LOWORD(wParam) = new DPI
    mov newDpi, eax
    mov pRect, rdx

    ; Rebuild the font at the new scale and hand it to the editor
    mov ecx, newDpi
    call CreateEditorFont
    mov eax, newDpi
    mov g_fontDpi, eax            ; keep ThemeSyncFont from redoing this

    ; Through ThemeApplyEditor, so the font change travels with EN_CHANGE
    ; silenced and a DPI change cannot mark the document as edited.
    call ThemeApplyEditor

    ; Unpack the suggested rectangle while a register still points at it
    mov rax, pRect
    test rax, rax
    jz @@Done
    mov r10, rax
    mov ecx, DWORD PTR [r10]      ; left
    mov newX, ecx
    mov ecx, DWORD PTR [r10+4]    ; top
    mov newY, ecx
    mov ecx, DWORD PTR [r10+8]    ; right
    sub ecx, newX
    mov newW, ecx
    mov ecx, DWORD PTR [r10+12]   ; bottom
    sub ecx, newY
    mov newH, ecx

    ; SetWindowPos(hWnd, NULL, X, Y, cx, cy, flags)
    ;   RCX RDX R8 R9 then [RSP+20h] cx, [RSP+28h] cy, [RSP+30h] flags
    mov eax, newW
    mov DWORD PTR [rsp+20h], eax
    mov eax, newH
    mov DWORD PTR [rsp+28h], eax
    mov DWORD PTR [rsp+30h], SWP_NOZORDER or SWP_NOACTIVATE
    mov r9d, newY
    mov r8d, newX
    xor edx, edx                  ; hWndInsertAfter = NULL, z-order untouched
    mov rcx, hWnd
    call SetWindowPos

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeOnDpiChanged ENDP

;=============================================================================
; OWNER-DRAWN STATUS BAR
;=============================================================================
; The status bar is a comctl32 control and it fills its own background from a
; system colour. No message overrides that, and SetWindowTheme does not reach
; it either, so in dark mode the part is marked SBT_OWNERDRAW and painted here.
; In light mode the control is left alone - it already draws the right thing,
; and hand-painting it would only introduce a second version of the truth.
;=============================================================================

;-----------------------------------------------------------------------------
; ThemeEnsureSbBrush - Background brush matching the mode in force
;-----------------------------------------------------------------------------
ThemeEnsureSbBrush PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 20h

    mov rax, g_hSbBrush
    test rax, rax
    jz @@Create
    mov rcx, g_hSbBrush
    call DeleteObject
    mov g_hSbBrush, 0

@@Create:
    cmp g_isDark, 0
    je @@Done                     ; Light mode never paints, so it needs no brush
    mov ecx, THEME_DARK_SB_BG
    call CreateSolidBrush
    mov g_hSbBrush, rax

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeEnsureSbBrush ENDP

;-----------------------------------------------------------------------------
; ThemeSetStatusText - Put text in the status bar, RCX = pointer to a wide string
;
; Always copies into the module buffer first. In owner-draw mode the control
; keeps the pointer and hands it back on every repaint, so a caller's local
; buffer would be a dangling pointer the moment that caller returned. Copying
; unconditionally means the light and dark paths cannot drift apart.
;-----------------------------------------------------------------------------
ThemeSetStatusText PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 30h

    ; Copy at most 511 characters, always null terminated
    mov r10, rcx                  ; source
    lea r11, g_statusText         ; destination
    xor eax, eax                  ; index
@@Copy:
    cmp eax, 511
    jae @@Terminate
    mov dx, WORD PTR [r10+rax*2]
    mov WORD PTR [r11+rax*2], dx
    test dx, dx
    jz @@Copied
    inc eax
    jmp @@Copy
@@Terminate:
    mov WORD PTR [r11+rax*2], 0
@@Copied:

    mov rax, hStatusBar
    test rax, rax
    jz @@Done

    ; wParam carries the part index, with SBT_OWNERDRAW added when we paint
    cmp g_isDark, 0
    je @@Plain
    mov r8d, SBT_OWNERDRAW
    jmp @@Send
@@Plain:
    xor r8d, r8d
@@Send:
    mov rcx, hStatusBar
    mov edx, SB_SETTEXT
    lea r9, g_statusText
    call SendMessage

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeSetStatusText ENDP

;-----------------------------------------------------------------------------
; ThemeDrawStatusBar - WM_DRAWITEM for the status bar, RCX = DRAWITEMSTRUCT*
;
; The text arrives back as itemData, which is the pointer handed to SB_SETTEXT.
; The rectangle is copied out before use: DrawText adjusts what it is given, and
; the structure belongs to the control.
;-----------------------------------------------------------------------------
ThemeDrawStatusBar PROC
    LOCAL pDis:QWORD
    LOCAL hdcItem:QWORD
    LOCAL pText:QWORD
    LOCAL rc:RECTSTRUCT

    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 50h

    mov pDis, rcx
    mov rax, QWORD PTR [rcx+DIS_HDC]
    mov hdcItem, rax
    mov rax, QWORD PTR [rcx+DIS_ITEMDATA]
    mov pText, rax

    ; Copy the rectangle out of the structure
    mov r10, pDis
    mov eax, DWORD PTR [r10+DIS_RCITEM]
    mov rc.left, eax
    mov eax, DWORD PTR [r10+DIS_RCITEM+4]
    mov rc.top, eax
    mov eax, DWORD PTR [r10+DIS_RCITEM+8]
    mov rc.right, eax
    mov eax, DWORD PTR [r10+DIS_RCITEM+12]
    mov rc.bottom, eax

    ; Background
    mov rax, g_hSbBrush
    test rax, rax
    jz @@Text
    mov rcx, hdcItem
    lea rdx, rc
    mov r8, g_hSbBrush
    call FillRect

@@Text:
    mov rax, pText
    test rax, rax
    jz @@Done

    mov rcx, hdcItem
    mov edx, TRANSPARENT
    call SetBkMode

    mov rcx, hdcItem
    mov edx, THEME_DARK_SB_TEXT
    call SetTextColor

    ; Same left margin the control uses, so switching modes does not shift text
    mov eax, rc.left
    add eax, SB_TEXT_INSET
    mov rc.left, eax

    mov rcx, hdcItem
    mov rdx, pText
    mov r8d, -1                   ; null terminated
    lea r9, rc
    mov DWORD PTR [rsp+20h], DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX
    call DrawTextW

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeDrawStatusBar ENDP

;-----------------------------------------------------------------------------
; ThemeCleanup - Release what this module allocated, called from WM_DESTROY
;-----------------------------------------------------------------------------
ThemeCleanup PROC
    push rbp
    mov rbp, rsp
    and rsp, -16
    sub rsp, 20h

    mov rax, g_hSbBrush
    test rax, rax
    jz @@Done
    mov rcx, g_hSbBrush
    call DeleteObject
    mov g_hSbBrush, 0

@@Done:
    mov rsp, rbp
    pop rbp
    ret
ThemeCleanup ENDP

END
