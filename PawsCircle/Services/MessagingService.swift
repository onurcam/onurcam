import FirebaseMessaging
import Foundation

/// Push notification scaffold for the v1.1 fast-follow.
///
/// v1 ships without push: this type links FirebaseMessaging so the dependency
/// and seam are in place, but it never requests notification permission or an
/// APNs token. v1.1 will: register for remote notifications, store the FCM
/// token on `users/{uid}`, and notify owners of new offers / helpers of approvals
/// via a Cloud Function.
final class MessagingService: PushRegistering {
    func bootstrap() {
        // Intentionally inert in v1. See docs/SETUP.md → "Push (v1.1)".
    }
}
