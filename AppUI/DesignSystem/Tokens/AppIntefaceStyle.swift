import Foundation

enum AppInterfaceStyle {
    // A missing key opts into the system design. Older iOS always uses the legacy style.
    static let usesLiquidGlass: Bool = {
        guard #available(iOS 26.0, *) else { return false }
        let requiresCompatibility = Bundle.main.object(forInfoDictionaryKey: "UIDesignRequiresCompatibility") as? Bool ?? false
        return !requiresCompatibility
    }()
}
