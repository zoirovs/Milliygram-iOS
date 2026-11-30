import Foundation

/// O'zbek lotin → kirill (Android MilliyTranslit.toCyrillic bilan bir xil qoidalar).
enum MilliyTranslit {
    private static func isApostrophe(_ c: Character) -> Bool {
        return c == "'" || c == "ʻ" || c == "ʼ" || c == "‘" || c == "’" || c == "`"
    }

    private static func isLat(_ c: Character?) -> Bool {
        guard let c = c, c.isASCII, c.isLetter else {
            return false
        }
        return true
    }

    private static let map: [Character: String] = [
        "a": "а", "b": "б", "c": "с", "d": "д", "f": "ф", "g": "г", "h": "ҳ", "i": "и", "j": "ж",
        "k": "к", "l": "л", "m": "м", "n": "н", "o": "о", "p": "п", "q": "қ", "r": "р", "s": "с",
        "t": "т", "u": "у", "v": "в", "w": "в", "x": "х", "y": "й", "z": "з"
    ]

    static func toCyrillic(_ text: String) -> String {
        let chars = Array(text)
        var out = ""
        var i = 0
        while i < chars.count {
            let c = chars[i]
            let lc = Character(c.lowercased())
            let upper = c != lc
            let next: Character? = i + 1 < chars.count ? Character(chars[i + 1].lowercased()) : nil
            let prev: Character? = i > 0 ? chars[i - 1] : nil
            var piece: String?
            var skip = 0
            if (lc == "o" || lc == "g"), let n = next, isApostrophe(n) {
                piece = lc == "o" ? "ў" : "ғ"
                skip = 1
            } else if lc == "s" && next == "h" {
                piece = "ш"; skip = 1
            } else if lc == "c" && next == "h" {
                piece = "ч"; skip = 1
            } else if lc == "y", let n = next, n == "o" || n == "u" || n == "a" || n == "e" {
                if n == "o" && i + 2 < chars.count && isApostrophe(chars[i + 2]) {
                    piece = "й"
                } else {
                    piece = n == "o" ? "ё" : n == "u" ? "ю" : n == "a" ? "я" : "е"
                    skip = 1
                }
            } else if isApostrophe(c) {
                if isLat(prev) && isLat(chars.count > i + 1 ? chars[i + 1] : nil) {
                    out.append((prev?.isUppercase ?? false) ? "Ъ" : "ъ")
                } else {
                    out.append(c)
                }
                i += 1
                continue
            } else if isLat(c) {
                if lc == "e" {
                    piece = isLat(prev) ? "е" : "э"
                } else {
                    piece = map[lc]
                }
            }
            if let piece = piece {
                out += upper ? piece.uppercased() : piece
            } else {
                out.append(c)
            }
            i += 1 + skip
        }
        return out
    }
}
