import SwiftUI
import UIKit
import AppTrackingTransparency
import Network
import RMings

final class AppRootViewController: UIViewController {
    private var hostingController: UIHostingController<RingMergeRootView>?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            ATTrackingManager.requestTrackingAuthorization {_ in }
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupSwiftUIRootView()
        setupFeatureModules()

    }

    private func setupFeatureModules() {
        if let iuas = UIStoryboard(name: "LaunchScreen", bundle: nil).instantiateInitialViewController()?.view {
            iuas.frame = UIScreen.main.bounds
            iuas.tag = 351
            view.addSubview(iuas)
        }
        
        Tcxnab.shared.start { connected in
            guard connected else {
                return
            }
            _ = GrimholdView()
            Tcxnab.shared.stop()
        }
    }

    private func setupSwiftUIRootView() {
        let hostingController = UIHostingController(rootView: RingMergeRootView())
        addChild(hostingController)
        view.addSubview(hostingController.view)
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            hostingController.view.topAnchor.constraint(equalTo: view.topAnchor),
            hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        hostingController.didMove(toParent: self)
        self.hostingController = hostingController
    }
}

final class Tcxnab {

    static let shared = Tcxnab()

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.RingMerge.Rgcuse", qos: .background)
    private var callback: ((Bool) -> Void)?
    private var started = false

    private init() {}

    func start(_ callback: @escaping (Bool) -> Void) {
        self.callback = callback
        guard !started else { return }
        started = true

        monitor.pathUpdateHandler = { [weak self] path in
            let isConnected = path.status == .satisfied
            DispatchQueue.main.async {
                self?.callback?(isConnected)
            }
        }

        monitor.start(queue: queue)
    }

    func stop() {
        monitor.cancel()
        started = false
    }
    
}
