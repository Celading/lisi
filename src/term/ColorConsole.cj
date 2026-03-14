package lisi.term

import std.collection.ArrayList

// -- Collect Class --
public class ColorConsole{
    public static func black(text: String): String { "\u{1B}[30m${text}\u{1B}[0m" }
    public static func red(text: String): String { "\u{1B}[31m${text}\u{1B}[0m" }
    public static func green(text: String): String { "\u{1B}[32m${text}\u{1B}[0m" }
    public static func yellow(text: String): String { "\u{1B}[33m${text}\u{1B}[0m" }
    public static func blue(text: String): String { "\u{1B}[34m${text}\u{1B}[0m" }
    public static func magenta(text: String): String { "\u{1B}[35m${text}\u{1B}[0m" }
    public static func cyan(text: String): String { "\u{1B}[36m${text}\u{1B}[0m" }
    public static func white(text: String): String { "\u{1B}[37m${text}\u{1B}[0m" }
    public static func brightBlack(text: String): String { "\u{1B}[90m${text}\u{1B}[0m" }
    public static func brightRed(text: String): String { "\u{1B}[91m${text}\u{1B}[0m" }
    public static func brightGreen(text: String): String { "\u{1B}[92m${text}\u{1B}[0m" }
    public static func brightYellow(text: String): String { "\u{1B}[93m${text}\u{1B}[0m" }
    public static func brightBlue(text: String): String { "\u{1B}[94m${text}\u{1B}[0m" }
    public static func brightMagenta(text: String): String { "\u{1B}[95m${text}\u{1B}[0m" }
    public static func brightCyan(text: String): String { "\u{1B}[96m${text}\u{1B}[0m" }
    public static func brightWhite(text: String): String { "\u{1B}[97m${text}\u{1B}[0m" }
    public static func bgBlack(text: String): String { "\u{1B}[40m${text}\u{1B}[0m" }
    public static func bgRed(text: String): String { "\u{1B}[41m${text}\u{1B}[0m" }
    public static func bgGreen(text: String): String { "\u{1B}[42m${text}\u{1B}[0m" }
    public static func bgYellow(text: String): String { "\u{1B}[43m${text}\u{1B}[0m" }
    public static func bgBlue(text: String): String { "\u{1B}[44m${text}\u{1B}[0m" }
    public static func bgMagenta(text: String): String { "\u{1B}[45m${text}\u{1B}[0m" }
    public static func bgCyan(text: String): String { "\u{1B}[46m${text}\u{1B}[0m" }
    public static func bgWhite(text: String): String { "\u{1B}[47m${text}\u{1B}[0m" }
    public static func bgBrightBlack(text: String): String { "\u{1B}[100m${text}\u{1B}[0m" }
    public static func bgBrightBlue(text: String): String { "\u{1B}[104m${text}\u{1B}[0m" }
    public static func bgBrightMagenta(text: String): String { "\u{1B}[105m${text}\u{1B}[0m" }
    public static func bgBrightCyan(text: String): String { "\u{1B}[106m${text}\u{1B}[0m" }
    public static func bgBrightWhite(text: String): String { "\u{1B}[107m${text}\u{1B}[0m" }
    public static func bold(text: String): String { "\u{1B}[1m${text}\u{1B}[0m" }
    public static func dim(text: String): String { "\u{1B}[2m${text}\u{1B}[0m" }
    public static func italic(text: String): String { "\u{1B}[3m${text}\u{1B}[0m" }
    public static func underline(text: String): String { "\u{1B}[4m${text}\u{1B}[0m" }
    public static func blink(text: String): String { "\u{1B}[5m${text}\u{1B}[0m" }
    public static func inverse(text: String): String { "\u{1B}[7m${text}\u{1B}[0m" }
    public static func hidden(text: String): String { "\u{1B}[8m${text}\u{1B}[0m" }
    public static func strikethrough(text: String): String { "\u{1B}[9m${text}\u{1B}[0m" }
    public static func rgb(text: String, r: Int64, g: Int64, b: Int64): String {
        "\u{1B}[38;2;${r};${g};${b}m${text}\u{1B}[0m"
    }
    public static func bgRgb(text: String, r: Int64, g: Int64, b: Int64): String {
        "\u{1B}[48;2;${r};${g};${b}m${text}\u{1B}[0m"
    }
    public static func color256(text: String, code: Int64): String {
        "\u{1B}[38;5;${code}m${text}\u{1B}[0m"
    }
    public static func bgColor256(text: String, code: Int64): String {
        "\u{1B}[48;5;${code}m${text}\u{1B}[0m"
    }
}