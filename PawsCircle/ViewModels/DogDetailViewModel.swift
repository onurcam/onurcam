import Foundation
import Observation

/// Single loader and action hub for a dog's detail: care notes, rota, circle,
/// periods and offers. Child views render from this state and call back into it.
@MainActor
@Observable
final class DogDetailViewModel {

    private let env: AppEnvironment

    private(set) var currentUser: UserProfile
    var dog: Dog
    var members: [Membership] = []
    var periods: [CarePeriod] = []
    var offers: [CareOffer] = []
    var isLoading = false
    var hasLoaded = false
    var errorMessage: String?
    /// Set when the viewer's membership was blocked or removed.
    var lostAccess = false

    init(env: AppEnvironment, currentUser: UserProfile, dog: Dog) {
        self.env = env
        self.currentUser = currentUser
        self.dog = dog
    }

    // MARK: - Derived state

    var isOwner: Bool { dog.ownerUid == currentUser.id }
    var myMembership: Membership? { members.first { $0.id == currentUser.id } }

    /// Members minus anyone the viewer chose to hide locally.
    var visibleMembers: [Membership] {
        members.filter { !currentUser.blockedUids.contains($0.id) }
    }

    var ownerMember: Membership? { visibleMembers.first { $0.role == .owner } }
    var pendingHelpers: [Membership] {
        visibleMembers.filter { $0.role == .helper && $0.status == .pending }
    }
    var approvedHelpers: [Membership] {
        visibleMembers.filter { $0.role == .helper && $0.status == .approved }
    }
    var blockedHelpers: [Membership] {
        visibleMembers.filter { $0.role == .helper && $0.status == .blocked }
    }

    /// Offers from members the viewer hasn't hidden, newest range first hidden away.
    var visibleOffers: [CareOffer] {
        offers.filter { !currentUser.blockedUids.contains($0.helperUid) }
    }

    var myOffers: [CareOffer] { offers.filter { $0.helperUid == currentUser.id } }

    func member(uid: String) -> Membership? {
        members.first { $0.id == uid }
    }

    func helperName(for offer: CareOffer) -> String {
        member(uid: offer.helperUid)?.displayName ?? "A helper"
    }

    // MARK: - Loading

    func load() async {
        isLoading = !hasLoaded
        errorMessage = nil
        defer {
            isLoading = false
            hasLoaded = true
        }
        do {
            if let fresh = try await env.dogs.fetchDog(id: dog.id) {
                dog = fresh
            }
            members = try await env.members.members(dogId: dog.id)
            periods = try await env.periods.periods(dogId: dog.id)
            offers = try await env.offers.offers(dogId: dog.id)
            if let mine = myMembership, mine.status == .blocked {
                lostAccess = true
            }
        } catch {
            // A permission error most likely means we were blocked or removed.
            errorMessage = "Couldn't load \(dog.name)'s circle. Pull to refresh to try again."
        }
    }

    // MARK: - Owner actions

    func approve(_ member: Membership) async {
        await setStatus(member, .approved)
    }

    func block(_ member: Membership) async {
        await setStatus(member, .blocked)
    }

    private func setStatus(_ member: Membership, _ status: MemberStatus) async {
        do {
            try await env.members.updateStatus(dogId: dog.id, memberUid: member.id, status: status)
            if let index = members.firstIndex(where: { $0.id == member.id }) {
                members[index].status = status
            }
        } catch {
            errorMessage = "Couldn't update \(member.displayName). \(error.localizedDescription)"
        }
    }

    func confirm(_ offer: CareOffer) async {
        await setOfferStatus(offer, .confirmed)
    }

    func decline(_ offer: CareOffer) async {
        await setOfferStatus(offer, .declined)
    }

    private func setOfferStatus(_ offer: CareOffer, _ status: OfferStatus) async {
        do {
            try await env.offers.updateOfferStatus(dogId: dog.id, offerId: offer.id, status: status)
            if let index = offers.firstIndex(where: { $0.id == offer.id }) {
                offers[index].status = status
            }
        } catch {
            errorMessage = "Couldn't update the offer. \(error.localizedDescription)"
        }
    }

    func savePeriod(id: String?, title: String, start: Date, end: Date) async -> Bool {
        let period = CarePeriod(
            id: id ?? UUID().uuidString,
            title: title.trimmingCharacters(in: .whitespaces).isEmpty ? nil : title.trimmingCharacters(in: .whitespaces),
            startDate: start,
            endDate: end,
            createdAt: periods.first(where: { $0.id == id })?.createdAt ?? .now
        )
        do {
            try await env.periods.savePeriod(dogId: dog.id, period: period)
            await load()
            return true
        } catch {
            errorMessage = "Couldn't save the care period. \(error.localizedDescription)"
            return false
        }
    }

    func deletePeriod(_ period: CarePeriod) async {
        do {
            try await env.periods.deletePeriod(dogId: dog.id, periodId: period.id)
            periods.removeAll { $0.id == period.id }
        } catch {
            errorMessage = "Couldn't delete the care period. \(error.localizedDescription)"
        }
    }

    func updateDog(_ updated: Dog) {
        dog = updated
    }

    // MARK: - Helper actions

    func submitOffer(start: Date, end: Date, periodId: String?) async -> Bool {
        let offer = CareOffer(
            id: UUID().uuidString,
            helperUid: currentUser.id,
            periodId: periodId,
            startDate: start,
            endDate: end,
            status: .offered,
            createdAt: .now
        )
        do {
            try await env.offers.saveOffer(dogId: dog.id, offer: offer)
            offers.append(offer)
            offers.sort { $0.startDate < $1.startDate }
            return true
        } catch {
            errorMessage = "Couldn't send your offer. \(error.localizedDescription)"
            return false
        }
    }

    func withdrawOffer(_ offer: CareOffer) async {
        do {
            try await env.offers.deleteOffer(dogId: dog.id, offerId: offer.id)
            offers.removeAll { $0.id == offer.id }
        } catch {
            errorMessage = "Couldn't withdraw the offer. \(error.localizedDescription)"
        }
    }

    // MARK: - Trust & safety

    func report(_ member: Membership, reason: String) async -> Bool {
        let report = Report(
            id: UUID().uuidString,
            dogId: dog.id,
            reporterUid: currentUser.id,
            reportedUid: member.id,
            reason: reason,
            createdAt: .now
        )
        do {
            try await env.reports.submitReport(report)
            return true
        } catch {
            errorMessage = "Couldn't send the report. \(error.localizedDescription)"
            return false
        }
    }

    /// Client-side block: hides the member (and their offers) for this viewer only.
    func hideLocally(_ member: Membership) async {
        guard !currentUser.blockedUids.contains(member.id) else { return }
        var updated = currentUser
        updated.blockedUids.append(member.id)
        do {
            try await env.users.saveUser(updated)
            currentUser = updated
        } catch {
            errorMessage = "Couldn't hide \(member.displayName). \(error.localizedDescription)"
        }
    }
}
