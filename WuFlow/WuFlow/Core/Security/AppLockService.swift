//
//  AppLockService.swift
//  WuFlow
//
//  Created by Roberto Ramirez on 12/17/26.
//

import Foundation
import Combine


@MainActor
final class AppLockService: ObservableObject {
    
    @Published private(set) var isEnabled: Bool
    @Published private(set) var isLocked: Bool
    
    private let authenticator: BiometricAuthenticator
    private let defaults: UserDefaults
    
    private let settingsKey = "appLockEnabled"
    
    init(
        authenticator: BiometricAuthenticator = .init(),
        userDefaults: UserDefaults = .standard
    ) {
        self.authenticator = authenticator
        self.defaults = userDefaults
        
        let enabled = defaults.bool(forKey: settingsKey)
        
        self.isEnabled = enabled
        self.isLocked = enabled
    }
    
    
    func enable() async -> Bool {
        do {
            let authenticated = try await authenticator.authenticate(
                reason: "Enable App Lock for WuFlow"
            )
            
            guard authenticated else {
                return false
            }
            
            defaults.set(true, forKey: settingsKey)
            
            isEnabled = true
            isLocked = false
            
            return true
        } catch let error {
            print("App Lock activation failed: \(error)")
            return false
        }
    }
    
    func disable() {
        defaults.set(false, forKey: settingsKey)
        isEnabled = false
        isLocked = false
    }
    
    // MARK: - Authentication
    func unlock() async -> Bool {
        do {
            let authenticated = try await authenticator.authenticate(
                reason: "Ünlock your WuFlow data"
            )
            
            if authenticated {
                isLocked = false
            }
            
            return authenticated
        } catch {
            print("Authentication failed: \(error)")
            return false
        }
    }
    
    func lock() {
        guard isEnabled else { return }
        isLocked = true
    }
    
}
