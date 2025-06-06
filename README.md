# LAI - Local AI Interface

<div align="center">
  <img src="https://img.shields.io/badge/Platform-iOS-blue.svg" alt="Platform">
  <img src="https://img.shields.io/badge/Language-Swift-orange.svg" alt="Language">
  <img src="https://img.shields.io/badge/Framework-SwiftUI-green.svg" alt="Framework">
  <img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License">
</div>

## 📱 Overview

LAI (Local AI Interface) is a powerful iOS application that provides seamless integration with multiple AI models including Gemini, Mistral, and OpenRouter. Built with SwiftUI, it offers a modern, intuitive interface for AI-powered conversations with advanced features like image analysis, file processing, and conversation management.

## ✨ Features

### 🤖 Multi-AI Model Support
- **Gemini**: Google's advanced AI model with image analysis capabilities
- **Mistral**: High-performance language model for complex conversations
- **OpenRouter**: Access to multiple AI models through a unified interface

### 💬 Advanced Chat Features
- Real-time conversation management
- Message history with persistent storage
- Conversation validation and error recovery
- Automatic crash recovery system
- Context-aware responses

### 🖼️ Media & File Support
- Image analysis and description
- Document processing capabilities
- File attachment support
- Multi-modal AI interactions

### 🎨 User Experience
- Dark/Light mode support
- Smooth animations and transitions
- Responsive keyboard handling
- Toast notifications for user feedback
- Splash screen with loading states

### 🔧 Technical Features
- Robust error handling and recovery
- String safety validation
- Memory management optimization
- Conversation maintenance service
- Crash detection and recovery

## 🚀 Getting Started

### Prerequisites
- iOS 15.0+
- Xcode 13.0+
- Swift 5.5+

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/LAI-iOS.git
   cd LAI-iOS
   ```

2. **Open in Xcode**
   ```bash
   open "LAI v1.xcodeproj"
   ```

3. **Configure API Keys**
   - Open `APIKeys.swift`
   - Add your API keys for the AI services you want to use:
   ```swift
   struct APIKeys {
       static let geminiAPIKey = "YOUR_GEMINI_API_KEY"
       static let mistralAPIKey = "YOUR_MISTRAL_API_KEY"
       static let openRouterAPIKey = "YOUR_OPENROUTER_API_KEY"
   }
   ```

4. **Build and Run**
   - Select your target device or simulator
   - Press `Cmd + R` to build and run

## 🏗️ Architecture

### Core Components

#### AI Model System
- `AIModelProtocol`: Defines the interface for all AI models
- `AIModelFactory`: Creates appropriate AI model instances
- `AIModelType`: Enumeration of supported AI models
- `EnhancedAIHandler`: Manages AI interactions and responses

#### Conversation Management
- `ConversationManager`: Handles conversation lifecycle
- `ChatStorage`: Persistent storage for conversations
- `ConversationValidator`: Validates conversation integrity
- `ConversationMaintenanceService`: Performs cleanup and optimization

#### UI Components
- `ImprovedContentView`: Main chat interface
- `ImprovedMessageView`: Individual message display
- `SplashView`: Application loading screen
- `LoadingView`: Loading states and animations

#### Error Handling & Recovery
- `CrashRecoveryService`: Detects and recovers from crashes
- `ErrorRecoveryService`: Handles runtime errors
- `StringSafetyExtensions`: Prevents string-related crashes

## 📁 Project Structure

```
LAI v1/
├── Core/
│   ├── AIModel.swift
│   ├── AIModelFactory.swift
│   ├── AIModelProtocol.swift
│   └── AIModelType.swift
├── Services/
│   ├── ChatStorage.swift
│   ├── ConversationManager.swift
│   ├── CrashRecoveryService.swift
│   └── ErrorRecoveryService.swift
├── Views/
│   ├── ImprovedContentView.swift
│   ├── ImprovedMessageView.swift
│   ├── SplashView.swift
│   └── LoadingView.swift
├── Models/
│   ├── Conversation.swift
│   └── MessageModel.swift
├── Utilities/
│   ├── StringSafetyExtensions.swift
│   ├── KeyboardHandler.swift
│   └── DocumentPicker.swift
└── Resources/
    └── Assets.xcassets/
```

## 🔑 API Configuration

### Supported AI Services

1. **Google Gemini**
   - Get your API key from [Google AI Studio](https://makersuite.google.com/app/apikey)
   - Supports text and image analysis

2. **Mistral AI**
   - Get your API key from [Mistral AI Console](https://console.mistral.ai/)
   - High-performance text generation

3. **OpenRouter**
   - Get your API key from [OpenRouter](https://openrouter.ai/keys)
   - Access to multiple AI models

### Security Note
⚠️ **Important**: Never commit your API keys to version control. Consider using environment variables or a secure configuration file that's excluded from git.

## 🧪 Testing

The project includes comprehensive testing for string safety and crash recovery:

```swift
// Run tests in debug mode
#if DEBUG
StringSafetyHelper.runAllTests()
#endif
```

## 🛠️ Development

### Key Features to Extend

1. **Add New AI Models**
   - Implement `AIModelProtocol`
   - Add to `AIModelType` enum
   - Update `AIModelFactory`

2. **Enhance UI Components**
   - Modify SwiftUI views in the Views folder
   - Update color schemes in `Colors.swift`

3. **Improve Error Handling**
   - Extend `AIModelError` enum
   - Add recovery strategies in services

## 📱 Screenshots

*Add screenshots of your app here*

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Google Gemini AI for advanced language processing
- Mistral AI for high-performance language models
- OpenRouter for unified AI model access
- SwiftUI community for UI inspiration

## 📞 Support

If you encounter any issues or have questions:

1. Check the [Issues](https://github.com/yahyakashkoush) page
2. Create a new issue with detailed information
3. Contact the maintainers

---

<div align="center">
  Made with ❤️ by Yahya Emad
</div>
