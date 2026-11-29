;===============================================================================
; lib/screenshot.ahk — Screen capture utilities
;===============================================================================

;-------------------------------------------------------------------------------
; Screenshot_Region(x, y, w, h, outputPath) — Capture screen region to PNG file.
; Uses GDI+ via DllCall (no external dependencies).
;-------------------------------------------------------------------------------
Screenshot_Region(x, y, w, h, outputPath) {
    ; Initialize GDI+
    if (!g_gdiplusToken) {
        g_gdiplusToken := GDIP_Startup()
    }

    ; Create bitmap from screen
    hBitmap := GDIP_BitmapFromScreen(x . "|" . y . "|" . w . "|" . h)
    if (!hBitmap)
        return false

    ; Save to file
    result := GDIP_SaveBitmapToFile(hBitmap, outputPath)
    GDIP_DisposeImage(hBitmap)
    return result
}

;-------------------------------------------------------------------------------
; Screenshot_FullScreen(outputPath) — Capture full screen to PNG file.
;-------------------------------------------------------------------------------
Screenshot_FullScreen(outputPath) {
    sysW := A_ScreenWidth
    sysH := A_ScreenHeight
    return Screenshot_Region(0, 0, sysW, sysH, outputPath)
}

;-------------------------------------------------------------------------------
; Pixel_GetColor(x, y) — Get pixel color at screen coordinates.
; Returns hex color string (e.g., "0xFF0000").
;-------------------------------------------------------------------------------
Pixel_GetColor(x, y) {
    PixelGetColor, color, %x%, %y%, RGB
    return color
}

;-------------------------------------------------------------------------------
; GDIP_Startup() — Initialize GDI+.
;-------------------------------------------------------------------------------
GDIP_Startup() {
    if (!DllCall("GetModuleHandle", "Str", "gdiplus", "Ptr"))
        DllCall("LoadLibrary", "Str", "gdiplus")
    VarSetCapacity(si, A_PtrSize = 8 ? 24 : 16, 0)
    si := Chr(1)
    DllCall("gdiplus\GdiplusStartup", "PtrP", token, "Ptr", &si, "Ptr", 0)
    return token
}

;-------------------------------------------------------------------------------
; GDIP_BitmapFromScreen(region) — Create GDI+ bitmap from screen region.
; region format: "x|y|w|h"
;-------------------------------------------------------------------------------
GDIP_BitmapFromScreen(region) {
    StringSplit, r, region, |
    x := r1, y := r2, w := r3, h := r4

    hDC := DllCall("GetDC", "Ptr", 0, "Ptr")
    hMemDC := DllCall("CreateCompatibleDC", "Ptr", hDC, "Ptr")
    hBitmap := DllCall("CreateCompatibleBitmap", "Ptr", hDC, "Int", w, "Int", h, "Ptr")
    DllCall("SelectObject", "Ptr", hMemDC, "Ptr", hBitmap)
    DllCall("BitBlt", "Ptr", hMemDC, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", hDC, "Int", x, "Int", y, "UInt", 0x00CC0020 | 0x40000000)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", hDC)

    pBitmap := 0
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "Ptr", hBitmap, "Ptr", 0, "PtrP", pBitmap)
    DllCall("DeleteObject", "Ptr", hBitmap)
    DllCall("DeleteDC", "Ptr", hMemDC)
    return pBitmap
}

;-------------------------------------------------------------------------------
; GDIP_SaveBitmapToFile(pBitmap, outputPath) — Save GDI+ bitmap to file.
;-------------------------------------------------------------------------------
GDIP_SaveBitmapToFile(pBitmap, outputPath) {
    ; Get encoder CLSID for PNG
    pClsid := 0
    VarSetCapacity(clsid, 16, 0)
    if (GDIP_GetEncoderClsid("image/png", pClsid) != 0)
        return false

    status := DllCall("gdiplus\GdipSaveImageToFile", "Ptr", pBitmap, "Str", outputPath, "Ptr", pClsid, "Ptr", 0)
    return (status = 0)
}

;-------------------------------------------------------------------------------
; GDIP_GetEncoderClsid(format, pClsid) — Get encoder CLSID for image format.
;-------------------------------------------------------------------------------
GDIP_GetEncoderClsid(format, ByRef pClsid) {
    count := 0, size := 0
    DllCall("gdiplus\GdipGetImageEncodersSize", "UIntP", count, "UIntP", size)
    if (size = 0)
        return -1

    VarSetCapacity(pi, size, 0)
    DllCall("gdiplus\GdipGetImageEncoders", "UInt", count, "UInt", size, "Ptr", &pi)

    Loop, %count% {
        offset := (A_Index - 1) * (A_PtrSize = 8 ? 32 : 24)
        namePtr := NumGet(pi, offset + (A_PtrSize = 8 ? 16 : 12), "Ptr")
        name := StrGet(namePtr, "UTF-16")
        if (name = format) {
            pClsid := NumGet(pi, offset + (A_PtrSize = 8 ? 0 : 4), "Ptr")
            return 0
        }
    }
    return -1
}

;-------------------------------------------------------------------------------
; GDIP_DisposeImage(pBitmap) — Dispose GDI+ bitmap.
;-------------------------------------------------------------------------------
GDIP_DisposeImage(pBitmap) {
    DllCall("gdiplus\GdipDisposeImage", "Ptr", pBitmap)
}
