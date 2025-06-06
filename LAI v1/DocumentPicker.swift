import SwiftUI
import UniformTypeIdentifiers
import PhotosUI
import ObjectiveC

fileprivate class AssociatedKeys {
    static let delegateKey = UnsafeRawPointer(bitPattern: 1)!
}

struct DocumentPicker: View {
    @Binding var selectedFileURL: URL?
    @Environment(\.dismiss) private var dismiss
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var tempFileURL: URL?
    @State private var isLoadingImage = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.darkBackground
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        headerSection
                        imagePreviewSection
                        selectionButtonsSection
                        actionButtonsSection
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .alert("Error", isPresented: $showError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
        .onDisappear {
            cleanupTempFile()
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 8) {
            Text("Add Image")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(Color.white)
            
            Text("Choose an image from your photo library or files")
                .font(.subheadline)
                .foregroundColor(Color.gray)
                .multilineTextAlignment(.center)
        }
        .padding(.top)
    }
    
    private var imagePreviewSection: some View {
        Group {
            if isLoadingImage {
                loadingView
            } else if let selectedImage = selectedImage {
                selectedImageView(image: selectedImage)
            } else {
                placeholderView
            }
        }
        .padding(.horizontal)
    }
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
                .tint(Color.white)
            
            Text("Loading image...")
                .foregroundColor(Color.gray)
        }
        .frame(height: 200)
    }
    
    private func selectedImageView(image: UIImage) -> some View {
        VStack(spacing: 12) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxHeight: 300)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.primary, lineWidth: 2)
                )
            
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(Color.green)
                Text("Image selected")
                    .foregroundColor(Color.green)
                    .font(.caption)
            }
        }
    }
    
    private var placeholderView: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.badge.plus")
                .font(.system(size: 60))
                .foregroundColor(Color.gray)
            
            Text("No image selected")
                .foregroundColor(Color.gray)
                .font(.headline)
        }
        .frame(height: 200)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.3), lineWidth: 2)
        )
    }
    
    private var selectionButtonsSection: some View {
        VStack(spacing: 16) {
            photoLibraryButton
            filesButton
        }
        .padding(.horizontal)
    }
    
    private var photoLibraryButton: some View {
        PhotosPicker(
            selection: $selectedItem,
            matching: .images,
            photoLibrary: .shared()
        ) {
            photoLibraryButtonContent
        }
        .onChange(of: selectedItem) { oldValue, newValue in
            loadTransferable(from: newValue)
        }
    }
    
    private var photoLibraryButtonContent: some View {
        HStack(spacing: 12) {
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 24))
                .foregroundColor(Color.white)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Photo Library")
                    .foregroundColor(Color.white)
                    .font(.headline)
                Text("Choose from your photos")
                    .foregroundColor(Color.white.opacity(0.8))
                    .font(.caption)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(Color.white.opacity(0.6))
        }
        .padding()
        .background(AppColors.primary)
        .cornerRadius(12)
    }
    
    private var filesButton: some View {
        Button(action: {
            presentFilePicker()
        }) {
            filesButtonContent
        }
    }
    
    private var filesButtonContent: some View {
        HStack(spacing: 12) {
            Image(systemName: "folder")
                .font(.system(size: 24))
                .foregroundColor(Color.white)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Files")
                    .foregroundColor(Color.white)
                    .font(.headline)
                Text("Browse your files")
                    .foregroundColor(Color.white.opacity(0.8))
                    .font(.caption)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(Color.white.opacity(0.6))
        }
        .padding()
        .background(AppColors.userBubble)
        .cornerRadius(12)
    }
    
    private var actionButtonsSection: some View {
        HStack(spacing: 16) {
            cancelButton
            useImageButton
        }
        .padding(.horizontal)
        .padding(.bottom)
    }
    
    private var cancelButton: some View {
        Button("Cancel") {
            cleanupTempFile()
            dismiss()
        }
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .background(Color.gray.opacity(0.3))
        .foregroundColor(Color.white)
        .cornerRadius(25)
    }
    
    private var useImageButton: some View {
        Button("Use Image") {
            saveAndUseImage()
        }
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .background(selectedImage != nil ? AppColors.primary : Color.gray.opacity(0.3))
        .foregroundColor(Color.white)
        .cornerRadius(25)
        .disabled(selectedImage == nil)
    }
}

extension DocumentPicker {
    func loadTransferable(from item: PhotosPickerItem?) {
        guard let item = item else { return }
        
        isLoadingImage = true
        
        item.loadTransferable(type: Data.self) { result in
            DispatchQueue.main.async {
                self.isLoadingImage = false
                
                switch result {
                case .success(let data):
                    if let unwrappedData = data, let image = UIImage(data: unwrappedData) {
                        self.selectedImage = image
                        self.createTempFile(for: unwrappedData)
                    } else {
                        self.showError("Failed to load image data")
                    }
                case .failure(let error):
                    self.showError("Failed to load image: \(error.localizedDescription)")
                }
            }
        }
    }
    
    func createTempFile(for data: Data) {
        cleanupTempFile()
        
        let tempDirectory = FileManager.default.temporaryDirectory
        let fileName = "selected_image_\(UUID().uuidString).jpg"
        let fileURL = tempDirectory.appendingPathComponent(fileName)
        
        do {
            try data.write(to: fileURL)
            self.tempFileURL = fileURL
        } catch {
            self.showError("Failed to create temporary file: \(error.localizedDescription)")
        }
    }
    
    func cleanupTempFile() {
        if let tempURL = tempFileURL, FileManager.default.fileExists(atPath: tempURL.path) {
            do {
                try FileManager.default.removeItem(at: tempURL)
            } catch {
                print("Failed to remove temp file: \(error)")
            }
        }
        tempFileURL = nil
    }
    
    func saveAndUseImage() {
        if let fileURL = tempFileURL {
            self.selectedFileURL = fileURL
            dismiss()
        } else {
            showError("No image file to use")
        }
    }
    
    func showError(_ message: String) {
        errorMessage = message
        showError = true
    }
    
    func presentFilePicker() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.image])
            let delegate = DocumentPickerDelegate(
                selectedFileURL: self.$selectedFileURL,
                selectedImage: self.$selectedImage,
                dismissAction: { self.dismiss() },
                showError: self.showError
            )
            documentPicker.delegate = delegate
            objc_setAssociatedObject(documentPicker, AssociatedKeys.delegateKey, delegate, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            documentPicker.allowsMultipleSelection = false
            
            if let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
               let window = windowScene.windows.first(where: { $0.isKeyWindow }),
               var topController = window.rootViewController {
                
                while let presentedVC = topController.presentedViewController {
                    topController = presentedVC
                }
                
                if topController.presentedViewController == nil {
                    topController.present(documentPicker, animated: true)
                }
            }
        }
    }
}

class DocumentPickerDelegate: NSObject, UIDocumentPickerDelegate {
    var selectedFileURL: Binding<URL?>
    var selectedImage: Binding<UIImage?>
    var dismissAction: () -> Void
    var showError: (String) -> Void
    
    init(selectedFileURL: Binding<URL?>, selectedImage: Binding<UIImage?>, dismissAction: @escaping () -> Void, showError: @escaping (String) -> Void) {
        self.selectedFileURL = selectedFileURL
        self.selectedImage = selectedImage
        self.dismissAction = dismissAction
        self.showError = showError
        super.init()
    }
    
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        
        let granted = url.startAccessingSecurityScopedResource()
        defer {
            if granted {
                url.stopAccessingSecurityScopedResource()
            }
        }
        
        let allowedExtensions = ["jpg", "jpeg", "png", "gif", "heic", "webp"]
        let fileExtension = url.pathExtension.lowercased()
        
        guard allowedExtensions.contains(fileExtension) else {
            DispatchQueue.main.async {
                self.showError("Unsupported file type. Please select an image file.")
            }
            return
        }
        
        do {
            let data = try Data(contentsOf: url)
            guard let image = UIImage(data: data) else {
                DispatchQueue.main.async {
                    self.showError("Unable to load image from selected file.")
                }
                return
            }
            
            let tempDirectory = FileManager.default.temporaryDirectory
            let fileName = "selected_image_\(UUID().uuidString).\(fileExtension)"
            let tempURL = tempDirectory.appendingPathComponent(fileName)
            
            try data.write(to: tempURL)
            
            DispatchQueue.main.async {
                self.selectedImage.wrappedValue = image
                self.selectedFileURL.wrappedValue = tempURL
                self.dismissAction()
            }
            
        } catch {
            DispatchQueue.main.async {
                self.showError("Error loading file: \(error.localizedDescription)")
            }
        }
    }
    
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        DispatchQueue.main.async {
            self.dismissAction()
        }
    }
}