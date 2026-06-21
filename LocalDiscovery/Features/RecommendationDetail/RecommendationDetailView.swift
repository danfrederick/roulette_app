import SwiftUI
import MapKit
import EventKit

struct RecommendationDetailView: View {
    @EnvironmentObject private var deps: AppDependencies
    @Environment(\.dismiss) private var dismiss

    let card: DisplayCard
    let sessionId: String?

    @State private var showCalendar = false
    @State private var showReport = false
    @State private var shareURL: URL?
    @State private var isSaved = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    CachedAsyncImage(url: card.imageUrl.flatMap(URL.init(string:)), category: card.type)
                        .frame(height: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(card.typeBadge)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(AppColors.accent.opacity(0.15))
                                .foregroundStyle(AppColors.accent)
                                .clipShape(Capsule())

                            Text(card.priceLabel)
                                .font(.caption.weight(.medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Capsule())
                        }

                        Text(card.title)
                            .font(.title2.weight(.bold))

                        if let venue = card.venueName {
                            Text(venue)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Why this fits you")
                            .font(.headline)
                        Text(card.explanation.headline)
                            .foregroundStyle(AppColors.accent)
                        ForEach(card.explanation.reasons, id: \.self) { reason in
                            Label(reason, systemImage: "checkmark.circle.fill")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Divider()

                    Text(card.description)
                        .font(.body)

                    if let startAt = card.startAt {
                        detailRow(icon: "calendar", title: "When", value: formatDate(startAt, end: card.endAt, tz: card.timezone))
                    }

                    detailRow(icon: "mappin", title: "Address", value: card.address)
                    detailRow(icon: "location", title: "Distance", value: String(format: "%.1f mi", card.distanceMeters / 1609.34))

                    if !card.accessibility.isEmpty {
                        detailRow(icon: "figure.roll", title: "Accessibility", value: card.accessibility.joined(separator: ", "))
                    }

                    if let age = card.ageRestriction {
                        detailRow(icon: "person.fill", title: "Age", value: age)
                    }

                    Map(initialPosition: .region(MKCoordinateRegion(
                        center: CLLocationCoordinate2D(latitude: card.latitude, longitude: card.longitude),
                        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                    ))) {
                        Marker(card.title, coordinate: CLLocationCoordinate2D(latitude: card.latitude, longitude: card.longitude))
                    }
                    .frame(height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .allowsHitTesting(false)

                    VStack(spacing: 12) {
                        Button {
                            deps.mapsService.openDirections(to: card)
                            Task {
                                try? await deps.discoveryAPI.submitFeedback(sessionId: sessionId, itemId: card.id, action: .openedMaps, surface: "detail")
                            }
                            deps.analyticsService.track("maps_opened")
                        } label: {
                            Label("Open in Apple Maps", systemImage: "map")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(PrimaryButtonStyle())

                        Button {
                            Task { await addToCalendar() }
                        } label: {
                            Label("Add to Calendar", systemImage: "calendar.badge.plus")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        if let shareURL {
                            ShareLink(item: shareURL) {
                                Label("Share", systemImage: "square.and.arrow.up")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }

                        if let booking = card.bookingUrl, let url = URL(string: booking) {
                            Link(destination: url) {
                                Label("View on \(card.source)", systemImage: "link")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }
                    }

                    Text("Data from \(card.source). Last verified \(formatVerified(card.lastVerifiedAt)).")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button("Report incorrect info") {
                        showReport = true
                    }
                    .font(.caption)
                    .foregroundStyle(.red)
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await toggleSave() }
                    } label: {
                        Image(systemName: isSaved ? "heart.fill" : "heart")
                    }
                }
            }
            .sheet(isPresented: $showCalendar) {
                EventEditView(
                    event: deps.calendarService.buildEvent(from: card),
                    eventStore: EKEventStore()
                ) {
                    deps.analyticsService.track("calendar_saved")
                }
            }
            .alert("Report submitted", isPresented: $showReport) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Thanks for helping keep listings accurate.")
            }
            .task {
                deps.discoveryAPI.authTokenProvider = { deps.authService.authToken }
                if let response = try? await deps.discoveryAPI.createShareLink(itemId: card.id) {
                    shareURL = URL(string: response.url, relativeTo: AppConfig.shareBaseURL)
                }
            }
        }
    }

    private func detailRow(icon: String, title: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(AppColors.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline)
            }
        }
    }

    private func formatDate(_ start: String, end: String?, tz: String?) -> String {
        let formatter = ISO8601DateFormatter()
        guard let startDate = formatter.date(from: start) else { return start }
        let display = DateFormatter()
        display.dateStyle = .medium
        display.timeStyle = .short
        if let tz, let zone = TimeZone(identifier: tz) {
            display.timeZone = zone
        }
        var result = display.string(from: startDate)
        if let end, let endDate = formatter.date(from: end) {
            display.timeStyle = .short
            result += " – " + display.string(from: endDate)
        }
        return result
    }

    private func formatVerified(_ iso: String) -> String {
        let formatter = ISO8601DateFormatter()
        guard let date = formatter.date(from: iso) else { return iso }
        let display = RelativeDateTimeFormatter()
        return display.localizedString(for: date, relativeTo: Date())
    }

    private func addToCalendar() async {
        deps.analyticsService.track("calendar_started")
        let granted = await deps.calendarService.requestAccess()
        if granted {
            showCalendar = true
            try? await deps.discoveryAPI.submitFeedback(sessionId: sessionId, itemId: card.id, action: .addedToCalendar, surface: "detail")
        } else if let icsURL = deps.calendarService.exportICS(for: card) {
            shareURL = icsURL
        }
    }

    private func toggleSave() async {
        isSaved.toggle()
        try? await deps.discoveryAPI.submitFeedback(
            sessionId: sessionId,
            itemId: card.id,
            action: isSaved ? .saved : .liked,
            surface: "detail"
        )
    }
}
