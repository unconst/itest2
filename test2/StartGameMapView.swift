import SwiftUI
import MapKit
import CoreLocation
import Combine
import SwiftUI

struct StartGameMapView: View {
    let game: Game

    @State private var mapPosition: MapCameraPosition = .automatic
    @State private var isSatellite: Bool = false
    @StateObject private var locationManager = LocationManager()
    // Battle Royal shrinking state
    @State private var battleRoyalRadiusMeters: CLLocationDistance? = nil
    @State private var battleRoyalSpeedMetersPerSecond: Double = 0
    @State private var battleRoyalTimer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()
    // Player state
    @State private var playerState: PlayerState = .spawning
    // Spawn point inside selected spawn area
    @State private var spawnCoordinate: CLLocationCoordinate2D? = nil
    // HUD state
    @State private var elapsedSeconds: Int = 0
    @State private var lives: Int = 3
    @State private var outOfBoundsRemainingSeconds: Int? = nil

    private struct OverlayItem: Identifiable, Hashable {
        let title: String
        let area: GameMap
        var id: String {
            let c = area.center
            let p = area.perimeter
            return "\(title)-\(c.latitude),\(c.longitude)-\(p.latitude),\(p.longitude)"
        }
    }

    private var overlays: [OverlayItem] {
        switch game.details {
        case let .battleRoyal(_, _, _, map):
            return map.map { [OverlayItem(title: "Map", area: $0)] } ?? []
        case let .domination(_, _, _, map, redSpawn, blueSpawn, sites):
            var items: [OverlayItem] = []
            if let map { items.append(OverlayItem(title: "Map", area: map)) }
            if let redSpawn { items.append(OverlayItem(title: "Red Spawn", area: redSpawn)) }
            if let blueSpawn { items.append(OverlayItem(title: "Blue Spawn", area: blueSpawn)) }
            for (idx, maybeSite) in sites.enumerated() {
                if let site = maybeSite { items.append(OverlayItem(title: "Location \(idx + 1)", area: site)) }
            }
            return items
        }
    }

    var body: some View {
        Map(position: $mapPosition, selection: .constant(nil)) {
            UserAnnotation()
            if let item = overlays.first {
                Marker(item.title, coordinate: item.area.center)
                    .tint(.blue)
                let defaultRadius = item.area.center.distance(to: item.area.perimeter)
                let radius: CLLocationDistance = {
                    if case .battleRoyal = game.details {
                        return battleRoyalRadiusMeters ?? defaultRadius
                    }
                    return defaultRadius
                }()
                MapCircle(center: item.area.center, radius: radius)
                    .foregroundStyle(.blue.opacity(0.15))
                    .stroke(.blue, lineWidth: 2)
            }
            if playerState == .spawning, let spawnCoordinate {
                Marker("Spawn", coordinate: spawnCoordinate)
                    .tint(.green)
                // 8m bounding box around spawn
                let halfSide: Double = 8.0
                let bottomLeft = offsetCoordinate(from: spawnCoordinate, metersEast: -halfSide, metersNorth: -halfSide)
                let bottomRight = offsetCoordinate(from: spawnCoordinate, metersEast: halfSide, metersNorth: -halfSide)
                let topRight = offsetCoordinate(from: spawnCoordinate, metersEast: halfSide, metersNorth: halfSide)
                let topLeft = offsetCoordinate(from: spawnCoordinate, metersEast: -halfSide, metersNorth: halfSide)
                let rectCoords: [CLLocationCoordinate2D] = [bottomLeft, bottomRight, topRight, topLeft, bottomLeft]
                MapPolygon(coordinates: rectCoords)
                    .foregroundStyle(.green.opacity(0.12))
                    .stroke(.green, lineWidth: 2)
            }
        }
        .mapStyle(isSatellite ? .imagery(elevation: .realistic) : .standard(elevation: .realistic))
        .overlay(alignment: .top) {
            arrowView()
                .padding(.top, 8)
        }
        .onAppear {
            locationManager.requestWhenInUseAuthorization()
            centerInitialCamera()
            elapsedSeconds = 0
            // Initialize shrinking for Battle Royal
            if case let .battleRoyal(speed, _, _, map) = game.details, let map {
                battleRoyalSpeedMetersPerSecond = Double(speed)
                battleRoyalRadiusMeters = map.center.distance(to: map.perimeter)
                AppLogger.log(.info, "BattleRoyal start: speed=\(battleRoyalSpeedMetersPerSecond), radius=\(battleRoyalRadiusMeters ?? -1)")
            }
            // Compute initial spawn point using game-specific spawn area
            if let area = computeSpawnArea() ?? overlays.first?.area {
                spawnCoordinate = samplePointInside(circleCenter: area.center,
                                                    perimeter: area.perimeter)
                if let s = spawnCoordinate {
                    AppLogger.log(.info, String(format: "Spawn chosen: lat=%.5f lon=%.5f", s.latitude, s.longitude))
                }
            }
        }
        .onReceive(battleRoyalTimer) { _ in
            // Global tick for HUD
            elapsedSeconds += 1
            if playerState == .outOfBounds {
                if let remaining = outOfBoundsRemainingSeconds, remaining > 0 {
                    outOfBoundsRemainingSeconds = remaining - 1
                    if outOfBoundsRemainingSeconds == 0 {
                        AppLogger.log(.info, "OOB timeout -> consuming a life")
                        handleHit()
                        outOfBoundsRemainingSeconds = nil
                    }
                }
            }
        }
        .onReceive(battleRoyalTimer) { _ in
            guard case .battleRoyal = game.details else { return }
            guard let current = battleRoyalRadiusMeters, battleRoyalSpeedMetersPerSecond > 0 else { return }
            battleRoyalRadiusMeters = max(0, current - battleRoyalSpeedMetersPerSecond)
            AppLogger.log(.debug, "Tick: radius=\(battleRoyalRadiusMeters ?? -1)")
        }
        .onReceive(locationManager.$currentLocation) { location in
            guard let location else { return }
            // During spawning, ignore OOB entirely
            if playerState == .spawning {
                // Spawning proximity check
                if let spawnCoordinate {
                    let distance = location.coordinate.distance(to: spawnCoordinate)
                    AppLogger.log(.debug, String(format: "Spawn dist=%.2fm", distance))
                    if distance <= 8 { // meters
                        playerState = .alive
                        AppLogger.log(.info, "Player state -> Alive")
                    }
                }
                return
            }
            // Out-of-bounds check against active map circle (supports shrinking BR)
            if playerState != .dead, let circle = activeCircle() {
                let dMap = location.coordinate.distance(to: circle.center)
                let inside = dMap <= circle.radius
                if !inside {
                    if playerState != .outOfBounds {
                        playerState = .outOfBounds
                        outOfBoundsRemainingSeconds = 15
                        AppLogger.log(.info, String(format: "State -> OutOfBounds (d=%.1f r=%.1f)", dMap, circle.radius))
                    }
                    return
                } else if playerState == .outOfBounds {
                    // Back inside map
                    playerState = .alive
                    outOfBoundsRemainingSeconds = nil
                    AppLogger.log(.info, "State -> Alive (back inside)")
                }
            }
        }
        .navigationTitle("Map")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(isSatellite ? "Map" : "Sat") { isSatellite.toggle() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Hit") { handleHit() }
                    .disabled(playerState == .dead)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 6) {
                HStack(spacing: 16) {
                    Text("Time: \(elapsedTimeString)")
                    if let dist = spawnDistanceString {
                        Text("Dist: \(dist)")
                    }
                    if let oob = outOfBoundsRemainingSeconds, playerState == .outOfBounds {
                        Text("OOB: \(oob)s").bold()
                    }
                    Spacer()
                    Text("Lives: \(lives)")
                    Text(playerState.displayName).bold()
                }
                .font(.subheadline)
                .foregroundStyle(.white)
                .padding(.vertical, 8)
            }
            .padding(.horizontal)
            .background(playerStateColor)
        }
    }

    private func centerInitialCamera() {
        if let first = overlays.first?.area {
            let radius = first.center.distance(to: first.perimeter)
            let region = MKCoordinateRegion(center: first.center,
                                            latitudinalMeters: radius * 4,
                                            longitudinalMeters: radius * 4)
            mapPosition = .region(region)
        }
    }

    // Random point uniformly inside circle defined by center and perimeter
    private func samplePointInside(circleCenter: CLLocationCoordinate2D, perimeter: CLLocationCoordinate2D) -> CLLocationCoordinate2D {
        let radiusMeters = circleCenter.distance(to: perimeter)
        guard radiusMeters > 0 else { return circleCenter }
        // Polar sampling with sqrt for uniform area
        let u = Double.random(in: 0...1)
        let v = Double.random(in: 0...1)
        let r = sqrt(u) * radiusMeters
        let theta = 2 * Double.pi * v
        let dx = r * cos(theta)
        let dy = r * sin(theta)
        return offsetCoordinate(from: circleCenter, metersEast: dx, metersNorth: dy)
    }

    // Offset a coordinate by meter distances east/north
    private func offsetCoordinate(from origin: CLLocationCoordinate2D, metersEast: Double, metersNorth: Double) -> CLLocationCoordinate2D {
        let earthRadius = 6_378_137.0
        let dLat = metersNorth / earthRadius
        let dLon = metersEast / (earthRadius * cos(origin.latitude * .pi / 180))
        let newLat = origin.latitude + (dLat * 180 / .pi)
        let newLon = origin.longitude + (dLon * 180 / .pi)
        return CLLocationCoordinate2D(latitude: newLat, longitude: newLon)
    }
}

private extension StartGameMapView {
    var playerStateColor: Color {
        switch playerState {
        case .spawning: return .yellow
        case .alive: return .green
        case .outOfBounds: return .red
        case .dead: return .gray
        }
    }

    var elapsedTimeString: String {
        let m = elapsedSeconds / 60
        let s = elapsedSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    var spawnDistanceString: String? {
        guard playerState == .spawning, let spawnCoordinate,
              let location = locationManager.currentLocation else { return nil }
        let d = location.coordinate.distance(to: spawnCoordinate)
        if d >= 1000 {
            return String(format: "%.2f km", d / 1000)
        } else {
            return String(format: "%.0f m", d)
        }
    }

    func handleHit() {
        guard lives > 0 else { return }
        lives -= 1
        AppLogger.log(.info, "Player hit. Lives left=\(lives)")
        if lives == 0 {
            playerState = .dead
            AppLogger.log(.info, "Player state -> Dead")
        } else {
            // Prefer specific spawn area; fall back to first overlay area; if none, still go to Spawning
            let area = computeSpawnArea() ?? overlays.first?.area
            if let area {
                spawnCoordinate = samplePointInside(circleCenter: area.center, perimeter: area.perimeter)
            } else {
                spawnCoordinate = nil
            }
            playerState = .spawning
            outOfBoundsRemainingSeconds = nil
            AppLogger.log(.info, "Respawn -> Spawning (area available=\(area != nil))")
        }
    }

    func computeSpawnArea() -> GameMap? {
        switch game.details {
        case let .battleRoyal(_, _, _, map):
            return map
        case let .domination(_, _, _, map, redSpawn, blueSpawn, sites):
            // Without player/team context, prefer a spawn area if present
            if let redSpawn { return redSpawn }
            if let blueSpawn { return blueSpawn }
            if let map { return map }
            // Fallback to first site if any
            for s in sites { if let s { return s } }
            return nil
        }
    }

    // Active circle (center, radius) for out-of-bounds checks
    func activeCircle() -> (center: CLLocationCoordinate2D, radius: CLLocationDistance)? {
        guard let area = overlays.first?.area else { return nil }
        let defaultRadius = area.center.distance(to: area.perimeter)
        if case .battleRoyal = game.details {
            let r = battleRoyalRadiusMeters ?? defaultRadius
            return (area.center, r)
        }
        return (area.center, defaultRadius)
    }

    func arrowView() -> AnyView {
        guard let user = locationManager.currentLocation else { return AnyView(EmptyView()) }
        let target: CLLocationCoordinate2D? = {
            if playerState == .spawning { return spawnCoordinate }
            if playerState == .outOfBounds { return activeCircle()?.center }
            return nil
        }()
        guard let target else { return AnyView(EmptyView()) }
        let bearing = user.coordinate.bearing(to: target)
        return AnyView(
            HStack {
                Spacer()
                ZStack {
                    Capsule().fill(.thinMaterial)
                        .frame(width: 80, height: 44)
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.primary)
                        .rotationEffect(.degrees(bearing))
                }
                Spacer()
            }
        )
    }
}

#Preview {
    NavigationStack {
        StartGameMapView(game: Game(kind: .battleRoyal, details: .battleRoyal(speed: 5, spawnTime: 0, gameTimeMinutes: 0, map: nil)))
    }
    .environmentObject(MPCManager())
}


