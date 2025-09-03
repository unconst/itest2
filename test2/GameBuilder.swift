import Foundation
import CoreLocation
import SwiftUI

final class GameBuilder: ObservableObject {
    @Published var kind: GameKind? = nil {
        didSet {
            if oldValue != kind {
                // Clear all fields when switching game kind to avoid leaking context
                speedText = ""
                locationsText = ""
                spawnTimeSeconds = 0
                startTimeSeconds = 0
                gameTimeMinutes = 0
                map = nil
                redSpawn = nil
                blueSpawn = nil
                dominationSites = []
            }
        }
    }
    // Battle Royal
    @Published var speedText: String = ""
    // Domination
    @Published var locationsText: String = ""
    // Common
    @Published var spawnTimeSeconds: Int = 0
    @Published var startTimeSeconds: Int = 0
    @Published var gameTimeMinutes: Int = 0
    // Shared
    @Published var map: GameMap? = nil
    @Published var mapColor: Color = .blue
    // Domination spawns
    @Published var redSpawn: GameMap? = nil
    @Published var redSpawnColor: Color = .red
    @Published var blueSpawn: GameMap? = nil
    @Published var blueSpawnColor: Color = .blue
    // Domination sites (variable count)
    @Published var dominationSites: [GameMap?] = []
    @Published var dominationSiteColors: [Color?] = []

    // Lightweight validation with no side effects
    var canBuildGame: Bool {
        guard let kind else { return false }
        switch kind {
        case .battleRoyal:
            return Int(speedText) != nil
        case .domination:
            return Int(locationsText) != nil
        }
    }

    func buildGame() -> Game? {
        guard let kind else { return nil }
        switch kind {
        case .battleRoyal:
            guard let speed = Int(speedText) else { return nil }
            return Game(kind: .battleRoyal, details: .battleRoyal(speed: speed, spawnTime: spawnTimeSeconds, startTime: startTimeSeconds, gameTimeMinutes: gameTimeMinutes, map: map))
        case .domination:
            guard let locations = Int(locationsText) else { return nil }
            // Ensure sites array size matches locations count
            let count = max(0, locations)
            var sizedSites = dominationSites
            if sizedSites.count < count {
                sizedSites.append(contentsOf: Array(repeating: nil, count: count - sizedSites.count))
            } else if sizedSites.count > count {
                sizedSites = Array(sizedSites.prefix(count))
            }
            return Game(kind: .domination, details: .domination(locations: locations, spawnTime: spawnTimeSeconds, startTime: startTimeSeconds, gameTimeMinutes: gameTimeMinutes, map: map, redSpawn: redSpawn, blueSpawn: blueSpawn, sites: sizedSites))
        }
    }

    func reset() {
        kind = nil
        speedText = ""
        locationsText = ""
        spawnTimeSeconds = 0
        startTimeSeconds = 0
        gameTimeMinutes = 0
        map = nil
        mapColor = .blue
        redSpawn = nil
        redSpawnColor = .red
        blueSpawn = nil
        blueSpawnColor = .blue
        dominationSites = []
        dominationSiteColors = []
    }
}


