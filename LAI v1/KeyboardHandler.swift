import SwiftUI
import Combine

class KeyboardHandler: ObservableObject {
    @Published var keyboardHeight: CGFloat = 0
    @Published var isKeyboardVisible: Bool = false
    
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        setupKeyboardNotifications()
    }
    
    private func setupKeyboardNotifications() {
        NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)
            .sink { [weak self] notification in
                self?.handleKeyboardWillShow(notification)
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)
            .sink { [weak self] notification in
                self?.handleKeyboardWillHide(notification)
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)
            .sink { [weak self] notification in
                self?.isKeyboardVisible = true
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)
            .sink { [weak self] notification in
                self?.isKeyboardVisible = false
            }
            .store(in: &cancellables)
    }
    
    private func handleKeyboardWillShow(_ notification: Notification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
            return
        }
        
        let keyboardHeight = keyboardFrame.height
        let animationDuration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        
        withAnimation(.easeInOut(duration: animationDuration)) {
            self.keyboardHeight = keyboardHeight
        }
    }
    
    private func handleKeyboardWillHide(_ notification: Notification) {
        let animationDuration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        
        withAnimation(.easeInOut(duration: animationDuration)) {
            self.keyboardHeight = 0
        }
    }
    
    func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    deinit {
        cancellables.removeAll()
    }
}

struct KeyboardAwareModifier: ViewModifier {
    @StateObject private var keyboardHandler = KeyboardHandler()
    
    func body(content: Content) -> some View {
        content
            .environmentObject(keyboardHandler)
            .padding(.bottom, keyboardHandler.keyboardHeight)
            .animation(.easeInOut(duration: 0.25), value: keyboardHandler.keyboardHeight)
    }
}

struct KeyboardDismissModifier: ViewModifier {
    @EnvironmentObject var keyboardHandler: KeyboardHandler
    
    func body(content: Content) -> some View {
        content
            .onTapGesture {
                keyboardHandler.dismissKeyboard()
            }
    }
}

struct KeyboardAvoidingView<Content: View>: View {
    let content: Content
    @StateObject private var keyboardHandler = KeyboardHandler()
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Spacer for keyboard
                if keyboardHandler.isKeyboardVisible {
                    Rectangle()
                        .fill(Color.clear)
                        .frame(height: max(0, keyboardHandler.keyboardHeight - geometry.safeAreaInsets.bottom))
                }
            }
            .environmentObject(keyboardHandler)
            .animation(.easeInOut(duration: 0.25), value: keyboardHandler.keyboardHeight)
        }
    }
}

struct AdaptiveKeyboardView<Content: View>: View {
    let content: Content
    @StateObject private var keyboardHandler = KeyboardHandler()
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        content
            .environmentObject(keyboardHandler)
            .modifier(KeyboardResponsiveModifier())
    }
}

struct KeyboardResponsiveModifier: ViewModifier {
    @EnvironmentObject var keyboardHandler: KeyboardHandler
    
    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { notification in
                withAnimation(.easeInOut(duration: 0.25)) {
                    // Handle keyboard show
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { notification in
                withAnimation(.easeInOut(duration: 0.25)) {
                    // Handle keyboard hide
                }
            }
    }
}

extension View {
    func keyboardAware() -> some View {
        modifier(KeyboardAwareModifier())
    }
    
    func dismissKeyboardOnTap() -> some View {
        modifier(KeyboardDismissModifier())
    }
    
    func adaptiveKeyboard() -> some View {
        AdaptiveKeyboardView {
            self
        }
    }
}

struct KeyboardToolbar: ToolbarContent {
    let action: () -> Void
    
    var body: some ToolbarContent {
        ToolbarItem(placement: .keyboard) {
            HStack {
                Spacer()
                Button("Done") {
                    action()
                }
                .foregroundColor(.blue)
            }
        }
    }
}

class KeyboardManager {
    static let shared = KeyboardManager()
    
    private init() {}
    
    func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    func isKeyboardVisible() -> Bool {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return false
        }
        
        return window.rootViewController?.view.frame != window.rootViewController?.view.bounds
    }
    
    func getKeyboardHeight() -> CGFloat {
        // This would need to be implemented with proper keyboard frame tracking
        return 0
    }
}

struct KeyboardObserver: UIViewRepresentable {
    let onKeyboardShow: (CGFloat) -> Void
    let onKeyboardHide: () -> Void
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        let coordinator = context.coordinator
        
        NotificationCenter.default.addObserver(
            coordinator,
            selector: #selector(Coordinator.keyboardWillShow(_:)),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            coordinator,
            selector: #selector(Coordinator.keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
        
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(onKeyboardShow: onKeyboardShow, onKeyboardHide: onKeyboardHide)
    }
    
    class Coordinator: NSObject {
        let onKeyboardShow: (CGFloat) -> Void
        let onKeyboardHide: () -> Void
        
        init(onKeyboardShow: @escaping (CGFloat) -> Void, onKeyboardHide: @escaping () -> Void) {
            self.onKeyboardShow = onKeyboardShow
            self.onKeyboardHide = onKeyboardHide
        }
        
        @objc func keyboardWillShow(_ notification: Notification) {
            guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
                return
            }
            onKeyboardShow(keyboardFrame.height)
        }
        
        @objc func keyboardWillHide(_ notification: Notification) {
            onKeyboardHide()
        }
        
        deinit {
            NotificationCenter.default.removeObserver(self)
        }
    }
}