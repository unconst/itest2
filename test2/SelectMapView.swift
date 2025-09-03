import SwiftUI
import MapKit
import CoreLocation

struct SelectMapView: View {
    @Environment(\.dismiss) private var dismiss

    @StateObject private var locationManager = LocationManager()
    @State private var mapPosition: MapCameraPosition = .automatic
    @State private var isSatellite: Bool = false

    @State private var centerCoordinate: CLLocationCoordinate2D?
    @State private var perimeterCoordinate: CLLocationCoordinate2D?
    @State private var isDrawing: Bool = false
    @State private var hasCenteredInitial: Bool = false

    let initial: GameMap?
    let overlays: [GameMap]
    let onPicked: (GameMap) -> Void
    let tint: Color

    init(initial: GameMap? = nil, overlays: [GameMap] = [], tint: Color = .blue, onPicked: @escaping (GameMap) -> Void) {
        self.initial = initial
        self.overlays = overlays
        self.tint = tint
        self.onPicked = onPicked
    }

    var body: some View {
        VStack(spacing: 0) {
            MapReader { proxy in
                Map(position: $mapPosition, interactionModes: .all, selection: .constant(nil)) {
                    // Existing overlays for context
                    ForEach(Array(overlays.enumerated()), id: \.offset) { pair in
                        let overlay = pair.element
                        let r = overlay.center.distance(to: overlay.perimeter)
                        MapCircle(center: overlay.center, radius: r)
                            .foregroundStyle(.gray.opacity(0.15))
                            .stroke(.gray, lineWidth: 1)
                    }

                    if let centerCoordinate {
                        Annotation("Center", coordinate: centerCoordinate) {
                            ZStack {
                                Circle().fill(tint).frame(width: 10, height: 10)
                            }
                        }
                    }
                    if let centerCoordinate, let perimeterCoordinate {
                        let radiusMeters = centerCoordinate.distance(to: perimeterCoordinate)
                        MapCircle(center: centerCoordinate, radius: radiusMeters)
                            .foregroundStyle(tint.opacity(0.2))
                            .stroke(tint, lineWidth: 2)
                    }
                }
                .mapStyle(isSatellite ? .imagery(elevation: .realistic) : .standard(elevation: .realistic))
                .onAppear {
                    AppLogger.log(.info, "SelectMapView appear")
                    if let initial {
                        centerCoordinate = initial.center
                        perimeterCoordinate = initial.perimeter
                        centerOn(initial.center)
                        hasCenteredInitial = true
                    } else if let firstOverlay = overlays.first {
                        centerOn(firstOverlay.center)
                        hasCenteredInitial = true
                    } else {
                        if isPreview {
                            // Stable center for previews
                            centerOn(CLLocationCoordinate2D(latitude: 37.3349, longitude: -122.0090))
                            hasCenteredInitial = true
                        } else {
                            if locationManager.authorizationStatus == .notDetermined {
                                locationManager.requestWhenInUseAuthorization()
                            } else if !hasCenteredInitial, let location = locationManager.currentLocation {
                                centerOn(location.coordinate)
                                hasCenteredInitial = true
                            }
                        }
                    }
                }
                .onDisappear {
                    AppLogger.log(.info, "SelectMapView disappear; stopUpdatingLocation")
                    locationManager.stopUpdatingLocation()
                }
                .onReceive(locationManager.$currentLocation) { location in
                    guard let location, !isPreview else { return }
                    if !hasCenteredInitial && initial == nil && centerCoordinate == nil && overlays.isEmpty {
                        centerOn(location.coordinate)
                        hasCenteredInitial = true
                    }
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .local)
                        .onEnded { value in
                            guard isDrawing else { return }
                            let dx = value.translation.width
                            let dy = value.translation.height
                            guard (dx * dx + dy * dy) < 100 else { return }
                            let point = value.location
                            if let coordinate = proxy.convert(point, from: .local) {
                                AppLogger.log(.debug, String(format: "Tap at lat=%.5f lon=%.5f", coordinate.latitude, coordinate.longitude))
                                handleTap(at: coordinate)
                            }
                        }
                )
            }
            .overlay(alignment: .bottom) {
                Text(instructionText)
                    .font(.footnote)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(.thinMaterial)
                    .clipShape(Capsule())
                    .padding(.bottom, 12)
            }
        }
        .navigationTitle("Select Map")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Back") { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    Button(isSatellite ? "Map" : "Sat") { isSatellite.toggle() }
                    if isDrawing {
                        Button("Cancel") {
                            isDrawing = false
                            centerCoordinate = nil
                            perimeterCoordinate = nil
                        }
                    } else {
                        Button("Draw Area") { isDrawing = true }
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let region = previewRegion(), let center = centerCoordinate ?? initial?.center, let perimeter = perimeterCoordinate ?? initial?.perimeter {
                let radius = center.distance(to: perimeter)
                SnapshotPreview(region: region, center: center, radius: radius, tint: tint)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(.thinMaterial)
            }
        }
    }

    private var instructionText: String {
        if !isDrawing {
            return "Tap 'Draw Area' to begin"
        } else if centerCoordinate == nil {
            return "Tap map to set center"
        } else if perimeterCoordinate == nil {
            return "Tap again to set perimeter"
        } else {
            return "Area selected"
        }
    }

    private func centerOn(_ coordinate: CLLocationCoordinate2D) {
        let region = MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01))
        mapPosition = .region(region)
    }

    private func handleTap(at coordinate: CLLocationCoordinate2D) {
        if centerCoordinate == nil {
            centerCoordinate = coordinate
        } else if perimeterCoordinate == nil {
            perimeterCoordinate = coordinate
            if let center = centerCoordinate, let perimeter = perimeterCoordinate {
                onPicked(GameMap(center: center, perimeter: perimeter))
                dismiss()
            }
        } else {
            // Reset for new selection if tapped again
            centerCoordinate = coordinate
            perimeterCoordinate = nil
        }
    }

    private var isPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    private func previewRegion() -> MKCoordinateRegion? {
        if let c = centerCoordinate, let p = perimeterCoordinate {
            let r = c.distance(to: p)
            return MKCoordinateRegion(center: c, latitudinalMeters: r * 4, longitudinalMeters: r * 4)
        } else if let m = initial {
            let r = m.center.distance(to: m.perimeter)
            return MKCoordinateRegion(center: m.center, latitudinalMeters: r * 4, longitudinalMeters: r * 4)
        }
        return nil
    }
}

// distance(to:) now provided in shared extension

#Preview {
    NavigationStack {
        SelectMapView(initial: nil, tint: .blue) { _ in }
    }
    .environmentObject(MPCManager())
}

// MARK: - Snapshot Preview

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
        .frame(height: 140)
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
                let composed = composeSnapshotImage(result: result, center: center, radius: radius, tint: tint, size: options.size)
                await MainActor.run { self.image = composed }
            } catch {
                AppLogger.log(.warn, "Snapshot cancelled or failed")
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

private func composeSnapshotImage(result: MKMapSnapshotter.Snapshot, center: CLLocationCoordinate2D, radius: CLLocationDistance, tint: Color, size: CGSize) -> UIImage? {
    let scale = UIScreen.main.scale
    UIGraphicsBeginImageContextWithOptions(size, true, scale)
    defer { UIGraphicsEndImageContext() }
    result.image.draw(at: .zero)
    let context = UIGraphicsGetCurrentContext()
    let centerPoint = result.point(for: center)
    // Use MKMapPoints for consistent scaling
    let centerMapPoint = MKMapPoint(center)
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


