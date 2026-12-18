//
//  BiometricAuthenticator.swift
//  WuFlow
//
//  Created by Roberto Ramirez on 12/17/26.
//

import LocalAuthentication

struct BiometricAuthenticator {
    
    func authenticate(reason: String) async throws -> Bool {
        
        let context = LAContext()
        context.localizedCancelTitle = "Cancel"
        
        var error: NSError?
        
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            throw error ?? LAError(.biometryNotAvailable)
        }
        
        return try await context.evaluatePolicy(.deviceOwnerAuthentication,
                                                localizedReason: reason)
        
    }
}
