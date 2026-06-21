import SwiftUI

struct SavedView: View {
    @EnvironmentObject private var deps: AppDependencies
    @State private var items: [DiscoveryItem] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                } else if let errorMessage {
                    EmptyStateView(title: "Couldn't load saves", message: errorMessage)
                } else if items.isEmpty {
                    EmptyStateView(
                        title: "No saved items yet",
                        message: "Tap the heart on any recommendation to save it for later.",
                        actionTitle: "Discover activities"
                    ) {
                        deps.router = .discovery
                    }
                } else {
                    List(items) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title)
                                .font(.headline)
                            Text(item.address)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .navigationTitle("Saved")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Back") { deps.router = .discovery }
                }
            }
            .task { await load() }
        }
    }

    private func load() async {
        isLoading = true
        deps.discoveryAPI.authTokenProvider = { deps.authService.authToken }
        do {
            items = try await deps.discoveryAPI.fetchSavedItems()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
