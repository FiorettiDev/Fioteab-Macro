;===============================================================================
; lib/ocr.ahk â€” Tesseract OCR interface
;===============================================================================

global g_tesseractExe
g_ocrTempDir := A_Temp . "\FioteabMacro\ocr"

OCR_CheckTesseract() {
    locations := []
    locations.Push("C:\Program Files\Tesseract-OCR\tesseract.exe")
    locations.Push("C:\Program Files (x86)\Tesseract-OCR\tesseract.exe")
    locations.Push(A_ProgramFiles . "\Tesseract-OCR\tesseract.exe")

    for each, path in locations {
        if (FileExist(path))
            return path
    }

    ; Check config path
    cfgPath := ConfigGet("tesseract_path", "", "")
    if (cfgPath != "" && FileExist(cfgPath))
        return cfgPath

    return ""
}

OCR_RecognizeRegion(x, y, w, h, lang = "eng") {
    global g_tesseractExe, g_ocrTempDir

    if (g_tesseractExe = "" || !FileExist(g_tesseractExe))
        return ""

    FileCreateDir, %g_ocrTempDir%

    imagePath := g_ocrTempDir . "\ocr_" . A_TickCount . ".png"
    if (!Screenshot_Region(x, y, w, h, imagePath))
        return ""

    result := OCR_RunTesseract(imagePath, lang)

    FileDelete, %imagePath%
    txtPath := imagePath . ".txt"
    if (FileExist(txtPath))
        FileDelete, %txtPath%

    return result
}

OCR_RecognizeFile(imagePath, lang = "eng") {
    global g_tesseractExe

    if (g_tesseractExe = "" || !FileExist(g_tesseractExe))
        return ""
    if (!FileExist(imagePath))
        return ""

    return OCR_RunTesseract(imagePath, lang)
}

OCR_RunTesseract(imagePath, lang) {
    global g_tesseractExe

    basePath := SubStr(imagePath, 1, StrLen(imagePath) - 4)
    outputTxt := basePath . ".txt"

    if (FileExist(outputTxt))
        FileDelete, %outputTxt%

    cmd := """" . g_tesseractExe . """ """ . imagePath . """ """ . basePath . """ -l " . lang
    RunWait, %cmd%, , Hide UseErrorLevel

    if (ErrorLevel != 0)
        return ""

    if (!FileExist(outputTxt))
        return ""

    FileRead, result, %outputTxt%
    return Trim(result)
}

OCR_CheckMerchant(imagePath) {
    text := OCR_RecognizeFile(imagePath, "eng")
    if (text = "")
        return ""

    textLower := Format("{:L}", text)

    if (InStr(textLower, "mari"))
        return "Mari"
    if (InStr(textLower, "jester"))
        return "Jester"
    if (InStr(textLower, "rin"))
        return "Rin"

    return ""
}

OCR_CheckItemName(imagePath, itemName) {
    text := OCR_RecognizeFile(imagePath, "eng")
    if (text = "")
        return false

    textLower := Format("{:L}", text)
    itemLower := Format("{:L}", itemName)

    return InStr(textLower, itemLower) ? true : false
}

