import Foundation
import MultipeerConnectivity

final class MPCManager: NSObject, ObservableObject {
    @Published var nearbyHosts: [MCPeerID] = []
    @Published var connectedPeers: [MCPeerID] = []
    @Published var sessionState: MCSessionState = .notConnected
    @Published var isAdvertising: Bool = false
    @Published var isBrowsing: Bool = false
    @Published var discoveredInfoByPeer: [MCPeerID: [String: String]] = [:]
    @Published var currentGame: Game? = nil
    @Published var startSignalGameId: UUID? = nil

    private let serviceType = "t2-game"
    private let myPeerID = MCPeerID(displayName: UIDevice.current.name)
    private lazy var session: MCSession = {
        let s = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .required)
        s.delegate = self
        return s
    }()

    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?
    private var isPeeringMode: Bool = false
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    // Host
    func startHosting(gameId: UUID) {
        stopBrowsing()
        stopHosting()
        let info = ["gameId": gameId.uuidString]
        let adv = MCNearbyServiceAdvertiser(peer: myPeerID, discoveryInfo: info, serviceType: serviceType)
        adv.delegate = self
        advertiser = adv
        advertiser?.startAdvertisingPeer()
        DispatchQueue.main.async { self.isAdvertising = true }
        AppLogger.log(.info, "MPC startHosting(gameId: \(gameId)) serviceType=\(serviceType) as=\(self.myPeerID.displayName)")
    }

    func startHosting(game: Game) {
        stopBrowsing()
        stopHosting()
        let info: [String: String] = [
            "gameId": game.id.uuidString,
            "kind": game.kind.rawValue,
            "summary": summarize(game)
        ]
        let adv = MCNearbyServiceAdvertiser(peer: myPeerID, discoveryInfo: info, serviceType: serviceType)
        adv.delegate = self
        advertiser = adv
        advertiser?.startAdvertisingPeer()
        DispatchQueue.main.async { self.isAdvertising = true }
        AppLogger.log(.info, "MPC startHosting(game: \(game.kind.rawValue)) serviceType=\(serviceType) as=\(self.myPeerID.displayName)")
        DispatchQueue.main.async { self.currentGame = game }
    }

    func stopHosting() {
        advertiser?.stopAdvertisingPeer()
        advertiser = nil
        DispatchQueue.main.async { self.isAdvertising = false }
        AppLogger.log(.info, "MPC stopHosting()")
    }

    // Joiner
    func startBrowsing() {
        stopHosting()
        stopBrowsing()
        isPeeringMode = false
        let br = MCNearbyServiceBrowser(peer: myPeerID, serviceType: serviceType)
        br.delegate = self
        browser = br
        browser?.startBrowsingForPeers()
        DispatchQueue.main.async { self.isBrowsing = true }
        AppLogger.log(.info, "MPC startBrowsing() serviceType=\(serviceType) as=\(self.myPeerID.displayName)")
    }

    func stopBrowsing() {
        browser?.stopBrowsingForPeers()
        browser = nil
        nearbyHosts = []
        discoveredInfoByPeer = [:]
        DispatchQueue.main.async { self.isBrowsing = false }
        AppLogger.log(.info, "MPC stopBrowsing()")
    }

    func invite(_ host: MCPeerID) {
        guard let browser else { return }
        browser.invitePeer(host, to: session, withContext: nil, timeout: 10)
    }

    // MARK: Messaging
    enum Message: Codable {
        case gameDetails(Game)
        case startGame(UUID)
    }

    private func send(_ message: Message, reliably: Bool = true) {
        do {
            let data = try encoder.encode(message)
            guard !session.connectedPeers.isEmpty else { return }
            try session.send(data, toPeers: session.connectedPeers, with: reliably ? .reliable : .unreliable)
            AppLogger.log(.debug, "MPC send: \(messageSummary(message)) to=\(session.connectedPeers.count)")
        } catch {
            AppLogger.log(.error, "MPC send error: \(error.localizedDescription)")
        }
    }

    private func messageSummary(_ message: Message) -> String {
        switch message {
        case .gameDetails(let g):
            return "gameDetails(\(g.kind.rawValue))"
        case .startGame(let id):
            return "startGame(\(id))"
        }
    }
    
    func broadcastCurrentGameToPeers() {
        guard let game = currentGame else { return }
        send(.gameDetails(game))
    }

    func broadcastStart() {
        guard let id = currentGame?.id else { return }
        send(.startGame(id))
        DispatchQueue.main.async { self.startSignalGameId = id }
    }

    func leaveGame() {
        stopHosting()
        stopBrowsing()
        DispatchQueue.main.async {
            self.currentGame = nil
            self.startSignalGameId = nil
            self.connectedPeers = []
        }
    }

    // Peering (both advertise + browse)
    func startPeering() {
        stopHosting()
        stopBrowsing()
        isPeeringMode = true
        // Advertise with no special discovery info
        let adv = MCNearbyServiceAdvertiser(peer: myPeerID, discoveryInfo: nil, serviceType: serviceType)
        adv.delegate = self
        advertiser = adv
        advertiser?.startAdvertisingPeer()

        let br = MCNearbyServiceBrowser(peer: myPeerID, serviceType: serviceType)
        br.delegate = self
        browser = br
        browser?.startBrowsingForPeers()
        DispatchQueue.main.async { self.isAdvertising = true; self.isBrowsing = true }
        AppLogger.log(.info, "MPC startPeering() serviceType=\(serviceType) as=\(self.myPeerID.displayName)")
    }

    func stopPeering() {
        isPeeringMode = false
        stopHosting()
        stopBrowsing()
        AppLogger.log(.info, "MPC stopPeering()")
    }

    // MARK: Discovery helpers
    func summary(for peer: MCPeerID) -> String? {
        if let info = discoveredInfoByPeer[peer] {
            return info["summary"] ?? info["kind"]
        }
        return nil
    }
    
    private func summarize(_ game: Game) -> String {
        switch game.details {
        case let .battleRoyal(speed, _, startTime, gameTimeMinutes, _):
            return "Battle Royal • speed \(speed) • start \(startTime)s • \(gameTimeMinutes)m"
        case let .domination(locations, _, startTime, gameTimeMinutes, _, _, _, _):
            return "Domination • sites \(locations) • start \(startTime)s • \(gameTimeMinutes)m"
        }
    }
}

extension MPCManager: MCSessionDelegate {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            self.sessionState = state
            self.connectedPeers = session.connectedPeers
            if state == .connected {
                // When a peer connects to us, if we have a game, share it.
                self.broadcastCurrentGameToPeers()
            }
        }
    }

    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        do {
            let msg = try decoder.decode(Message.self, from: data)
            AppLogger.log(.debug, "MPC recv: \(messageSummary(msg)) from=\(peerID.displayName)")
            switch msg {
            case .gameDetails(let game):
                DispatchQueue.main.async { self.currentGame = game }
            case .startGame(let id):
                DispatchQueue.main.async { self.startSignalGameId = id }
            }
        } catch {
            AppLogger.log(.error, "MPC decode error: \(error.localizedDescription)")
        }
    }
    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

extension MPCManager: MCNearbyServiceAdvertiserDelegate {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        // Auto-accept for now. Later gate based on lobby capacity / PIN
        invitationHandler(true, session)
    }
}

extension MPCManager: MCNearbyServiceBrowserDelegate {
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        DispatchQueue.main.async {
            if !self.nearbyHosts.contains(peerID) {
                self.nearbyHosts.append(peerID)
            }
            if let info { self.discoveredInfoByPeer[peerID] = info }
            // Auto-invite in peering mode
            if self.isPeeringMode && !self.session.connectedPeers.contains(peerID) {
                browser.invitePeer(peerID, to: self.session, withContext: nil, timeout: 10)
            }
        }
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        DispatchQueue.main.async {
            self.nearbyHosts.removeAll { $0 == peerID }
            self.discoveredInfoByPeer.removeValue(forKey: peerID)
        }
    }
}


