import SwiftUI
import UIKit

@main
struct IslandometerApp: App {
    @UIApplicationDelegateAdaptor(IslandometerAppDelegate.self) private var appDelegate
    @StateObject private var session = SpeedSession()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            SpeedometerView(session: session)
                .onChange(of: scenePhase) { _, phase in
                    session.updateScenePhase(phase)
                }
        }
    }
}

@MainActor
final class IslandometerAppDelegate: NSObject, UIApplicationDelegate {
    func applicationWillTerminate(_ application: UIApplication) {
        SpeedSession.current?.stop()
    }
}
