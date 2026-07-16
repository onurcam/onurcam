import Foundation

enum InviteCode {
    /// Alphabet without lookalike characters (no 0/O, 1/I/L).
    private static let alphabet = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")

    /// A short human-shareable code, e.g. "K7MRPQ".
    static func generate(length: Int = 6) -> String {
        String((0..<length).compactMap { _ in alphabet.randomElement() })
    }

    /// Uppercases and strips whitespace so typed codes match generated ones.
    static func normalise(_ raw: String) -> String {
        raw.uppercased().filter { !$0.isWhitespace }
    }
}
