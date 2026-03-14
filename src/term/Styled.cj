package lisi.term

import std.collection.ArrayList

public class Styled <: ToString {
    var _text: String
    var _codes: ArrayList<String> = ArrayList<String>()

    public init(text: String) {
        _text = text
    }

    // Foreground colors
    public func black(): Styled { _codes.add("30"); this }
    public func red(): Styled { _codes.add("31"); this }
    public func green(): Styled { _codes.add("32"); this }
    public func yellow(): Styled { _codes.add("33"); this }
    public func blue(): Styled { _codes.add("34"); this }
    public func magenta(): Styled { _codes.add("35"); this }
    public func cyan(): Styled { _codes.add("36"); this }
    public func white(): Styled { _codes.add("37"); this }

    public func brightRed(): Styled { _codes.add("91"); this }
    public func brightGreen(): Styled { _codes.add("92"); this }
    public func brightYellow(): Styled { _codes.add("93"); this }
    public func brightBlue(): Styled { _codes.add("94"); this }
    public func brightMagenta(): Styled { _codes.add("95"); this }
    public func brightCyan(): Styled { _codes.add("96"); this }
    public func brightWhite(): Styled { _codes.add("97"); this }

    // Background colors
    public func bgBlack(): Styled { _codes.add("40"); this }
    public func bgRed(): Styled { _codes.add("41"); this }
    public func bgGreen(): Styled { _codes.add("42"); this }
    public func bgYellow(): Styled { _codes.add("43"); this }
    public func bgBlue(): Styled { _codes.add("44"); this }
    public func bgMagenta(): Styled { _codes.add("45"); this }
    public func bgCyan(): Styled { _codes.add("46"); this }
    public func bgWhite(): Styled { _codes.add("47"); this }

    // Text styles
    public func bold(): Styled { _codes.add("1"); this }
    public func dim(): Styled { _codes.add("2"); this }
    public func italic(): Styled { _codes.add("3"); this }
    public func underline(): Styled { _codes.add("4"); this }
    public func blink(): Styled { _codes.add("5"); this }
    public func inverse(): Styled { _codes.add("7"); this }
    public func strikethrough(): Styled { _codes.add("9"); this }

    // RGB (24-bit) colors
    public func rgb(r: Int64, g: Int64, b: Int64): Styled {
        _codes.add("38;2;${r};${g};${b}")
        this
    }

    public func bgRgb(r: Int64, g: Int64, b: Int64): Styled {
        _codes.add("48;2;${r};${g};${b}")
        this
    }

    // 256-color mode
    public func color256(code: Int64): Styled {
        _codes.add("38;5;${code}")
        this
    }

    public func bgColor256(code: Int64): Styled {
        _codes.add("48;5;${code}")
        this
    }

    public func toString(): String {
        if (_codes.size == 0) { return _text }
        var code = ""
        for (i in 0.._codes.size) {
            if (i > 0) { code += ";" }
            code += _codes[i]
        }
        "\u{1B}[${code}m${_text}\u{1B}[0m"
    }
}

public func styled(text: String): Styled {
    Styled(text)
}