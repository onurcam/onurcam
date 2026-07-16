import Foundation

enum DeepLink {
    /// Parses an invite Universal Link of the form
    /// `https://{host}/join/{code}` and returns the normalised code.
    static func inviteCode(from url: URL) -> String? {
        let parts = url.pathComponents.filter { $0 != "/" }
        guard parts.count >= 2,
              parts[parts.count - 2].lowercased() == "join",
              let raw = parts.last
        else { return nil }
        let code = InviteCode.normalise(raw)
        return code.isEmpty ? nil : code
    }
}
