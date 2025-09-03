import SwiftUI

struct CreateGameView: View {
    let gameType: String
    @EnvironmentObject private var builder: GameBuilder

    var body: some View {
        Form {
            Section("Settings") {
                if builder.kind == .battleRoyal {
                    TextField("Speed", text: $builder.speedText)
                        .keyboardType(.numberPad)
                }
                if builder.kind == .domination {
                    Picker("Locations", selection: Binding(get: {
                        Int(builder.locationsText) ?? 1
                    }, set: { newValue in
                        builder.locationsText = String(newValue)
                        resizeSites(to: newValue)
                        resizeColors(to: newValue)
                    })) {
                        ForEach(1..<6) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                }
                NavigationLink {
                    GeofenceDesignView(
                        title: "Map",
                        color: $builder.mapColor,
                        map: $builder.map,
                        overlays: overlaysExcluding(current: builder.map)
                    )
                } label: {
                    HStack {
                        Text("Map")
                        Spacer()
                        if let map = builder.map {
                            Text(mapSummary(map))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if builder.kind == .domination {
                    NavigationLink {
                        GeofenceDesignView(
                            title: "Red Spawn",
                            color: $builder.redSpawnColor,
                            map: $builder.redSpawn,
                            overlays: overlaysExcluding(current: builder.redSpawn)
                        )
                    } label: {
                        HStack {
                            Text("Red Spawn")
                            Spacer()
                            if let red = builder.redSpawn {
                                Text(mapSummary(red))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    NavigationLink {
                        GeofenceDesignView(
                            title: "Blue Spawn",
                            color: $builder.blueSpawnColor,
                            map: $builder.blueSpawn,
                            overlays: overlaysExcluding(current: builder.blueSpawn)
                        )
                    } label: {
                        HStack {
                            Text("Blue Spawn")
                            Spacer()
                            if let blue = builder.blueSpawn {
                                Text(mapSummary(blue))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    // Dynamic Domination Sites
                    let count = Int(builder.locationsText) ?? 0
                    if count > 0 {
                        ForEach(0..<count, id: \.self) { index in
                            NavigationLink {
                                GeofenceDesignView(
                                    title: "Location \(index + 1)",
                                    color: Binding(get: {
                                        if builder.dominationSiteColors.count > index {
                                            return builder.dominationSiteColors[index] ?? .blue
                                        }
                                        return .blue
                                    }, set: { newColor in
                                        if builder.dominationSiteColors.count <= index {
                                            builder.dominationSiteColors.append(contentsOf: Array(repeating: nil, count: index - builder.dominationSiteColors.count + 1))
                                        }
                                        builder.dominationSiteColors[index] = newColor
                                    }),
                                    map: Binding(get: {
                                        return index < builder.dominationSites.count ? builder.dominationSites[index] : nil
                                    }, set: { map in
                                        if builder.dominationSites.count <= index {
                                            builder.dominationSites.append(contentsOf: Array(repeating: nil, count: index - builder.dominationSites.count + 1))
                                        }
                                        builder.dominationSites[index] = map
                                    }),
                                    overlays: overlaysExcludingSite(at: index)
                                )
                            } label: {
                                HStack {
                                    Text("Location \(index + 1)")
                                    Spacer()
                                    if index < builder.dominationSites.count, let site = builder.dominationSites[index] {
                                        Text(mapSummary(site))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Section("Domination Timing") {
                if builder.kind == .domination {
                    TextField(
                        "Domination Game Time (min)",
                        text: Binding(
                            get: { String(builder.gameTimeMinutes) },
                            set: { builder.gameTimeMinutes = Int($0) ?? 0 }
                        )
                    )
                    .keyboardType(.numberPad)
                    TextField(
                        "Domination Spawn Time (s)",
                        text: Binding(
                            get: { String(builder.spawnTimeSeconds) },
                            set: { builder.spawnTimeSeconds = Int($0) ?? 0 }
                        )
                    )
                    .keyboardType(.numberPad)
                }
            }

            Section("Battle Royal Timing") {
                if builder.kind == .battleRoyal {
                    TextField(
                        "Battle Royal Game Time (min)",
                        text: Binding(
                            get: { String(builder.gameTimeMinutes) },
                            set: { builder.gameTimeMinutes = Int($0) ?? 0 }
                        )
                    )
                    .keyboardType(.numberPad)
                    TextField(
                        "Battle Royal Spawn Time (s)",
                        text: Binding(
                            get: { String(builder.spawnTimeSeconds) },
                            set: { builder.spawnTimeSeconds = Int($0) ?? 0 }
                        )
                    )
                    .keyboardType(.numberPad)
                }
            }
        }
        .navigationTitle("Create Game")
        .onAppear { AppLogger.log(.info, "CreateGameView appear") }
        .onDisappear { AppLogger.log(.info, "CreateGameView disappear") }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink("Lobby") {
                    if let game = builder.buildGame() {
                        LobbyView(game: game, isHost: true)
                    }
                }
                .disabled(!builder.canBuildGame)
            }
        }
        .onAppear {
            if builder.kind == nil {
                builder.kind = GameKind(rawValue: gameType)
            }
            // initialize locations to 1 for Domination if empty
            if builder.kind == .domination && Int(builder.locationsText) == nil {
                builder.locationsText = "1"
                resizeSites(to: 1)
                resizeColors(to: 1)
            }
            if builder.kind == .domination {
                let current = Int(builder.locationsText) ?? 0
                resizeSites(to: current)
                resizeColors(to: current)
            }
        }
        .onChange(of: builder.locationsText) { value in
            if builder.kind == .domination {
                let c = Int(value) ?? 0
                resizeSites(to: c)
                resizeColors(to: c)
            }
        }
    }
}

private extension CreateGameView {
    func mapSummary(_ map: GameMap) -> String {
        let radius = map.center.distance(to: map.perimeter)
        return String(format: "R %.0fm", radius)
    }

    func resizeSites(to newCount: Int) {
        if builder.dominationSites.count < newCount {
            builder.dominationSites.append(contentsOf: Array(repeating: nil, count: newCount - builder.dominationSites.count))
        } else if builder.dominationSites.count > newCount {
            builder.dominationSites = Array(builder.dominationSites.prefix(newCount))
        }
    }

    func resizeColors(to newCount: Int) {
        if builder.dominationSiteColors.count < newCount {
            builder.dominationSiteColors.append(contentsOf: Array(repeating: nil, count: newCount - builder.dominationSiteColors.count))
        } else if builder.dominationSiteColors.count > newCount {
            builder.dominationSiteColors = Array(builder.dominationSiteColors.prefix(newCount))
        }
    }

    func allCurrentMaps() -> [GameMap] {
        var maps: [GameMap] = []
        if let m = builder.map { maps.append(m) }
        if let r = builder.redSpawn { maps.append(r) }
        if let b = builder.blueSpawn { maps.append(b) }
        maps.append(contentsOf: builder.dominationSites.compactMap { $0 })
        return maps
    }

    func overlaysExcluding(current: GameMap?) -> [GameMap] {
        allCurrentMaps().filter { gm in
            guard let current else { return true }
            return gm != current
        }
    }

    func overlaysExcludingSite(at index: Int) -> [GameMap] {
        var maps = allCurrentMaps()
        if index < builder.dominationSites.count, let site = builder.dominationSites[index] {
            maps.removeAll { $0 == site }
        }
        return maps
    }
}

#Preview {
    NavigationStack {
        CreateGameView(gameType: "Battle Royal")
            .environmentObject(GameBuilder())
            .environmentObject(MPCManager())
    }
}



