import SwiftUI
import MapKit
import UIKit

struct GeofenceDesignView: View {
    let title: String
    @Binding var color: Color
    @Binding var map: GameMap?
    let overlays: [GameMap]

    private let shapes = ["Circle"]

    var body: some View {
        Form {
            Section("Shape") {
                Picker("Shape", selection: .constant("Circle")) {
                    ForEach(shapes, id: \.self) { s in
                        Text(s).tag(s)
                    }
                }
                .pickerStyle(.segmented)
            }
            Section("Color") {
                ColorPicker("Color", selection: $color)
            }
            Section("Coordinates") {
                NavigationLink {
                    SelectMapView(initial: map, overlays: overlays, tint: color) { picked in
                        map = picked
                    }
                } label: {
                    HStack {
                        Text("Pick Coordinates")
                        Spacer()
                        if let m = map {
                            Text(summary(m))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                if let current = map {
                    let radius = current.center.distance(to: current.perimeter)
                    let region = MKCoordinateRegion(center: current.center,
                                                    latitudinalMeters: radius * 4,
                                                    longitudinalMeters: radius * 4)
                    SnapshotPreview(region: region, center: current.center, radius: radius, tint: color)
                        .frame(height: 140)
                }
            }
        }
        .navigationTitle(title)
        .onAppear { AppLogger.log(.info, "GeofenceDesignView appear: \(title)") }
        .onDisappear { AppLogger.log(.info, "GeofenceDesignView disappear: \(title)") }
    }

    private func summary(_ map: GameMap) -> String {
        let radius = map.center.distance(to: map.perimeter)
        return String(format: "R %.0fm", radius)
    }
}

// MARK: - Snapshot Preview (local)

private struct SnapshotPreview: View {
    let region: MKCoordinateRegion
    let center: CLLocationCoordinate2D
    let radius: CLLocationDistance
    let tint: Color

    @State private var image: UIImage? = nil
    @State private var snapshotter: MKMapSnapshotter? = nil

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(.separator, lineWidth: 0.5))
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                ProgressView().padding()
            }
        }
        .task(id: snapshotID) {
            snapshotter?.cancel()
            let options = MKMapSnapshotter.Options()
            options.region = region
            options.size = CGSize(width: UIScreen.main.bounds.width - 32, height: 140)
            options.showsBuildings = true
            options.mapType = .standard
            let snap = MKMapSnapshotter(options: options)
            snapshotter = snap
            do {
                let result = try await snap.start()
                let composed = composeDesignSnapshotImage(result: result, center: center, radius: radius, tint: tint, size: options.size)
                await MainActor.run { self.image = composed }
            } catch {
                AppLogger.log(.warn, "Design snapshot cancelled or failed")
            }
        }
        .onDisappear { snapshotter?.cancel(); snapshotter = nil }
    }

    private var snapshotID: String {
        let lat = String(format: "%.6f", region.center.latitude)
        let lon = String(format: "%.6f", region.center.longitude)
        let r = String(format: "%.2f", radius)
        return "\(lat),\(lon),\(r)"
    }
}

private func composeDesignSnapshotImage(result: MKMapSnapshotter.Snapshot, center: CLLocationCoordinate2D, radius: CLLocationDistance, tint: Color, size: CGSize) -> UIImage? {
    let scale = UIScreen.main.scale
    UIGraphicsBeginImageContextWithOptions(size, true, scale)
    defer { UIGraphicsEndImageContext() }
    result.image.draw(at: .zero)
    let context = UIGraphicsGetCurrentContext()
    let centerPoint = result.point(for: center)
    let metersPerPoint = MKMetersPerMapPointAtLatitude(center.latitude)
    let radiusPoints = CGFloat(radius / metersPerPoint)
    context?.setLineWidth(2)
    context?.setStrokeColor(UIColor(tint).cgColor)
    context?.setFillColor(UIColor(tint.opacity(0.18)).cgColor)
    let rect = CGRect(x: centerPoint.x - radiusPoints, y: centerPoint.y - radiusPoints, width: radiusPoints * 2, height: radiusPoints * 2)
    context?.fillEllipse(in: rect)
    context?.strokeEllipse(in: rect)
    let composed = UIGraphicsGetImageFromCurrentImageContext()
    return composed
}


