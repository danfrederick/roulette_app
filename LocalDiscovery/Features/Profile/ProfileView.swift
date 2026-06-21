import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var deps: AppDependencies
    @State private var profile: UserProfile?
    @State private var showDeleteConfirm = false

    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    HStack {
                        Text("Name")
                        Spacer()
                        Text(deps.authService.displayName ?? "Explorer")
                            .foregroundStyle(.secondary)
                    }
                }

                if let profile {
                    Section("Interests") {
                        if profile.interests.isEmpty {
                            Text("None selected")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(profile.interests, id: \.self) { interest in
                                Text(interest.replacingOccurrences(of: "_", with: " ").capitalized)
                            }
                        }
                    }

                    Section("Preferences") {
                        HStack {
                            Text("Budget")
                            Spacer()
                            Text("Up to $\(Int(profile.budgetMax))")
                                .foregroundStyle(.secondary)
                        }
                        HStack {
                            Text("Radius")
                            Spacer()
                            Text("\(Int(profile.radiusMeters / 1609)) mi")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section {
                    Button("Edit preferences") {
                        deps.router = .onboarding
                    }

                    Button("Sign out", role: .destructive) {
                        deps.signOut()
                    }

                    Button("Delete account", role: .destructive) {
                        showDeleteConfirm = true
                    }
                }
            }
            .navigationTitle("Profile")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Back") { deps.router = .discovery }
                }
            }
            .confirmationDialog("Delete your account and data?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Delete account", role: .destructive) {
                    Task {
                        deps.discoveryAPI.authTokenProvider = { deps.authService.authToken }
                        try? await deps.discoveryAPI.deleteAccount()
                        try? await deps.authService.requestAccountDeletion()
                        deps.router = .launch
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .task { await loadProfile() }
        }
    }

    private func loadProfile() async {
        deps.discoveryAPI.authTokenProvider = { deps.authService.authToken }
        profile = try? await deps.discoveryAPI.fetchProfile()
    }
}
