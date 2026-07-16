import SwiftUI

@main
struct PawsCircleApp: App {
    private let env: AppEnvironment
    @State private var session: SessionViewModel

    init() {
        let env = AppEnvironment.live()
        self.env = env
        _session = State(initialValue: SessionViewModel(env: env))
        env.push.bootstrap()
    }

    var body: some Scene {
        WindowGroup {
            RootView(env: env, session: session)
                .task { await session.start() }
                .onOpenURL { session.handle(url: $0) }
                .tint(PawTheme.accent)
        }
    }
}
