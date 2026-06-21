import SwiftUI

@main
struct LocalDiscoveryApp: App {
    @StateObject private var dependencies = AppDependencies()

    var body: some Scene {
        WindowGroup {
            AppRouter()
                .environmentObject(dependencies)
        }
    }
}
