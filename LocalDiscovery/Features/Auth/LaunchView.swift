import SwiftUI
import AuthenticationServices

struct LaunchView: View {
    @EnvironmentObject private var deps: AppDependencies
    @State private var showAuthError = false
    @State private var authErrorMessage = ""

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "dice.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(AppColors.accent)
                    .accessibilityHidden(true)

                Text("Local Discovery")
                    .font(.largeTitle.weight(.bold))

                Text("Three fresh, worthwhile nearby options that fit your interests, location, and mood.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Spacer()

            VStack(spacing: 12) {
                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in
                    let succeeded = deps.authService.handleSignInResult(result)
                    if succeeded {
                        deps.analyticsService.track("sign_in_apple")
                        deps.router = deps.hasCompletedOnboarding ? .discovery : .onboarding
                    } else if let message = deps.authService.lastErrorMessage {
                        authErrorMessage = message
                        showAuthError = true
                    }
                }
                .signInWithAppleButtonStyle(.black)
                .frame(height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                Button("Continue as Guest") {
                    deps.authService.continueAsGuest()
                    deps.analyticsService.track("sign_in_guest")
                    deps.router = deps.hasCompletedOnboarding ? .discovery : .onboarding
                }
                .buttonStyle(SecondaryButtonStyle())

                #if targetEnvironment(simulator)
                Text("Simulator tip: Settings → Apple Account, or use Guest for local testing.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                #endif
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
        .background(AppColors.background)
        .alert("Sign in with Apple", isPresented: $showAuthError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(authErrorMessage)
        }
    }
}
