import Foundation

/// Composition root. Everything downstream of this type talks to protocols;
/// swap `live()` for `mock()` to run the whole app against in-memory data.
final class AppEnvironment {
    let auth: AuthServicing
    let users: UserRepository
    let dogs: DogRepository
    let members: MembershipRepository
    let periods: CarePeriodRepository
    let offers: OfferRepository
    let reports: ReportRepository
    let photos: PhotoStoring
    let push: PushRegistering

    init(
        auth: AuthServicing,
        users: UserRepository,
        dogs: DogRepository,
        members: MembershipRepository,
        periods: CarePeriodRepository,
        offers: OfferRepository,
        reports: ReportRepository,
        photos: PhotoStoring,
        push: PushRegistering
    ) {
        self.auth = auth
        self.users = users
        self.dogs = dogs
        self.members = members
        self.periods = periods
        self.offers = offers
        self.reports = reports
        self.photos = photos
        self.push = push
    }

    static func live() -> AppEnvironment {
        FirebaseBootstrap.configureIfNeeded()
        let firestore = FirestoreService()
        return AppEnvironment(
            auth: AuthService(),
            users: firestore,
            dogs: firestore,
            members: firestore,
            periods: firestore,
            offers: firestore,
            reports: firestore,
            photos: StorageService(),
            push: MessagingService()
        )
    }

    static func mock() -> AppEnvironment {
        let mock = MockServices()
        return AppEnvironment(
            auth: mock,
            users: mock,
            dogs: mock,
            members: mock,
            periods: mock,
            offers: mock,
            reports: mock,
            photos: mock,
            push: mock
        )
    }
}
