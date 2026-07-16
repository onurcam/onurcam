import FirebaseCore
import Foundation

enum FirebaseBootstrap {
    static func configureIfNeeded() {
        guard FirebaseApp.app() == nil else { return }
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            fatalError("""
            GoogleService-Info.plist is missing from the app bundle.
            Download it from the Firebase console and drop it into PawsCircle/Resources/.
            See docs/SETUP.md for the full steps.
            """)
        }
        FirebaseApp.configure()
    }
}
