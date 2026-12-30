import Foundation

enum L10n {
    static func name(_ value: String) -> String {
        String(localized: String.LocalizationValue(value))
    }
}
