import SwiftUI
import PDFKit

struct ImprovedContentView: View {
    @EnvironmentObject var conversationManager: ConversationManager
    @AppStorage("darkMode") private var darkMode = true
    @AppStorage("dailyMessageCount") private var dailyMessageCount = 0
    @AppStorage("lastMessageDate") private var lastMessageDate = Date().timeIntervalSince1970
    @AppStorage("geminiPoints") private var geminiPoints = 100000
    @AppStorage("mistralPoints") private var mistralPoints = 100000
    @AppStorage("openRouterPoints") private var openRouterPoints = 100000
    @State private var selectedModel = AIModelType.gemini
    @State private var input = ""
    @State private var showSettings = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var showAttachmentError = false
    @State private var attachmentErrorMessage = ""
    @State private var showDeleteAlert = false
    @State private var selectedFileURL: URL?
    @State private var selectedImage: UIImage?
    @State private var isShowingDocumentPicker = false
    @State private var isLoadingResponse = false
    @State private var isReplyingToMessageID: UUID?
    @State private var showReplyBanner = false
    @State private var showConversationSidebar = false
    @State private var showDeleteConversationAlert = false
    @State private var conversationToDelete: Conversation?
    @State private var showClearAllAlert = false
    @State private var editingMessageId: UUID?
    @State private var editingText = ""
    @EnvironmentObject var toastModel: ToastModel
    @FocusState private var isTextFieldFocused: Bool
    @FocusState private var editFieldFocused: Bool
    
    // Performance and error handling
    @State private var lastLoadTime: Date = Date()
    @State private var isPerformingBulkOperation = false
    @State private var retryCount = 0
    private let maxRetries = 3
    
    private var remainingPoints: Int {
        switch selectedModel {
        case .gemini:
            return geminiPoints
        case .mistral:
            return mistralPoints
        case .openRouter:
            return openRouterPoints
        }
    }
    
    // MARK: - Enhanced Conversation Sidebar
    
    @State private var isLoadingConversations = false
    @State private var sidebarAppearAnimation = false
    
    private var conversationSidebarView: some View {
        VStack(spacing: 0) {
            // Enhanced Sidebar Header with gradient background
            VStack(spacing: 0) {
                // Header content
                VStack(spacing: 16) {
                    // Title section
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Conversations")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(AppColors.primaryText)
                            
                            Text("\(conversationManager.conversations.count) chats")
                                .font(.caption)
                                .foregroundColor(AppColors.secondaryText)
                        }
                        
                        Spacer()
                        
                        // Close button
                        Button(action: {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                showConversationSidebar = false
                            }
                        }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(AppColors.secondaryText)
                                .padding(8)
                                .background(AppColors.surfaceElevated)
                                .clipShape(Circle())
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    
                    // Action buttons row
                    HStack(spacing: 12) {
                        // Refresh button
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                isLoadingConversations = true
                            }
                            
                            conversationManager.loadAllConversations()
                            
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    isLoadingConversations = false
                                }
                                toastModel.show("Conversations refreshed", type: .success)
                            }
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 14, weight: .medium))
                                    .rotationEffect(.degrees(isLoadingConversations ? 360 : 0))
                                    .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: isLoadingConversations)
                                
                                Text("Refresh")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(AppColors.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(AppColors.primary.opacity(0.1))
                            .cornerRadius(16)
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        Spacer()
                        
                        // Clear all button
                        Button(action: {
                            showClearAllAlert = true
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "trash")
                                    .font(.system(size: 14, weight: .medium))
                                
                                Text("Clear")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.red)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(16)
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        // New conversation button
                        Button(action: {
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                                conversationManager.createNewConversation()
                                conversationManager.updateCurrentConversationModelType(selectedModel)
                                conversationManager.loadAllConversations()
                                
                                showConversationSidebar = false
                                toastModel.show("New conversation created", type: .success)
                            }
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "plus")
                                    .font(.system(size: 14, weight: .bold))
                                
                                Text("New")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(AppColors.primary)
                            .cornerRadius(16)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 16)
                
                // Elegant divider
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                AppColors.border.opacity(0),
                                AppColors.border,
                                AppColors.border.opacity(0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 1)
                    .padding(.horizontal, 20)
            }
            .background(
                LinearGradient(
                    colors: [
                        AppColors.surface,
                        AppColors.surfaceElevated
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            
            // Enhanced Conversations List
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 4) {
                    if isLoadingConversations {
                        // Loading state using ConversationLoadingView
                        VStack(spacing: 16) {
                            ConversationLoadingView()
                            
                            // Additional skeleton rows for better UX
                            ForEach(0..<3, id: \.self) { _ in
                                conversationLoadingRowView()
                            }
                        }
                        .transition(.opacity)
                    } else if conversationManager.conversations.isEmpty {
                        // Empty state with better design
                        VStack(spacing: 24) {
                            // Animated icon
                            ZStack {
                                Circle()
                                    .fill(AppColors.primary.opacity(0.1))
                                    .frame(width: 80, height: 80)
                                
                                Image(systemName: "bubble.left.and.bubble.right")
                                    .font(.system(size: 32, weight: .light))
                                    .foregroundColor(AppColors.primary)
                                    .scaleEffect(sidebarAppearAnimation ? 1.0 : 0.8)
                                    .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2), value: sidebarAppearAnimation)
                            }
                            
                            VStack(spacing: 12) {
                                Text("No conversations yet")
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundColor(AppColors.primaryText)
                                
                                Text("Start your first conversation with AI to see it appear here")
                                    .font(.body)
                                    .foregroundColor(AppColors.secondaryText)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(3)
                                    .padding(.horizontal, 20)
                                
                                // Call to action button
                                Button(action: {
                                    withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                                        conversationManager.createNewConversation()
                                        conversationManager.updateCurrentConversationModelType(selectedModel)
                                        showConversationSidebar = false
                                    }
                                }) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 16, weight: .medium))
                                        
                                        Text("Start Chatting")
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                    }
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 12)
                                    .background(AppColors.primary)
                                    .cornerRadius(20)
                                }
                                .buttonStyle(PlainButtonStyle())
                                .scaleEffect(sidebarAppearAnimation ? 1.0 : 0.9)
                                .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.4), value: sidebarAppearAnimation)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                        .padding(.horizontal, 20)
                    } else {
                        // Conversations list with staggered animation
                        ForEach(Array(conversationManager.conversations.enumerated()), id: \.element.id) { index, conversation in
                            conversationRowView(conversation: conversation)
                                .opacity(sidebarAppearAnimation ? 1.0 : 0.0)
                                .offset(x: sidebarAppearAnimation ? 0 : 50)
                                .animation(
                                    .spring(response: 0.6, dampingFraction: 0.8)
                                        .delay(Double(index) * 0.05),
                                    value: sidebarAppearAnimation
                                )
                        }
                        .onDelete(perform: deleteConversations)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
            }
            .refreshable {
                await refreshConversations()
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.surface)
        .overlay(
            // Subtle left border with gradient
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            AppColors.borderHighlight.opacity(0.3),
                            AppColors.border.opacity(0.6),
                            AppColors.borderHighlight.opacity(0.3)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 2),
            alignment: .leading
        )
        .onAppear {
            print("UI: Conversation sidebar appeared, loading conversations")
            conversationManager.loadAllConversations()
            
            withAnimation(.easeOut(duration: 0.3)) {
                sidebarAppearAnimation = true
            }
        }
        .onDisappear {
            print("UI: Conversation sidebar disappeared")
            sidebarAppearAnimation = false
        }
    }
    
    // Loading skeleton for conversation rows
    private func conversationLoadingRowView() -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    // Title skeleton
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppColors.surfaceElevated)
                        .frame(width: 120, height: 16)
                    
                    // Preview skeleton
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppColors.surfaceElevated)
                        .frame(width: 180, height: 12)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 6) {
                    // Timestamp skeleton
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppColors.surfaceElevated)
                        .frame(width: 60, height: 10)
                    
                    // Delete button skeleton
                    Circle()
                        .fill(AppColors.surfaceElevated)
                        .frame(width: 24, height: 24)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(AppColors.surface)
            .cornerRadius(12)
            
            Divider()
                .background(AppColors.borderSubtle)
        }
        .redacted(reason: .placeholder)
        .shimmering()
    }
    
    // Async refresh function
    private func refreshConversations() async {
        await MainActor.run {
            withAnimation(.easeInOut(duration: 0.3)) {
                isLoadingConversations = true
            }
        }
        
        // Simulate network delay for better UX
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        await MainActor.run {
            conversationManager.loadAllConversations()
            
            withAnimation(.easeInOut(duration: 0.3)) {
                isLoadingConversations = false
            }
        }
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                AppColors.background
                    .ignoresSafeArea()
                
                ZStack {
                    // Main chat view (always present)
                    VStack(spacing: 0) {
                        // Header
                        headerView
                        
                        // Messages area with proper keyboard handling
                        ScrollViewReader { scrollView in
                            ScrollView {
                                LazyVStack(spacing: 16) {
                                    // Welcome message for empty conversations
                                    if conversationManager.messages.isEmpty {
                                        VStack(spacing: 20) {
                                            Image(systemName: "message.circle")
                                                .font(.system(size: 60))
                                                .foregroundColor(AppColors.primary.opacity(0.7))
                                            
                                            VStack(spacing: 8) {
                                                Text("Start a new conversation")
                                                    .font(.title2)
                                                    .fontWeight(.semibold)
                                                    .foregroundColor(AppColors.primaryText)
                                                
                                                Text("Type a message below to begin chatting with AI")
                                                    .font(.body)
                                                    .foregroundColor(AppColors.secondaryText)
                                                    .multilineTextAlignment(.center)
                                                    .padding(.horizontal, 40)
                                            }
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.top, 40)
                                    }
                                    
                                    // Existing messages
                                    ForEach(conversationManager.messages) { message in
                                        ImprovedMessageView(message: message, onReply: handleReply, onEdit: startEditing)
                                            .id(message.id)
                                    }
                                    
                                    // Loading indicator using LoadingView component
                                    if isLoadingResponse {
                                        LoadingView()
                                            .padding()
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.top, 8)
                            }
                            .onChange(of: conversationManager.messages.count) { oldValue, newValue in
                                if newValue > oldValue {
                                    withAnimation(.easeOut(duration: 0.3)) {
                                        scrollView.scrollTo(conversationManager.messages.last?.id, anchor: .bottom)
                                    }
                                }
                            }
                        }
                        
                        // Input area fixed at bottom
                        VStack(spacing: 0) {
                            // Reply banner if needed
                            if showReplyBanner, let replyId = isReplyingToMessageID,
                               let replyToMessage = conversationManager.messages.first(where: { $0.id == replyId }) {
                                replyBannerView(for: replyToMessage)
                            }
                            
                            // Input section
                            inputView
                                .padding(.bottom, geometry.safeAreaInsets.bottom > 0 ? 0 : 8)
                        }
                        .background(AppColors.background)
                        .overlay(
                            // Floating + button for new conversation
                            VStack {
                                Spacer()
                                HStack {
                                    Spacer()
                                    Button(action: {
                                        withAnimation {
                                            DispatchQueue.main.async {
                                                conversationManager.createNewConversation()
                                                conversationManager.updateCurrentConversationModelType(selectedModel)
                                                conversationManager.loadAllConversations()
                                            }
                                        }
                                    }) {
                                        Image(systemName: "plus")
                                            .font(.system(size: 20, weight: .bold))
                                            .foregroundColor(.white)
                                            .frame(width: 50, height: 50)
                                            .background(
                                                Circle()
                                                    .fill(AppColors.primary)
                                                    .shadow(color: AppColors.shadowMedium, radius: 8, x: 0, y: 4)
                                            )
                                    }
                                    .buttonStyle(BorderlessButtonStyle())
                                    .padding(.trailing, 20)
                                    .padding(.bottom, 160)
                                }
                            }
                        )
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    
                    // Conversation sidebar overlay (positioned absolutely)
                    if showConversationSidebar {
                        HStack(spacing: 0) {
                            // Left spacer area (tappable to close)
                            Color.clear
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                        showConversationSidebar = false
                                    }
                                }
                            
                            // Sidebar content
                            conversationSidebarView
                                .frame(width: min(geometry.size.width * 0.9, 400))
                                .frame(maxHeight: .infinity)
                                .background(
                                    RoundedRectangle(cornerRadius: 20)
                                        .fill(AppColors.surface)
                                        .shadow(color: AppColors.shadowHeavy, radius: 20, x: -10, y: 0)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 20)
                                                .stroke(AppColors.borderHighlight.opacity(0.2), lineWidth: 1)
                                        )
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .transition(.asymmetric(
                                    insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .trailing).combined(with: .opacity)
                                ))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .zIndex(2)
                    }
                }
                
                // Overlays
                if showSettings {
                    settingsOverlay
                }
                
                // Edit Message Overlay - positioned at top level to cover all content
                if editingMessageId != nil {
                    editMessageOverlay
                        .zIndex(3000)
                }
            }
        }
        .alert(isPresented: $showDeleteAlert) {
            Alert(
                title: Text("Confirm"),
                message: Text("Are you sure you want to delete all messages?"),
                primaryButton: .destructive(Text("Delete")) {
                    clearMessages()
                },
                secondaryButton: .cancel()
            )
        }
        .alert(isPresented: $showDeleteConversationAlert) {
            Alert(
                title: Text("Delete Conversation"),
                message: Text("Are you sure you want to delete this conversation? This action cannot be undone."),
                primaryButton: .destructive(Text("Delete")) {
                    if let conversation = conversationToDelete {
                        performConversationDeletion(conversation)
                    }
                    conversationToDelete = nil
                },
                secondaryButton: .cancel {
                    conversationToDelete = nil
                }
            )
        }
        .alert(isPresented: $showClearAllAlert) {
            Alert(
                title: Text("Clear All Conversations"),
                message: Text("This will delete ALL conversations. This action cannot be undone."),
                primaryButton: .destructive(Text("Clear All")) {
                    clearAllConversations()
                },
                secondaryButton: .cancel()
            )
        }
        .sheet(isPresented: $isShowingDocumentPicker) {
            DocumentPicker(selectedFileURL: $selectedFileURL)
        }
        .onChange(of: selectedFileURL) { oldValue, newValue in
            if let fileURL = newValue {
                loadImageFromURL(fileURL)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("PrepareReplyNotification"))) { notification in
            if let messageID = notification.userInfo?["messageID"] as? UUID {
                handleReply(to: messageID)
            }
        }
        .onAppear {
            print("UI: ImprovedContentView appeared - initializing...")
            DispatchQueue.main.async {
                selectedModel = conversationManager.getConversationModelType(id: conversationManager.currentConversationId)
                conversationManager.loadAllConversations()
            }
        }
        .onChange(of: conversationManager.currentConversationId) { oldValue, newValue in
            selectedModel = conversationManager.getConversationModelType(id: newValue)
        }
    }
    
    // MARK: - UI Components
    
    private var headerView: some View {
        VStack(spacing: 12) {
            // Main header row with enhanced design
            HStack(spacing: 16) {
                // Settings button with better styling
                Button(action: {
                    HapticManager.impact(.light)
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { 
                        showSettings.toggle() 
                    }
                }) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(AppColors.primaryText)
                        .padding(10)
                        .background(AppColors.surfaceElevated)
                        .clipShape(Circle())
                }
                .buttonStyle(BorderlessButtonStyle())
                
                Spacer()
                
                // Enhanced app branding
                VStack(spacing: 6) {
                    HStack(spacing: 4) {
                        Text("LAI")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [AppColors.primary, AppColors.brandAccent],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                        
                        // AI indicator
                      
                    }
                    
                    // Status dots with animation
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { index in
                            Circle()
                                .fill(index == 1 ? AppColors.primary : AppColors.primary.opacity(0.3))
                                .frame(width: 5, height: 5)
                                .scaleEffect(index == 1 ? 1.2 : 1.0)
                                .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true).delay(Double(index) * 0.2), value: true)
                        }
                    }
                }
                
                Spacer()
                
                // Enhanced conversation button
                Button(action: {
                    print("UI: Conversation button tapped, current state: \(showConversationSidebar)")
                    HapticManager.impact(.medium)
                    conversationManager.loadAllConversations()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        showConversationSidebar.toggle()
                    }
                    print("UI: Conversation sidebar toggled to: \(showConversationSidebar)")
                }) {
                    ZStack {
                        Circle()
                            .fill(showConversationSidebar ? AppColors.primary : AppColors.surfaceElevated)
                            .frame(width: 44, height: 44)
                        
                        Image(systemName: showConversationSidebar ? "xmark" : "bubble.left.and.bubble.right")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(showConversationSidebar ? .white : AppColors.primaryText)
                        
                        // Notification badge if there are conversations
                        if !conversationManager.conversations.isEmpty && !showConversationSidebar {
                            Circle()
                                .fill(AppColors.primary)
                                .frame(width: 12, height: 12)
                                .overlay(
                                    Text("\(min(conversationManager.conversations.count, 9))")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundColor(.white)
                                )
                                .offset(x: 15, y: -15)
                        }
                    }
                }
                .buttonStyle(BorderlessButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            
            // Enhanced points display - centered
            HStack {
                Spacer()
                
                // Centered points and API type display
                HStack(spacing: 12) {
                    // API type indicator
                    HStack(spacing: 6) {
                        Circle()
                            .fill(AppColors.primary)
                            .frame(width: 8, height: 8)
                        
                        Text(selectedModel.rawValue.capitalized)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(AppColors.primaryText)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(AppColors.primary.opacity(0.1))
                            .overlay(
                                Capsule()
                                    .stroke(AppColors.primary.opacity(0.3), lineWidth: 1)
                            )
                    )
                    
                    // Points display
                    HStack(spacing: 6) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(remainingPoints > 50 ? AppColors.success : AppColors.warning)
                        
                        Text("\(remainingPoints)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(AppColors.primaryText)
                        
                        Text("")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(AppColors.secondaryText)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(AppColors.surfaceElevated)
                            .overlay(
                                Capsule()
                                    .stroke(remainingPoints > 50 ? AppColors.success.opacity(0.3) : AppColors.warning.opacity(0.3), lineWidth: 1)
                            )
                    )
                }
                
                Spacer()
            }
            .padding(.horizontal, 20)
            
            // Elegant divider
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            AppColors.border.opacity(0),
                            AppColors.border,
                            AppColors.border.opacity(0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
                .padding(.horizontal, 20)
        }
        .background(
            LinearGradient(
                colors: [AppColors.background, AppColors.secondaryBackground],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .padding(.bottom, 8)
    }
    
    private func replyBannerView(for message: Message) -> some View {
        HStack(spacing: 8) {
            Rectangle()
                .frame(width: 3, height: 20)
                .foregroundColor(AppColors.primary)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Replying to:")
                    .font(.caption2)
                    .foregroundColor(AppColors.secondaryText)
                
                Text(message.text.prefix(50) + (message.text.count > 50 ? "..." : ""))
                    .font(.caption)
                    .foregroundColor(AppColors.primaryText)
                    .lineLimit(1)
            }
            
            Spacer()
            
            Button(action: {
                withAnimation {
                    isReplyingToMessageID = nil
                    showReplyBanner = false
                }
            }) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(AppColors.secondaryText)
                    .font(.system(size: 16))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(AppColors.surface.opacity(0.8))
        .cornerRadius(8)
        .padding(.horizontal, 12)
    }
    
    private var inputView: some View {
        VStack(spacing: 8) {
            // Show selected image preview
            if let selectedImage = selectedImage {
                HStack {
                    Image(uiImage: selectedImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(height: 60)
                        .cornerRadius(8)
                    
                    Spacer()
                    
                    Button(action: {
                        self.selectedImage = nil
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            
            HStack(spacing: 12) {
                // Attachment button
                Button(action: {
                    isShowingDocumentPicker = true
                }) {
                    Image(systemName: "paperclip")
                        .foregroundColor(AppColors.primaryText)
                        .font(.system(size: 20))
                }
                .buttonStyle(BorderlessButtonStyle())
                
                // Text input
                TextField("Type a message...", text: $input, axis: .vertical)
                    .focused($isTextFieldFocused)
                    .textFieldStyle(PlainTextFieldStyle())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(AppColors.inputBackground)
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(isTextFieldFocused ? AppColors.primary : AppColors.inputBorder, lineWidth: 1)
                    )
                    .lineLimit(1...4)
                
                // Send button
                Button(action: sendMessage) {
                    Image(systemName: isLoadingResponse ? "stop.circle" : "arrow.up.circle.fill")
                        .foregroundColor(canSendMessage() ? AppColors.primary : AppColors.primaryText.opacity(0.3))
                        .font(.system(size: 28))
                }
                .buttonStyle(BorderlessButtonStyle())
                .disabled(!canSendMessage() && !isLoadingResponse)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
    
    private var settingsOverlay: some View {
        ZStack {
            Color.black.opacity(0.5)
                .edgesIgnoringSafeArea(.all)
                .onTapGesture {
                    withAnimation { showSettings = false }
                }
            
            VStack(spacing: 20) {
                Text("Settings")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(AppColors.primaryText)
                
                VStack(spacing: 16) {
                    // Model Selection
                    VStack(alignment: .leading, spacing: 8) {
                        Text("AI Model")
                            .font(.headline)
                            .foregroundColor(AppColors.primaryText)
                        
                        HStack(spacing: 12) {
                            ForEach(AIModelType.allCases, id: \.self) { model in
                                Button(action: {
                                    selectedModel = model
                                    conversationManager.updateCurrentConversationModelType(model)
                                }) {
                                    Text(model.rawValue)
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(selectedModel == model ? .white : AppColors.primaryText)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedModel == model ? AppColors.primary : AppColors.surface)
                                        .cornerRadius(8)
                                }
                                .buttonStyle(BorderlessButtonStyle())
                            }
                        }
                    }
                    
                    Divider()
                    
                    // Theme Toggle
                    HStack {
                        Text("Dark Mode")
                            .font(.headline)
                            .foregroundColor(AppColors.primaryText)
                        
                        Spacer()
                        
                        Toggle("", isOn: $darkMode)
                            .labelsHidden()
                    }
                }
                .padding(20)
                .background(AppColors.surface)
                .cornerRadius(16)
                .shadow(color: AppColors.shadowMedium, radius: 10, x: 0, y: 5)
                
                Button("Close") {
                    withAnimation { showSettings = false }
                }
                .foregroundColor(.white)
                .padding()
                .frame(maxWidth: .infinity)
                .background(AppColors.primary)
                .cornerRadius(12)
            }
            .padding(30)
        }
    }
    
    // MARK: - Edit Message Overlay
    
    private var editMessageOverlay: some View {
        ZStack {
            // Full screen overlay background
            Color.black.opacity(0.7)
                .ignoresSafeArea(.all)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onTapGesture {
                    cancelEditing()
                }
            
            VStack(spacing: 16) {
                Text("Edit Message")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.primaryText)
        
                VStack(spacing: 8) {
                    TextEditor(text: $editingText)
                        .focused($editFieldFocused)
                        .padding(12)
                        .frame(minHeight: 80, maxHeight: 150)
                        .background(AppColors.inputBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(editFieldFocused ? AppColors.primary : AppColors.inputBorder, lineWidth: 1)
                        )
                        .cornerRadius(12)
                        .foregroundColor(AppColors.primaryText)
                        .font(.body)
                        .scrollContentBackground(.hidden)
                    
                    HStack(spacing: 12) {
                        Text("\(editingText.count) characters")
                            .font(.caption2)
                            .foregroundColor(AppColors.secondaryText)
                    
                        Spacer()
                    
                        if editingText.trimmingCharacters(in: .whitespacesAndNewlines).count > 1000 {
                            Text("Text is long")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                    }
                }
                
                HStack(spacing: 12) {
                    Button("Cancel") {
                        cancelEditing()
                    }
                    .foregroundColor(AppColors.primaryText)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity)
                    .background(AppColors.buttonSecondary)
                    .cornerRadius(8)
                
                    Button("Save") {
                        saveEditedMessage()
                    }
                    .foregroundColor(.white)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity)
                    .background(
                        isValidEdit ? AppColors.primary : Color.gray
                    )
                    .cornerRadius(8)
                    .disabled(!isValidEdit)
                }
            }
            .padding(24)
            .frame(maxWidth: min(UIScreen.main.bounds.width * 0.9, 400))
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(AppColors.surface)
                    .shadow(color: AppColors.shadowMedium, radius: 20, x: 0, y: 10)
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .transition(.asymmetric(
            insertion: .opacity.combined(with: .scale(scale: 0.9)),
            removal: .opacity.combined(with: .scale(scale: 0.9))
        ))
        .onAppear {
            editFieldFocused = true
        }
    }
    
    // MARK: - Computed Properties for Edit
    
    private var isValidEdit: Bool {
        let trimmed = editingText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let messageId = editingMessageId,
              let originalMessage = conversationManager.messages.first(where: { $0.id == messageId }) else {
            return false
        }
        return !trimmed.isEmpty && trimmed != originalMessage.text
    }
    
    // MARK: - Private Functions
    
    private func conversationRowView(conversation: Conversation) -> some View {
        let isSelected = conversation.id == conversationManager.currentConversationId
        
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 16) {
                // Main content area - tappable to load conversation
                HStack(spacing: 16) {
                    // Conversation icon with status indicator
                    ZStack {
                        Circle()
                            .fill(isSelected ? AppColors.primary.opacity(0.2) : AppColors.surfaceElevated)
                            .frame(width: 44, height: 44)
                        
                        Image(systemName: isSelected ? "bubble.left.and.bubble.right.fill" : "bubble.left.and.bubble.right")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(isSelected ? AppColors.primary : AppColors.secondaryText)
                        
                        // Active indicator
                        if isSelected {
                            Circle()
                                .fill(AppColors.primary)
                                .frame(width: 8, height: 8)
                                .offset(x: 16, y: -16)
                        }
                    }
                    
                    // Content section
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(conversation.title)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(AppColors.primaryText)
                                .lineLimit(1)
                            
                            Spacer()
                            
                            Text(conversationManager.formatConversationTimestamp(id: conversation.id))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(AppColors.tertiaryText)
                        }
                        
                        Text(conversationManager.getConversationPreview(id: conversation.id))
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(AppColors.secondaryText)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    print("UI: Row tapped for conversation \(conversation.id)")
                    print("UI: Current conversation ID: \(conversationManager.currentConversationId)")
                    print("UI: showConversationSidebar: \(showConversationSidebar)")
                    
                    // Add haptic feedback for better UX
                    HapticManager.selection()
                    
                    // Load the conversation with animation
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        loadConversation(conversation)
                    }
                }
                
                // Delete button - separate from tappable content
                Button(action: {
                    print("UI: Delete button action triggered for conversation \(conversation.id)")
                    HapticManager.impact(.medium)
                    conversationToDelete = conversation
                    showDeleteConversationAlert = true
                }) {
                    Image(systemName: "trash")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.red)
                        .padding(10)
                        .background(Color.red.opacity(0.15))
                        .clipShape(Circle())
                }
                .buttonStyle(PlainButtonStyle())
                .contentShape(Circle())
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        isSelected ? 
                        LinearGradient(
                            colors: [
                                AppColors.primary.opacity(0.1),
                                AppColors.primary.opacity(0.05)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ) :
                        LinearGradient(
                            colors: [AppColors.surface, AppColors.surface],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        isSelected ? AppColors.primary.opacity(0.4) : AppColors.border.opacity(0.3),
                        lineWidth: isSelected ? 1.5 : 0.5
                    )
            )
                        .scaleEffect(isSelected ? 1.02 : 1.0)
            .shadow(
                color: isSelected ? AppColors.primary.opacity(0.2) : AppColors.shadowLight,
                radius: isSelected ? 8 : 2,
                x: 0,
                y: isSelected ? 4 : 1
            )
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: isSelected)
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) {
                    HapticManager.impact(.medium)
                    conversationToDelete = conversation
                    showDeleteConversationAlert = true
                } label: {
                    Label("Delete", systemImage: "trash")
                }
                .tint(.red)
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
    }
    
    private func loadConversation(_ conversation: Conversation) {
        print("UI: Load conversation called for \(conversation.id)")
        
        guard conversation.id != conversationManager.currentConversationId else {
            print("UI: Same conversation selected, closing sidebar")
            withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                showConversationSidebar = false
            }
            return
        }
        
        // Prevent rapid consecutive loads
        let now = Date()
        guard now.timeIntervalSince(lastLoadTime) > 0.5 else {
            print("UI: Ignoring rapid conversation load request")
            return
        }
        lastLoadTime = now
        
        print("UI: Switching to conversation \(conversation.id)")
        
        // Close sidebar immediately for better UX
        withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
            showConversationSidebar = false
        }
        
        // Load conversation with improved error handling
        DispatchQueue.main.async {
            do {
                self.conversationManager.loadConversation(id: conversation.id)
                
                // Update model selection
                self.selectedModel = self.conversationManager.getConversationModelType(id: conversation.id)
                
                // Show quick success feedback
                self.toastModel.show("Conversation loaded", type: .success)
                
                print("UI: Conversation loading completed")
            } catch {
                print("UI: Error loading conversation: \(error)")
                self.toastModel.show("Failed to load conversation", type: .error)
            }
        }
    }
    
    private func deleteConversations(at offsets: IndexSet) {
        withAnimation(.easeInOut(duration: 0.3)) {
            for index in offsets {
                let conversation = conversationManager.conversations[index]
                performConversationDeletion(conversation)
            }
        }
    }
    
    private func deleteConversation(_ conversation: Conversation) {
        conversationToDelete = conversation
        showDeleteConversationAlert = true
    }
    
    private func performConversationDeletion(_ conversation: Conversation) {
        print("UI: Deleting conversation \(conversation.id)")
        
        let wasCurrent = conversation.id == conversationManager.currentConversationId
        
        // Show immediate feedback
        toastModel.show("Deleting conversation...", type: .info)
        
        // Delete conversation
        conversationManager.deleteConversation(id: conversation.id)
        
        // Refresh list
        conversationManager.loadAllConversations()
        
        if wasCurrent {
            // Clear messages and load new current conversation
            conversationManager.messages = []
            selectedModel = conversationManager.getConversationModelType(id: conversationManager.currentConversationId)
            
            // Load messages for the new current conversation
            let newMessages = conversationManager.chatStorage.getConversation(id: conversationManager.currentConversationId)
            conversationManager.messages = newMessages
        }
        
        // Force UI update
        conversationManager.objectWillChange.send()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.toastModel.show("Conversation deleted", type: .success)
        }
        
        print("UI: Conversation deletion completed")
    }
    
    private func clearAllConversations() {
        print("UI: Clearing all conversations")
        
        for conversation in conversationManager.conversations {
            conversationManager.deleteConversation(id: conversation.id)
        }
        
        conversationManager.createNewConversation()
        conversationManager.updateCurrentConversationModelType(selectedModel)
        
        showConversationSidebar = false
        toastModel.show("All conversations cleared", type: .success)
        print("UI: All conversations cleared and new one created")
    }
    
    // MARK: - Edit Message Functions
    
    private func startEditing(messageId: UUID) {
        guard let message = conversationManager.messages.first(where: { $0.id == messageId }),
              message.isUser else { return }
        
        editingMessageId = messageId
        editingText = message.text
        
        withAnimation(.easeInOut(duration: 0.3)) {
            // The overlay will appear automatically when editingMessageId is set
        }
    }
    
    private func cancelEditing() {
        withAnimation(.easeOut(duration: 0.2)) {
            editingMessageId = nil
            editingText = ""
        }
        editFieldFocused = false
    }
    
    private func saveEditedMessage() {
        guard let messageId = editingMessageId,
              let messageIndex = conversationManager.messages.firstIndex(where: { $0.id == messageId }),
              isValidEdit else { return }
        
        let trimmedText = editingText.trimmingCharacters(in: .whitespacesAndNewlines)
        let originalText = conversationManager.messages[messageIndex].text
        
        // Update the message
        conversationManager.messages[messageIndex].updateText(trimmedText)
        
        // Close edit overlay immediately
        editingMessageId = nil
        editingText = ""
        editFieldFocused = false
        
        toastModel.show("Message updated", type: .success)
        
        // Background tasks
        Task.detached(priority: .background) {
            // Save to storage in background
            await conversationManager.chatStorage.saveConversation(
                id: conversationManager.currentConversationId,
                messages: conversationManager.messages
            )
            
            // Generate AI response in background
            await generateUpdatedAIResponse(
                editedMessage: conversationManager.messages[messageIndex],
                messageIndex: messageIndex,
                originalText: originalText
            )
        }
    }
    
    private func generateUpdatedAIResponse(
        editedMessage: Message,
        messageIndex: Int,
        originalText: String
    ) async {
        print("UI: Generating updated AI response for edit")
        
        do {
            // Remove all AI messages after the edited message
            let messagesToKeep = Array(conversationManager.messages.prefix(messageIndex + 1))
            
            await MainActor.run {
                conversationManager.messages = messagesToKeep
            }
            
            // Get AI model for current conversation
            let currentModel = conversationManager.getConversationModelType(
                id: conversationManager.currentConversationId
            )
            let aiHandler = EnhancedAIHandler()
            let aiModel = AIModelFactory.createModel(type: currentModel)
            
            // Build context for the edited message
            let editContext = aiHandler.buildEditContext(
                originalMessage: Message.userMessage(text: originalText),
                newText: editedMessage.text,
                messages: conversationManager.messages
            )
            
            print("UI: Generated edit context with length: \(editContext.count)")
            
            // Generate new response
            let response = try await aiModel.generateResponse(to: editContext)
            
            await MainActor.run {
                // Add the new AI response
                let botMessage = Message.botMessage(
                    text: response,
                    modelType: currentModel,
                    conversationId: conversationManager.currentConversationId
                )
                
                conversationManager.addMessage(botMessage)
                toastModel.show("Response updated", type: .success)
                
                print("UI: AI response generated successfully")
            }
            
        } catch {
            await MainActor.run {
                toastModel.show("Error generating response: \(error.localizedDescription)", type: .error)
                print("UI: ERROR generating AI response: \(error)")
            }
        }
    }
    
    private func handleReply(to messageID: UUID) {
        withAnimation {
            isReplyingToMessageID = messageID
            showReplyBanner = true
            isTextFieldFocused = true
        }
    }
    
    private func clearMessages() {
        print("Clearing current conversation messages")
        conversationManager.clearMessages()
        conversationManager.updateCurrentConversationModelType(selectedModel)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            isTextFieldFocused = true
        }
        
        toastModel.show("Conversation cleared", type: .success)
    }
    
    private func canSendMessage() -> Bool {
        return (!input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || selectedImage != nil || selectedFileURL != nil)
    }
    
    private func sendMessage() {
        let trimmedInput = input.trimmingCharacters(in: .whitespacesAndNewlines)
        
        print("UI: sendMessage called with input: '\(trimmedInput)'")
        print("UI: selectedImage: \(selectedImage != nil)")
        print("UI: selectedFileURL: \(selectedFileURL != nil)")
        
        guard !trimmedInput.isEmpty || selectedFileURL != nil || selectedImage != nil else { 
            print("UI: sendMessage guard failed - no input")
            return 
        }
        
        if dailyMessageCount >= 1000 {
            toastModel.show("You've reached your daily message limit. Try again tomorrow.", type: .error)
            return
        }
        
        let userPrompt = trimmedInput.isEmpty ? "Analyze this image" : trimmedInput
        
        let pointsToDeduct: Int
        if selectedImage != nil || selectedFileURL != nil {
            pointsToDeduct = 10
        } else {
            pointsToDeduct = 1
        }
        
        print("UI: Deducting \(pointsToDeduct) points from \(selectedModel.rawValue)")
        
        switch selectedModel {
        case .gemini:
            geminiPoints = max(0, geminiPoints - pointsToDeduct)
        case .mistral:
            mistralPoints = max(0, mistralPoints - pointsToDeduct)
        case .openRouter:
            openRouterPoints = max(0, openRouterPoints - pointsToDeduct)
        }
        
        isLoadingResponse = true
        print("UI: Set isLoadingResponse = true")
        
        if let image = selectedImage {
            print("UI: Handling image message")
            handleImageMessage(image, userPrompt: userPrompt)
        } else if let fileURL = selectedFileURL {
            print("UI: Handling file attachment")
            handleFileAttachment(fileURL, userPrompt: userPrompt)
        } else {
            print("UI: Handling text message")
            let replyContext = buildReplyContext()
            let conversationContext = buildConversationContext()
            
            let userMessage = Message.userMessage(text: userPrompt)
            conversationManager.addMessage(userMessage)
            print("UI: Added user message to conversation")
            
            generateAIResponse(to: userPrompt, replyContext: replyContext, conversationContext: conversationContext)
        }
        
        input = ""
        selectedImage = nil
        selectedFileURL = nil
        print("UI: Cleared input and attachments")
    }
    
    private func buildReplyContext() -> String {
        guard let replyToID = isReplyingToMessageID,
              let replyToMessage = conversationManager.messages.first(where: { $0.id == replyToID }) else {
            return ""
        }
        
        let surroundingMessages = conversationManager.messages
        let replyIndex = surroundingMessages.firstIndex(where: { $0.id == replyToID }) ?? 0
        
        let contextStart = max(0, replyIndex - 2)
        let contextEnd = min(surroundingMessages.count - 1, replyIndex + 2)
        let contextMessages = Array(surroundingMessages[contextStart...contextEnd])
        
        var context = "[REPLY CONTEXT]\n"
        context += "User is replying to this message: \"\(replyToMessage.text)\"\n"
        context += "\nSurrounding conversation context:\n"
        
        for (index, msg) in contextMessages.enumerated() {
            let prefix = msg.id == replyToID ? ">>> " : ""
            context += "\(prefix)\(msg.isUser ? "User" : "Assistant"): \(msg.text)\n"
        }
        
        context += "[/REPLY CONTEXT]\n\n"
        
        isReplyingToMessageID = nil
        showReplyBanner = false
        
        return context
    }
    
    private func buildConversationContext() -> String {
        let recentMessages = Array(conversationManager.messages.suffix(15))
        var context = "[CONVERSATION HISTORY]\n"
        
        for message in recentMessages.prefix(recentMessages.count - 1) {
            let role = message.isUser ? "User" : "Assistant"
            let messageText = message.text.count > 200 ? String(message.text.prefix(200)) + "..." : message.text
            context += "\(role): \(messageText)\n"
        }
        
        context += "[/CONVERSATION HISTORY]\n\n"
        return context
    }
    
    private func handleImageMessage(_ image: UIImage, userPrompt: String) {
        let aiModel = AIModelFactory.createModel(type: selectedModel)
        
        if !aiModel.supportsImageAnalysis {
            toastModel.show("The selected model doesn't support image analysis.", type: .error)
            isLoadingResponse = false
            return
        }
        
        let userMessage = Message.userMessage(text: userPrompt, image: image)
        conversationManager.addMessage(userMessage)
        
        let replyContext = buildReplyContext()
        let conversationContext = buildConversationContext()
        
        Task {
            do {
                let response = try await aiModel.analyzeImage(image, withPrompt: userPrompt)
                
                await MainActor.run {
                    let aiMessage = Message.botMessage(text: response, modelType: selectedModel)
                    conversationManager.addMessage(aiMessage)
                    isLoadingResponse = false
                }
            } catch {
                await MainActor.run {
                    isLoadingResponse = false
                    toastModel.show("Error analyzing image: \(error.localizedDescription)", type: .error)
                }
            }
        }
    }
    
    private func handleFileAttachment(_ fileURL: URL, userPrompt: String) {
        let supportedImageFormats = ["jpg", "jpeg", "png", "gif", "heic"]
        
        if let fileExtension = fileURL.pathExtension.lowercased() as String?,
           supportedImageFormats.contains(fileExtension) {
            
            guard let image = UIImage(contentsOfFile: fileURL.path) else {
                toastModel.show("Failed to load image.", type: .error)
                isLoadingResponse = false
                return
            }
            
            handleImageMessage(image, userPrompt: userPrompt)
        } else {
            toastModel.show("Unsupported file format. Please use images (jpg, png, gif).", type: .error)
            isLoadingResponse = false
        }
    }
    
    private func loadImageFromURL(_ url: URL) {
        do {
            let data = try Data(contentsOf: url)
            if let image = UIImage(data: data) {
                selectedImage = image
            } else {
                toastModel.show("Failed to load image from selected file.", type: .error)
            }
        } catch {
            toastModel.show("Error loading image: \(error.localizedDescription)", type: .error)
        }
    }
    
    private func generateAIResponse(to prompt: String, replyContext: String = "", conversationContext: String = "") {
        print("UI: Generating AI response with model: \(selectedModel.rawValue)")
        print("UI: Prompt length: \(prompt.count)")
        print("UI: Reply context length: \(replyContext.count)")
        print("UI: Conversation context length: \(conversationContext.count)")
        
        Task {
            do {
                // Use EnhancedAIHandler for better error handling and retry logic
                let aiHandler = EnhancedAIHandler()
                
                var fullPrompt = ""
                
                if !conversationContext.isEmpty {
                    fullPrompt += conversationContext
                }
                
                if !replyContext.isEmpty {
                    fullPrompt += replyContext + "\n\n"
                }
                
                fullPrompt += "Current user message: \(prompt)\n\n"
                
                if !replyContext.isEmpty {
                    fullPrompt += "Please provide a response that specifically addresses the user's reply in the context of the original message and conversation history."
                } else if !conversationContext.isEmpty {
                    fullPrompt += "Please provide a response that takes into account the conversation history above."
                }
                
                // Validate prompt length
                if fullPrompt.count > 10000 {
                    fullPrompt = String(fullPrompt.suffix(8000)) // Keep recent context
                    print("UI: Truncated prompt to manage length")
                }
                
                print("UI: Full prompt prepared, length: \(fullPrompt.count)")
                print("UI: Calling AI handler generateResponse...")
                
                let response = try await aiHandler.generateResponse(
                    prompt: fullPrompt,
                    messages: conversationManager.messages,
                    replyToMessageId: isReplyingToMessageID,
                    selectedModel: selectedModel
                )
                
                print("UI: Received AI response, length: \(response.count)")
                
                // Validate response
                guard !response.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    throw AIModelError.parsingError
                }
                
                await MainActor.run {
                    let aiMessage = Message.botMessage(text: response, modelType: selectedModel)
                    conversationManager.addMessage(aiMessage)
                    isLoadingResponse = false
                    retryCount = 0 // Reset retry count on success
                    print("UI: AI message added to conversation")
                }
                
            } catch {
                print("UI: Error generating AI response: \(error)")
                
                await MainActor.run {
                    isLoadingResponse = false
                    
                    // Handle specific error types
                    var errorMessage: String
                    if let aiError = error as? AIModelError {
                        errorMessage = aiError.localizedDescription
                        
                        // For certain errors, suggest actions
                        switch aiError {
                        case .rateLimitExceeded:
                            errorMessage = "Rate limit exceeded. Please wait a moment before trying again."
                        case .contextTooLong:
                            errorMessage = "Conversation is too long. Consider starting a new conversation."
                        case .invalidAPIKey:
                            errorMessage = "API key issue. Please check your settings."
                        default:
                            break
                        }
                    } else {
                        errorMessage = "Error generating response: \(error.localizedDescription)"
                    }
                    
                    // Show retry option for certain errors
                    if retryCount < maxRetries && !(error is AIModelError) {
                        retryCount += 1
                        toastModel.show("Retrying... (\(retryCount)/\(maxRetries))", type: .warning)
                        
                        // Retry after a delay
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                            self.generateAIResponse(to: prompt, replyContext: replyContext, conversationContext: conversationContext)
                        }
                    } else {
                        retryCount = 0
                        toastModel.show(errorMessage, type: .error)
                    }
                }
            }
        }
    }
}

struct ImprovedContentView_Previews: PreviewProvider {
    static var previews: some View {
        ImprovedContentView()
            .environmentObject(ConversationManager())
            .environmentObject(ToastModel())
    }
}
