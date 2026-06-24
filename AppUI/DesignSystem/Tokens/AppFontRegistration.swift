import CoreText
import Foundation

enum AppFontRegistration {
    private static let registration: Void = {
        let bundle = Bundle(for: BundleMarker.self)
        let fonts = [
            ("Inter-Regular", "otf"),
            ("Inter-Medium", "otf"),
            ("Inter-SemiBold", "otf"),
            ("Inter-Bold", "otf"),
            ("RobotoMono-Regular", "ttf")
        ]

        for (name, fileExtension) in fonts {
            guard let url = bundle.url(forResource: name, withExtension: fileExtension) else {
                assertionFailure("Missing font in AppUI bundle: \(name).\(fileExtension)")
                continue
            }

            var registrationError: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &registrationError),
               let error = registrationError?.takeRetainedValue() {
                // A host may already have registered the same font.
                if CFErrorGetCode(error) != CTFontManagerError.alreadyRegistered.rawValue {
                    assertionFailure("Failed to register font \(name): \(error)")
                }
            }
        }
    }()

    static func registerIfNeeded() {
        _ = registration
    }

    private final class BundleMarker {}
}
