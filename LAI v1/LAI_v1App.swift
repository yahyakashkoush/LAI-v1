//
//  LAI_v1App.swift
//  LAI v1
//
//  Created by Yahya Emad on 02/06/2025.
//

import SwiftUI

@main
struct LAI_v1App: App {
    @State private var showSplash = true
    
    // Stored app settings
    @AppStorage("darkMode") private var darkMode = true
    
    // Create conversation manager as StateObject to ensure it's shared throughout the app
    @StateObject private var conversationManager = ConversationManager()
    @StateObject private var maintenanceService = ConversationMaintenanceService.shared
    
    init() {
        // Configure keyboard behavior for better user experience
        UIApplication.shared.isIdleTimerDisabled = false
        
        // Log diagnostic messages for app startup
        print("===== LAI AI Application Starting =====")
        
        // Initialize crash recovery service first
        let crashRecovery = CrashRecoveryService.shared
        
        // Check for previous crashes and perform recovery if needed
        if crashRecovery.checkForPreviousCrash() {
            print("Previous crash detected, performing recovery...")
            crashRecovery.performCrashRecovery()
        } else {
            // Perform preventive data sanitization
            crashRecovery.performDataSanitization()
        }
        
        print("API Keys valid: \(APIKeys.validateKeys())")
        print("Valid key count: \(APIKeys.validKeyCount())")
        
        // Initial setup for conversation storage
        let chatStorage = ChatStorage.shared
        chatStorage.loadConversations()
        print("Initial conversations loaded from storage: \(chatStorage.getAllConversationIDs().count)")
        
        // Perform maintenance check
        ConversationMaintenanceService.shared.performMaintenanceIfNeeded()
        
        // Save recovery data for crash detection
        crashRecovery.saveRecoveryData()
        
        // Run string safety tests in debug mode
        #if DEBUG
        StringSafetyHelper.runAllTests()
        #endif
    }
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                if showSplash {
                    // Splash screen
                    SplashView()
                        .onAppear {
                            // Load conversations
                            print("Loading conversations in splash screen")
                            conversationManager.loadAllConversations()
                            
                            // Create a new conversation if none exist
                            if conversationManager.conversations.isEmpty {
                                print("No conversations found, creating a new one")
                                conversationManager.createNewConversation()
                            }
                            
                            // Transition to main screen after two seconds
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                withAnimation(.easeInOut(duration: 0.5)) {
                                    showSplash = false
                                }
                            }
                        }
                } else {
                    // Main screen - using improved content view with all comprehensive fixes
                    ToastManager {
                        ImprovedContentView()
                            .transition(.opacity)
                    }
                }
            }
            // Apply shared environment to the entire app
            .environmentObject(conversationManager)
            .preferredColorScheme(darkMode ? .dark : .light)
            .onTapGesture {
                // Dismiss keyboard when tapping outside
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
        }
    }
}
