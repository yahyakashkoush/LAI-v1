# Contributing to LAI - Local AI Interface

Thank you for your interest in contributing to LAI! This document provides guidelines and information for contributors.

## 🚀 Getting Started

### Prerequisites
- iOS 15.0+
- Xcode 13.0+
- Swift 5.5+
- Basic knowledge of SwiftUI and iOS development

### Setting Up Development Environment

1. **Fork and Clone**
   ```bash
   git clone https://github.com/yourusername/LAI-iOS.git
   cd LAI-iOS
   ```

2. **Create a Branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```

3. **Configure API Keys**
   - Copy `APIKeys.swift.example` to `APIKeys.swift`
   - Add your test API keys (never commit real keys)

## 📋 How to Contribute

### Types of Contributions

1. **Bug Reports**
   - Use the issue template
   - Include steps to reproduce
   - Provide device/iOS version info
   - Include crash logs if applicable

2. **Feature Requests**
   - Describe the feature clearly
   - Explain the use case
   - Consider implementation complexity

3. **Code Contributions**
   - Bug fixes
   - New features
   - Performance improvements
   - Documentation updates

### Code Style Guidelines

#### Swift Style
- Follow [Swift API Design Guidelines](https://swift.org/documentation/api-design-guidelines/)
- Use meaningful variable and function names
- Add comments for complex logic
- Use `// MARK:` to organize code sections

#### SwiftUI Best Practices
- Use `@StateObject` for data that owns the view
- Use `@ObservedObject` for data passed from parent
- Prefer composition over inheritance
- Keep views small and focused

#### Example Code Style
```swift
// MARK: - Properties
@StateObject private var conversationManager = ConversationManager()
@State private var isLoading = false

// MARK: - Body
var body: some View {
    VStack(spacing: 16) {
        // Content here
    }
    .onAppear {
        loadData()
    }
}

// MARK: - Methods
private func loadData() {
    // Implementation
}
```

### Architecture Guidelines

#### Adding New AI Models
1. Implement `AIModelProtocol`
2. Add to `AIModelType` enum
3. Update `AIModelFactory`
4. Add appropriate error handling

```swift
// Example implementation
struct NewAIModel: AIModelProtocol {
    var supportsImageAnalysis: Bool { true }
    var supportsFiles: Bool { false }
    
    func generateResponse(to prompt: String) async throws -> String {
        // Implementation
    }
}
```

#### UI Components
- Create reusable components in `UIComponents.swift`
- Use consistent color scheme from `Colors.swift`
- Implement proper loading states
- Handle error states gracefully

### Testing Guidelines

#### Unit Tests
- Test core business logic
- Mock external dependencies
- Test error conditions
- Aim for good coverage of critical paths

#### UI Tests
- Test main user flows
- Test accessibility features
- Test different device sizes
- Test dark/light mode

#### Manual Testing
- Test on different iOS versions
- Test with different AI models
- Test offline scenarios
- Test memory usage

### Commit Guidelines

#### Commit Message Format
```
type(scope): description

[optional body]

[optional footer]
```

#### Types
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes
- `refactor`: Code refactoring
- `test`: Adding tests
- `chore`: Maintenance tasks

#### Examples
```bash
feat(ai): add support for Claude AI model
fix(chat): resolve message ordering issue
docs(readme): update installation instructions
```

### Pull Request Process

1. **Before Submitting**
   - Ensure all tests pass
   - Update documentation if needed
   - Add tests for new features
   - Follow code style guidelines

2. **PR Description Template**
   ```markdown
   ## Description
   Brief description of changes

   ## Type of Change
   - [ ] Bug fix
   - [ ] New feature
   - [ ] Breaking change
   - [ ] Documentation update

   ## Testing
   - [ ] Unit tests added/updated
   - [ ] Manual testing completed
   - [ ] Tested on device/simulator

   ## Screenshots (if applicable)
   Add screenshots here
   ```

3. **Review Process**
   - PRs require at least one review
   - Address all feedback
   - Keep PRs focused and small
   - Rebase before merging

### Security Guidelines

#### API Keys
- Never commit API keys
- Use environment variables for CI/CD
- Document key requirements clearly
- Implement key validation

#### Data Privacy
- Handle user data responsibly
- Implement proper data encryption
- Follow iOS privacy guidelines
- Document data usage

### Performance Guidelines

#### Memory Management
- Use weak references to avoid retain cycles
- Dispose of resources properly
- Monitor memory usage during development
- Test with large conversations

#### Network Efficiency
- Implement proper caching
- Handle network failures gracefully
- Use appropriate timeouts
- Minimize API calls

### Documentation

#### Code Documentation
- Document public APIs
- Add inline comments for complex logic
- Update README for new features
- Include code examples

#### User Documentation
- Update user-facing documentation
- Include screenshots for UI changes
- Document new features clearly
- Maintain changelog

## 🐛 Reporting Issues

### Bug Report Template
```markdown
**Describe the bug**
A clear description of the bug

**To Reproduce**
Steps to reproduce the behavior

**Expected behavior**
What you expected to happen

**Screenshots**
If applicable, add screenshots

**Environment:**
- Device: [e.g. iPhone 12]
- iOS Version: [e.g. 15.0]
- App Version: [e.g. 1.0.0]

**Additional context**
Any other context about the problem
```

### Feature Request Template
```markdown
**Is your feature request related to a problem?**
A clear description of the problem

**Describe the solution you'd like**
A clear description of what you want to happen

**Describe alternatives you've considered**
Alternative solutions or features

**Additional context**
Any other context or screenshots
```

## 📞 Getting Help

- Check existing issues and documentation
- Join our community discussions
- Contact maintainers for complex questions
- Use appropriate issue labels

## 🎉 Recognition

Contributors will be recognized in:
- README contributors section
- Release notes
- Special thanks in major releases

Thank you for contributing to LAI! 🚀