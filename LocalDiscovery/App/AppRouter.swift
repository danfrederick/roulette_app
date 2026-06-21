import SwiftUI

struct AppRouter: View {
    @EnvironmentObject private var deps: AppDependencies

    var body: some View {
        Group {
            switch deps.router {
            case .launch:
                LaunchView()
            case .onboarding:
                OnboardingView()
            case .discovery:
                DiscoveryView()
            case .saved:
                SavedView()
            case .profile:
                ProfileView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: deps.router)
    }
}
