;===============================================================================
; lib/json.ahk — JSON Decoder/Encoder for AutoHotKey v1.1
;===============================================================================

json_ws := A_Space . "`t" . "`n" . "`r"
json_OBJ := 1
json_ARR := 2
json_STR := 3
json_NUM := 4
json_BOOL := 5
json_NULL := 6

JSON_Decode(str) {
    pos := 1
    return _JSON_Parse(str, pos, json_ws, json_OBJ, json_ARR, json_STR, json_NUM, json_BOOL, json_NULL)
}

_JSON_Parse(ByRef str, ByRef pos, ws, OBJ, ARR, pSTR, pNUM, pBOOL, pNULL) {
    _JSON_SkipWhitespace(str, pos, ws)
    ch := SubStr(str, pos, 1)
    if (ch = "{")
        return _JSON_ParseObject(str, pos, ws, OBJ, ARR, pSTR, pNUM, pBOOL, pNULL)
    else if (ch = "[")
        return _JSON_ParseArray(str, pos, ws, OBJ, ARR, pSTR, pNUM, pBOOL, pNULL)
    else if (ch = """")
        return _JSON_ParseString(str, pos, pSTR)
    else if (ch = "t" || ch = "f")
        return _JSON_ParseBool(str, pos, pBOOL)
    else if (ch = "n")
        return _JSON_ParseNull(str, pos, pNULL)
    else
        return _JSON_ParseNumber(str, pos, pNUM)
}

_JSON_ParseObject(ByRef str, ByRef pos, ws, OBJ, ARR, pSTR, pNUM, pBOOL, pNULL) {
    obj := {}
    pos++
    _JSON_SkipWhitespace(str, pos, ws)
    if (SubStr(str, pos, 1) = "}") {
        pos++
        return obj
    }
    while (true) {
        _JSON_SkipWhitespace(str, pos, ws)
        if (SubStr(str, pos, 1) = """") {
            key := _JSON_ParseString(str, pos, pSTR)
        } else {
            return obj
        }
        _JSON_SkipWhitespace(str, pos, ws)
        if (SubStr(str, pos, 1) = ":")
            pos++
        else
            return obj
        _JSON_SkipWhitespace(str, pos, ws)
        obj[key] := _JSON_Parse(str, pos, ws, OBJ, ARR, pSTR, pNUM, pBOOL, pNULL)
        _JSON_SkipWhitespace(str, pos, ws)
        ch := SubStr(str, pos, 1)
        if (ch = ",")
            pos++
        else if (ch = "}") {
            pos++
            break
        } else {
            break
        }
    }
    return obj
}

_JSON_ParseArray(ByRef str, ByRef pos, ws, OBJ, ARR, pSTR, pNUM, pBOOL, pNULL) {
    arr := []
    pos++
    _JSON_SkipWhitespace(str, pos, ws)
    if (SubStr(str, pos, 1) = "]") {
        pos++
        return arr
    }
    while (true) {
        _JSON_SkipWhitespace(str, pos, ws)
        arr.Push(_JSON_Parse(str, pos, ws, OBJ, ARR, pSTR, pNUM, pBOOL, pNULL))
        _JSON_SkipWhitespace(str, pos, ws)
        ch := SubStr(str, pos, 1)
        if (ch = ",")
            pos++
        else if (ch = "]") {
            pos++
            break
        } else {
            break
        }
    }
    return arr
}

_JSON_ParseString(ByRef str, ByRef pos, pSTR) {
    pos++
    result := ""
    while (true) {
        if (pos > StrLen(str))
            break
        ch := SubStr(str, pos, 1)
        if (ch = """") {
            pos++
            break
        } else if (ch = "\") {
            pos++
            esc := SubStr(str, pos, 1)
            if (esc = "n")
                result .= "`n"
            else if (esc = "r")
                result .= "`r"
            else if (esc = "t")
                result .= "`t"
            else if (esc = """")
                result .= """"
            else if (esc = "\")
                result .= "\"
            else if (esc = "/")
                result .= "/"
            else if (esc = "u") {
                hex := SubStr(str, pos + 1, 4)
                pos += 4
                val := _HexToDec(hex)
                result .= Chr(val)
            } else {
                result .= esc
            }
            pos++
        } else {
            result .= ch
            pos++
        }
    }
    return result
}


JSON_Encode(obj) {
    if (IsObject(obj)) {
        if _JSON_IsArray(obj)
            return _JSON_EncodeArray(obj)
        else
            return _JSON_EncodeObject(obj)
    } else if (obj is "number")
        return _JSON_FormatNumber(obj)
    else if (obj = true)
        return "true"
    else if (obj = false)
        return "false"
    else if (obj = "")
        return "null"
    else
        return _JSON_EncodeString(obj)
}

_JSON_IsArray(obj) {
    if (!IsObject(obj))
        return false
    count := 0
    for k, v in obj
        count++
    if (count = 0)
        return false
    for k, v in obj {
        if (!(k = Floor(k)) || k < 1 || k > count)
            return false
    }
    return true
}

_JSON_EncodeObject(obj) {
    result := "{"
    first := true
    for k, v in obj {
        if (!first)
            result .= ","
        first := false
        result .= _JSON_EncodeString(k) . ":" . JSON_Encode(v)
    }
    result .= "}"
    return result
}

_JSON_EncodeArray(obj) {
    result := "["
    first := true
    for i, v in obj {
        if (!first)
            result .= ","
        first := false
        result .= JSON_Encode(v)
    }
    result .= "]"
    return result
}

_JSON_EncodeString(str) {
    result := """"
    Loop, % StrLen(str) {
        ch := SubStr(str, A_Index, 1)
        if (ch = """")
            result .= "\"""
        else if (ch = "\")
            result .= "\\"
        else if (ch = "`n")
            result .= "\n"
        else if (ch = "`r")
            result .= "\r"
        else if (ch = "`t")
            result .= "\t"
        else if (ch = "`b")
            result .= "\b"
        else if (ch = "`f")
            result .= "\f"
        else if (Asc(ch) < 0x20)
            result .= "\u" . _DecToHex4(Asc(ch))
        else
            result .= ch
    }
    result .= """"
    return result
}

_JSON_FormatNumber(num) {
    if (num = Round(num))
        return Round(num)
    return num
}

_DecToHex4(val) {
    hex := "0123456789ABCDEF"
    result := ""
    Loop, 4 {
        result := SubStr(hex, (val & 0xF) + 1, 1) . result
        val >>= 4
    }
    return result
}
_JSON_ParseNumber(ByRef str, ByRef pos, pNUM) {
    start := pos
    if (SubStr(str, pos, 1) = "-")
        pos++
    while (pos <= StrLen(str) && SubStr(str, pos, 1) ~= "[0-9]")
        pos++
    if (pos <= StrLen(str) && SubStr(str, pos, 1) = ".") {
        pos++
        while (pos <= StrLen(str) && SubStr(str, pos, 1) ~= "[0-9]")
            pos++
    }
    if (pos <= StrLen(str) && (SubStr(str, pos, 1) = "e" || SubStr(str, pos, 1) = "E")) {
        pos++
        if (pos <= StrLen(str) && (SubStr(str, pos, 1) = "+" || SubStr(str, pos, 1) = "-"))
            pos++
        while (pos <= StrLen(str) && SubStr(str, pos, 1) ~= "[0-9]")
            pos++
    }
    numStr := SubStr(str, start, pos - start)
    return numStr + 0
}

_JSON_ParseBool(ByRef str, ByRef pos, pBOOL) {
    if (SubStr(str, pos, 4) = "true") {
        pos += 4
        return true
    } else if (SubStr(str, pos, 5) = "false") {
        pos += 5
        return false
    }
    return ""
}

_JSON_ParseNull(ByRef str, ByRef pos, pNULL) {
    if (SubStr(str, pos, 4) = "null") {
        pos += 4
        return ""
    }
    return ""
}

_JSON_SkipWhitespace(ByRef str, ByRef pos, ws) {
    while (pos <= StrLen(str) && InStr(ws, SubStr(str, pos, 1)))
        pos++
}

_HexToDec(hex) {
    result := 0
    Loop, 4 {
        ch := SubStr(hex, A_Index, 1)
        val := 0
        if (ch >= "0" && ch <= "9")
            val := Asc(ch) - Asc("0")
        else if (ch >= "a" && ch <= "f")
            val := Asc(ch) - Asc("a") + 10
        else if (ch >= "A" && ch <= "F")
            val := Asc(ch) - Asc("A") + 10
        result := result * 16 + val
    }
    return result
}