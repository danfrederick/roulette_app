import Foundation
import MapKit

struct MapsService {
    func openDirections(to card: DisplayCard) {
        let placemark = MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: card.latitude, longitude: card.longitude))
        let item = MKMapItem(placemark: placemark)
        item.name = card.venueName ?? card.title
        item.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking
        ])
    }

    func mapsURL(for card: DisplayCard) -> URL? {
        var components = URLComponents(string: "http://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "daddr", value: "\(card.latitude),\(card.longitude)"),
            URLQueryItem(name: "dirflg", value: "w")
        ]
        return components?.url
    }
}
