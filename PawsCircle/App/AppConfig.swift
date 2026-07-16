import Foundation

enum AppConfig {
    /// Associated domain for Universal Links. Must match PawsCircle.entitlements
    /// and the hosted apple-app-site-association file (see web/ and docs/SETUP.md).
    static let universalLinkHost = "pawscircle.seomax.com.au"

    static func inviteURL(code: String) -> URL {
        URL(string: "https://\(universalLinkHost)/join/\(code)")!
    }

    /// Apple's standard EULA — accepted for App Store apps without a custom EULA.
    static let eulaURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    /// Placeholder — replace with the real hosted policy before public launch.
    static let privacyPolicyURL = URL(string: "https://pawscircle.seomax.com.au/privacy")!
}
