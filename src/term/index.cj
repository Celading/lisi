package lisi.term

public class ColorCursor{
    static func cursorUp(n: Int64): String { "\u{1B}[${n}A" }
    static func cursorDown(n: Int64): String { "\u{1B}[${n}B" }
    static func cursorForward(n: Int64): String { "\u{1B}[${n}C" }
    static func cursorBack(n: Int64): String { "\u{1B}[${n}D" }
    static func cursorPosition(row: Int64, col: Int64): String { "\u{1B}[${row};${col}H" }
    static func clearScreen(): String { "\u{1B}[2J" }
    static func clearLine(): String { "\u{1B}[2K" }
    static func saveCursor(): String { "\u{1B}[s" }
    static func restoreCursor(): String { "\u{1B}[u" }
    static func hideCursor(): String { "\u{1B}[?25l" }
    static func showCursor(): String { "\u{1B}[?25h" }
}