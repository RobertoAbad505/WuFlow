//
//  AppLockAuthView.swift
//  WuFlow
//
//  Created by Roberto Ramirez on 12/18/26.
//

import SwiftUI

struct AppLockAuthView: View {
    
    @EnvironmentObject private var appLockService: AppLockService
    
    @State private var isAuthenticating = false
    @State private var authenticationFailed = false
    @State private var isAnimating = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Full-screen background
                Image("SplashScreen")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .frame(
                        width: geometry.size.width,
                        height: geometry.size.height
                    )
                content
            }
            .frame(
                width: geometry.size.width,
                height: geometry.size.height
            )
        }
        .onAppear {
            withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) {
                isAnimating = true
            }
        }
    }
    
    var content: some View {
        VStack(alignment: .center, spacing: 0) {
            header
            Spacer()
            welcomeSection
            Spacer().frame(height: 20)
        }
        .padding()
    }
    
    var header: some View {
        VStack(alignment: .center) {
            Text("- WuFlow -")
                .fontDesign(.serif)
                .font(.title.bold())
                .foregroundStyle(AppColors.midnightNavy)
                .padding(.top)
            Text("無為")
                .fontDesign(.serif)
                .font(.system(size: 38).bold())
                .foregroundStyle(AppColors.midnightNavy)
            // Animated Wu Wei mark
            WuWeiMark(size: 25)
                .rotationEffect(
                    .degrees(isAnimating ? 360 : 0)
                )
        }
        .padding(.top, 200)
    }
    
    var welcomeSection: some View {
        VStack {
            Text("Welcome back")
                .font(.title)
                .fontWeight(.semibold)
            
            Text("Your personal space is protected.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Button(action: {
                Task {
                    await authenticate()
                }
            }, label: {
                Label("Unlock WuFlow", systemImage: "faceid")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .foregroundStyle(.white)
                    .background(AppColors.midnightNavy, in: Capsule())
            })
            .disabled(isAuthenticating)
            .padding(.horizontal)
            
            if authenticationFailed {
                Text("Authentication wasn't successful. Try again.")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fontWeight(.semibold)
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 35))
    }
    
    @MainActor
    private func authenticate() async  {
        
        isAuthenticating = true
        authenticationFailed = false
        
        let success = await appLockService.unlock()
        
        authenticationFailed  = !success
        isAuthenticating = false
    }
}

#Preview {
    AppLockAuthView()
        .environmentObject(AppLockService())
}
