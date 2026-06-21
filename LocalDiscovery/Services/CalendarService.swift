import Foundation
import EventKit
import EventKitUI
import SwiftUI
import UIKit

@MainActor
final class CalendarService: ObservableObject {
    private let store = EKEventStore()

    func requestAccess() async -> Bool {
        do {
            return try await store.requestWriteOnlyAccessToEvents()
        } catch {
            return false
        }
    }

    func buildEvent(from card: DisplayCard) -> EKEvent {
        let event = EKEvent(eventStore: store)
        event.title = card.title
        event.location = card.address
        event.notes = card.description + "\n\nSource: \(card.sourceUrl)"
        event.calendar = store.defaultCalendarForNewEvents

        if let startStr = card.startAt, let start = ISO8601DateFormatter().date(from: startStr) {
            event.startDate = start
            if let endStr = card.endAt, let end = ISO8601DateFormatter().date(from: endStr) {
                event.endDate = end
            } else {
                event.endDate = start.addingTimeInterval(3600)
            }
        } else {
            let now = Date()
            event.startDate = now
            event.endDate = now.addingTimeInterval(3600)
        }

        return event
    }

    func exportICS(for card: DisplayCard) -> URL? {
        let event = buildEvent(from: card)
        guard let data = event.calendarItemExternalIdentifier.data(using: .utf8) else { return nil }

        let ics = """
        BEGIN:VCALENDAR
        VERSION:2.0
        BEGIN:VEVENT
        SUMMARY:\(card.title)
        LOCATION:\(card.address)
        DESCRIPTION:\(card.description)
        END:VEVENT
        END:VCALENDAR
        """

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(card.id).ics")
        try? ics.data(using: .utf8)?.write(to: url)
        _ = data
        return url
    }
}

struct EventEditView: UIViewControllerRepresentable {
    let event: EKEvent
    let eventStore: EKEventStore
    var onComplete: (() -> Void)?

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let controller = EKEventEditViewController()
        controller.event = event
        controller.eventStore = eventStore
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: EKEventEditViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onComplete: onComplete)
    }

    class Coordinator: NSObject, EKEventEditViewDelegate {
        let onComplete: (() -> Void)?

        init(onComplete: (() -> Void)?) {
            self.onComplete = onComplete
        }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            controller.dismiss(animated: true)
            onComplete?()
        }
    }
}
