import Foundation
import Observation

/// One row on the home screen: a dog plus the viewer's role and the next gap.
struct DogListItem: Identifiable, Equatable {
    var id: String { dog.id }
    let dog: Dog
    let membership: Membership
    let nextGap: ClosedRange<Date>?
}

@MainActor
@Observable
final class HomeViewModel {

    private let env: AppEnvironment

    var items: [DogListItem] = []
    var isLoading = false
    var hasLoaded = false
    var errorMessage: String?

    init(env: AppEnvironment) {
        self.env = env
    }

    func load(uid: String) async {
        isLoading = items.isEmpty
        errorMessage = nil
        defer {
            isLoading = false
            hasLoaded = true
        }
        do {
            let refs = try await env.dogs.memberships(forUser: uid)
            var result: [DogListItem] = []
            // Blocked members lose read access under security rules — skip.
            for ref in refs where ref.membership.status != .blocked {
                guard let dog = try await env.dogs.fetchDog(id: ref.dogId) else { continue }
                let periods = try await env.periods.periods(dogId: ref.dogId)
                let offers = try await env.offers.offers(dogId: ref.dogId)
                let gap = CoverageCalculator.nextGap(periods: periods, offers: offers)
                result.append(DogListItem(dog: dog, membership: ref.membership, nextGap: gap))
            }
            items = result.sorted { $0.dog.createdAt < $1.dog.createdAt }
        } catch {
            errorMessage = "Couldn't load your circle. Pull to refresh to try again."
        }
    }
}
