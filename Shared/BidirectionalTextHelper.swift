import Foundation

/// Detects whether user-typed text starts with a right-to-left script (Hebrew / Arabic)
/// so text fields, bubbles, and diary/thought cards automatically follow the text direction.
public enum BidirectionalTextHelper {
    public static func isRightToLeft(_ text: String) -> Bool {
        for scalar in text.unicodeScalars {
            let v = scalar.value
            // Hebrew block + presentation forms
            if (0x0590...0x05FF).contains(v) || (0xFB1D...0xFB4F).contains(v) {
                return true
            }
            // Arabic block + supplement + presentation forms
            if (0x0600...0x06FF).contains(v)
                || (0x0750...0x077F).contains(v)
                || (0x08A0...0x08FF).contains(v)
                || (0xFB50...0xFDFF).contains(v)
                || (0xFE70...0xFEFF).contains(v) {
                return true
            }
            // Strong LTR Latin / Greek / Cyrillic letters
            if (0x0041...0x005A).contains(v)
                || (0x0061...0x007A).contains(v)
                || (0x00C0...0x024F).contains(v)
                || (0x0370...0x03FF).contains(v)
                || (0x0400...0x04FF).contains(v) {
                return false
            }
        }
        return false
    }
}
