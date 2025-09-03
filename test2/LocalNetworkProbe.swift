import Foundation
import Network
import UIKit

extension Notification.Name {
    static let localNetworkProbeEvent = Notification.Name("LocalNetworkProbeEvent")
}

final class LocalNetworkProbe {
    static let shared = LocalNetworkProbe()
    private var listener: NWListener?
    private var browser: NWBrowser?

    func start() {
        // 1) Advertise a Bonjour service matching NSBonjourServices
        do {
            let params = NWParameters.tcp
            let listener = try NWListener(using: params)
            listener.service = NWListener.Service(name: UIDevice.current.name, type: "_t2-game._tcp")
            listener.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    NotificationCenter.default.post(name: .localNetworkProbeEvent, object: "Bonjour listener ready (_t2-game._tcp)")
                case .failed(let error):
                    NotificationCenter.default.post(name: .localNetworkProbeEvent, object: "Listener failed: \(error.localizedDescription)")
                default:
                    break
                }
            }
            listener.newConnectionHandler = { conn in
                conn.stateUpdateHandler = { _ in }
                conn.start(queue: .main)
                NotificationCenter.default.post(name: .localNetworkProbeEvent, object: "Incoming local connection: \(conn.endpoint)")
            }
            listener.start(queue: .main)
            self.listener = listener
        } catch {
            NotificationCenter.default.post(name: .localNetworkProbeEvent, object: "Listener error: \(error.localizedDescription)")
        }

        // 2) Browse the same Bonjour type
        let descriptor = NWBrowser.Descriptor.bonjour(type: "_t2-game._tcp", domain: nil)
        let browser = NWBrowser(for: descriptor, using: NWParameters.tcp)
        browser.stateUpdateHandler = { state in
            switch state {
            case .ready:
                NotificationCenter.default.post(name: .localNetworkProbeEvent, object: "Bonjour browser ready (_t2-game._tcp)")
            case .failed(let error):
                NotificationCenter.default.post(name: .localNetworkProbeEvent, object: "Browser failed: \(error.localizedDescription)")
            default:
                break
            }
        }
        browser.browseResultsChangedHandler = { results, _ in
            NotificationCenter.default.post(name: .localNetworkProbeEvent, object: "Bonjour results: \(results.count)")
        }
        browser.start(queue: .main)
        self.browser = browser
    }

    func stop() {
        listener?.cancel(); listener = nil
        browser?.cancel(); browser = nil
        NotificationCenter.default.post(name: .localNetworkProbeEvent, object: "Bonjour probe stopped")
    }
}


