import Foundation

/// A date range the owner needs coverage for. Document: `dogs/{dogId}/carePeriods/{periodId}`.
struct CarePeriod: Codable, Identifiable, Equatable {
    var id: String
    /// e.g. "Overseas trip"
    var title: String?
    var startDate: Date
    var endDate: Date
    var createdAt: Date

    var displayTitle: String {
        if let title, !title.isEmpty { return title }
        return "Care period"
    }
}

enum OfferStatus: String, Codable {
    case offered
    case confirmed
    case declined
}

/// A helper's offer to cover a date range. Document: `dogs/{dogId}/offers/{offerId}`.
struct CareOffer: Codable, Identifiable, Equatable {
    var id: String
    var helperUid: String
    /// Optional link to a care period the offer answers.
    var periodId: String?
    var startDate: Date
    var endDate: Date
    var status: OfferStatus
    var createdAt: Date
}

/// A report about another member. Document: `reports/{reportId}` — write-only from clients.
struct Report: Codable, Identifiable, Equatable {
    var id: String
    var dogId: String
    var reporterUid: String
    var reportedUid: String
    var reason: String
    var createdAt: Date
}
