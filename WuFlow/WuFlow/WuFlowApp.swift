//
//  WuFlowApp.swift
//  WuFlow
//
//  Created by Roberto Ramirez on 3/26/26.
//

import SwiftUI
import SwiftData

@main
struct WuFlowApp: App {
    @State private var showSplash = true
    @StateObject private var router = Router()
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var appLockService = AppLockService()
    let notificationDelegate: NotificationDelegate
    
    let container: AppContainer
    
    init() {
        
        let router = Router()
        
        _router = StateObject(wrappedValue: router)
        container = AppContainer(router: router)
        
        notificationDelegate = NotificationDelegate(actionHandler: container.notificationActionHandler)
        UNUserNotificationCenter.current().delegate = notificationDelegate
        NotificationManager.shared.registerNotificationCategories()
    }

    var body: some Scene {
        
        WindowGroup {
            ZStack {
                
                if showSplash {
                    SplashView()
                        .transition(.opacity)
                        .zIndex(2)
                } else if appLockService.isEnabled && appLockService.isLocked {
                    //App Lock view
                    AppLockAuthView()
                } else {
                    // Main application
                    RootTabView()
                }
            }
            .ignoresSafeArea()
            .animation(
                .easeInOut(duration: 0.5),
                value: showSplash
            )
            .animation(
                .easeInOut(duration: 0.3),
                value: appLockService.isLocked
            )
            .task {
                try? await Task.sleep(for: .seconds(1))
                showSplash = false
            }
            .preferredColorScheme(.light)
            .onOpenURL { url in
                router.handleDeepLink(url)
            }
            .environmentObject(router)
            .environment(container.healthKitSyncService)
            .environment(\.repository, container.repository)
            .environment(container.locationService)
            .environmentObject(appLockService)
        }
        .modelContainer(container.persistence.container)
        .onChange(of: scenePhase) { _, phase in
            
            switch phase {
            case .background:
                appLockService.lock()
            case .active:
                container.healthKitSyncService.sync()
                restoreState()
            case .inactive:
                break
            @unknown default:
                break
            }
        }
    }
    
    private func restoreState() {
        Task {
            if let session = await container.sessionManager.activePlaceSession() {
                await container.liveActivityManager.ensureLiveActivity(
                    for: session
                )
            }
        }
    }
}
