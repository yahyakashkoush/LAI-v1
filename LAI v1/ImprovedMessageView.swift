import SwiftUI

struct ImprovedMessageView: View {
    @ObservedObject var message: Message
    let onReply: (UUID) -> Void
    let onEdit: ((UUID) -> Void)?
    @EnvironmentObject var toastModel: ToastModel
    @EnvironmentObject var conversationManager: ConversationManager
    @State private var showOptions = false
    @State private var showImageViewer = false
    
    init(message: Message, onReply: @escaping (UUID) -> Void, onEdit: ((UUID) -> Void)? = nil) {
        self.message = message
        self.onReply = onReply
        self.onEdit = onEdit
    }
    
    var body: some View {
        VStack(spacing: 4) {
            // Reply banner if this is a reply message
            if message.isReply, let originalID = message.originalMessageID {
                replyBanner(for: originalID)
            }
            
            // Main message content
            HStack(alignment: .top, spacing: 8) {
                if message.isUser {
                    Spacer()
                }
                
                // Message bubble
                VStack(alignment: message.isUser ? .trailing : .leading, spacing: 8) {
                    // Image display if message has an image
                    if message.hasValidImage, let imageData = message.imageData, let image = UIImage(data: imageData) {
                        Button(action: {
                            showImageViewer = true
                        }) {
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxHeight: 200)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    
                    // Message text (if present)
                    if !message.text.isEmpty {
                        Text(message.text)
                            .font(.system(size: 15))
                            .foregroundColor(AppColors.messageTextColor(isUser: message.isUser))
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(message.isUser ? .trailing : .leading)
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 24)
                                    .fill(message.isUser ? AppColors.userBubble : AppColors.botBubble)
                            )
                    }
                    
                    // Timestamp and info
                    HStack(spacing: 8) {
                        Text(message.formattedTimestamp())
                            .font(.caption2)
                            .foregroundColor(AppColors.tertiaryText)
                        
                        if message.isUser && message.pointsUsed > 0 {
                            Text("(\(message.pointsUsed) pts)")
                                .font(.caption2)
                                .foregroundColor(AppColors.tertiaryText)
                        }
                        
                        if let modelType = message.modelType {
                            Text(modelType.rawValue)
                                .font(.caption2)
                                .foregroundColor(AppColors.tertiaryText)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(AppColors.primary.opacity(0.2))
                                )
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .contextMenu {
                    contextMenuItems
                }
                .padding(message.isUser ? .leading : .trailing, 60)
                .padding(message.isUser ? .trailing : .leading, 10)
                
                if !message.isUser {
                    Spacer()
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .sheet(isPresented: $showImageViewer) {
            if let imageData = message.imageData, let image = UIImage(data: imageData) {
                ImageViewerModal(image: image)
            }
        }
    }
    
    // MARK: - Context Menu
    
    @ViewBuilder
    private var contextMenuItems: some View {
        Button(action: {
            copyMessage()
        }) {
            Label("Copy", systemImage: "doc.on.doc")
        }
        
        Button(action: {
            onReply(message.id)
        }) {
            Label("Reply", systemImage: "arrowshape.turn.up.backward")
        }
        
        if message.isUser {
            Button(action: {
                onEdit?(message.id)
            }) {
                Label("Edit", systemImage: "pencil")
            }
            
            Button(role: .destructive, action: {
                deleteMessage()
            }) {
                Label("Delete", systemImage: "trash")
            }
        }
        
        if message.hasValidImage, let imageData = message.imageData, let image = UIImage(data: imageData) {
            Button(action: {
                saveImageToPhotos(image)
            }) {
                Label("Save Image", systemImage: "square.and.arrow.down")
            }
        }
    }
    
    // MARK: - Reply Banner
    
    @ViewBuilder
    private func replyBanner(for messageID: UUID) -> some View {
        if let originalMessage = conversationManager.messages.first(where: { $0.id == messageID }) {
            HStack {
                if message.isUser {
                    Spacer()
                }
                
                HStack(spacing: 8) {
                    Rectangle()
                        .frame(width: 3, height: 20)
                        .foregroundColor(AppColors.primary)
                        
                    Image(systemName: "arrowshape.turn.up.backward.fill")
                        .foregroundColor(AppColors.primary.opacity(0.8))
                        .font(.system(size: 12))
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Replying to:")
                            .font(.caption2)
                            .foregroundColor(AppColors.tertiaryText)
                        
                        Text(originalMessage.truncatedText(maxLength: 50))
                            .font(.caption)
                            .foregroundColor(AppColors.secondaryText)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color(UIColor.systemBackground).opacity(0.15))
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.primary.opacity(0.3), lineWidth: 0.5)
                )
                .padding(.horizontal, 16)
                
                if !message.isUser {
                    Spacer()
                }
            }
        }
    }
    
    // MARK: - Computed Properties
    
    // MARK: - Actions
    
    private func copyMessage() {
        UIPasteboard.general.string = message.text
        toastModel.show("Message copied to clipboard", type: .success)
    }
    
        
    private func deleteMessage() {
        print("ImprovedMessageView: Deleting message \(message.id)")
        
        if let index = conversationManager.messages.firstIndex(where: { $0.id == message.id }) {
            conversationManager.messages.remove(at: index)
            conversationManager.chatStorage.saveConversation(
                id: conversationManager.currentConversationId,
                messages: conversationManager.messages
            )
            toastModel.show("Message deleted", type: .success)
        }
    }
    
    private func saveImageToPhotos(_ image: UIImage) {
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        toastModel.show("Image saved to Photos", type: .success)
    }
}

// MARK: - Image Viewer Modal

struct ImageViewerModal: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastScale: CGFloat = 1.0
    @GestureState private var magnifyBy = 1.0
    @GestureState private var dragOffset = CGSize.zero
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .scaleEffect(scale * magnifyBy)
                    .offset(x: offset.width + dragOffset.width, y: offset.height + dragOffset.height)
                    .gesture(
                        SimultaneousGesture(
                            MagnificationGesture()
                                .updating($magnifyBy) { currentState, gestureState, transaction in
                                    gestureState = currentState
                                }
                                .onEnded { value in
                                    scale *= value
                                    if scale < 1.0 {
                                        withAnimation(.easeInOut(duration: 0.3)) {
                                            scale = 1.0
                                            offset = .zero
                                        }
                                    } else if scale > 5.0 {
                                        withAnimation(.easeInOut(duration: 0.3)) {
                                            scale = 5.0
                                        }
                                    }
                                },
                            DragGesture()
                                .updating($dragOffset) { currentState, gestureState, transaction in
                                    gestureState = currentState.translation
                                }
                                .onEnded { value in
                                    offset.width += value.translation.width
                                    offset.height += value.translation.height
                                    
                                    if scale <= 1.0 {
                                        withAnimation(.easeInOut(duration: 0.3)) {
                                            offset = .zero
                                        }
                                    }
                                }
                        )
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            if scale > 1.0 {
                                scale = 1.0
                                offset = .zero
                            } else {
                                scale = 2.0
                            }
                        }
                    }
                    .clipped()
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Done") {
                    dismiss()
                }
                .foregroundColor(.white),
                trailing: Menu {
                    Button(action: {
                        saveImageToPhotos()
                    }) {
                        Label("Save to Photos", systemImage: "square.and.arrow.down")
                    }
                    
                    Button(action: {
                        shareImage()
                    }) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.white)
                        .font(.title2)
                }
            )
        }
    }
    
    private func saveImageToPhotos() {
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
    }
    
    private func shareImage() {
        let activityController = UIActivityViewController(
            activityItems: [image],
            applicationActivities: nil
        )
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first,
           let rootViewController = window.rootViewController {
            rootViewController.present(activityController, animated: true)
        }
    }
}

struct ImprovedMessageView_Previews: PreviewProvider {
    static var previews: some View {
        ImprovedMessageView(
            message: Message.userMessage(text: "Hello, this is a test message"),
            onReply: { _ in },
            onEdit: { _ in }
        )
        .environmentObject(ConversationManager())
        .environmentObject(ToastModel())
    }
}
