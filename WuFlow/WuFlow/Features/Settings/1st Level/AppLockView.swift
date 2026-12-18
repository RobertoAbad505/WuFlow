//
//  AppLockView.swift
//  WuFlow
//
//  Created by Roberto Ramirez on 12/17/26.
//

import SwiftUI

struct AppLockView: View {

    @EnvironmentObject private var appLockService: AppLockService
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("App lock")
                .font(.title2)
                .bold()
            Section {
                Toggle("Face ID enable", isOn: Binding(
                    get: {
                        appLockService.isEnabled
                    },
                    set: { newValue in
                        Task {
                            if newValue {
                                await appLockService.enable()
                            } else {
                                appLockService.disable()
                            }
                        }
                        
                    }
                ))
                Text("Require authentication to get access to this app.")
            }
            Spacer()
        }
        .padding()
    }
}

#Preview {
    AppLockView()
}
