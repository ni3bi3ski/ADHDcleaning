import Foundation

extension AvatarItem {
    /// Nazwa dla interfejsu. `name` zostaje stałym identyfikatorem używanym w logice awatara.
    var displayName: String {
        String(localized: String.LocalizationValue(name))
    }
}
