import Foundation

// MARK: - String Safety Tests
class StringSafetyTests {
    static func runTests() {
        print("=== Running String Safety Tests ===")
        
        testValidStrings()
        testInvalidStrings()
        testCorruptedUnicode()
        testLargeStrings()
        testNullBytes()
        
        print("=== String Safety Tests Completed ===")
    }
    
    private static func testValidStrings() {
        print("Testing valid strings...")
        
        let validStrings = [
            "Hello, World!",
            "This is a normal message",
            "🎉 Emojis work too! 🚀",
            "Multi\nline\ntext",
            "   Whitespace around   "
        ]
        
        for string in validStrings {
            let trimmed = string.safelyTrimmed
            let isValid = string.isValidForMessage
            print("✓ '\(string)' -> '\(trimmed)' (valid: \(isValid))")
        }
    }
    
    private static func testInvalidStrings() {
        print("Testing potentially problematic strings...")
        
        let problematicStrings = [
            "",
            "   ",
            "\n\n\n",
            String(repeating: "a", count: 200000), // Very long string
        ]
        
        for string in problematicStrings {
            let trimmed = string.safelyTrimmed
            let isValid = string.isValidForMessage
            let preview = string.count > 50 ? String(string.prefix(50)) + "..." : string
            print("⚠️ '\(preview)' -> '\(trimmed)' (valid: \(isValid))")
        }
    }
    
    private static func testCorruptedUnicode() {
        print("Testing corrupted Unicode handling...")
        
        // Create a string with null bytes
        let stringWithNull = "Hello\0World"
        let sanitized = stringWithNull.sanitized
        print("✓ Null byte test: '\(stringWithNull)' -> '\(sanitized)'")
        
        // Test Unicode replacement character
        let stringWithReplacement = "Hello\u{FFFD}World"
        let sanitizedReplacement = stringWithReplacement.sanitized
        print("✓ Replacement char test: '\(stringWithReplacement)' -> '\(sanitizedReplacement)'")
    }
    
    private static func testLargeStrings() {
        print("Testing large string handling...")
        
        let largeString = String(repeating: "This is a test message. ", count: 10000)
        let isValid = StringSafetyHelper.isStringSafeForProcessing(largeString)
        let sanitized = StringSafetyHelper.validateAndSanitizeText(largeString)
        
        print("✓ Large string (length: \(largeString.count)) valid: \(isValid)")
        print("✓ Sanitized length: \(sanitized.count)")
    }
    
    private static func testNullBytes() {
        print("Testing null byte handling...")
        
        // Create data with null bytes and convert to string
        let dataWithNulls = Data([72, 101, 108, 108, 111, 0, 87, 111, 114, 108, 100]) // "Hello\0World"
        if let stringFromData = String(data: dataWithNulls, encoding: .utf8) {
            let isValidUnicode = stringFromData.isValidUnicode
            let sanitized = stringFromData.sanitized
            print("✓ String from data with nulls: valid=\(isValidUnicode), sanitized='\(sanitized)'")
        }
    }
}

// MARK: - Message Safety Tests
class MessageSafetyTests {
    static func runTests() {
        print("=== Running Message Safety Tests ===")
        
        testMessageCreation()
        testMessageValidation()
        testMessageSanitization()
        
        print("=== Message Safety Tests Completed ===")
    }
    
    private static func testMessageCreation() {
        print("Testing message creation with various inputs...")
        
        let testInputs = [
            "Normal message",
            "   Whitespace around   ",
            "Message\0with\0nulls",
            "",
            String(repeating: "Long message ", count: 1000)
        ]
        
        for input in testInputs {
            let message = Message(text: input, isUser: true)
            let preview = input.count > 30 ? String(input.prefix(30)) + "..." : input
            print("✓ Input: '\(preview)' -> Message text: '\(message.text)' (valid: \(message.isValid))")
        }
    }
    
    private static func testMessageValidation() {
        print("Testing message validation...")
        
        let message = Message(text: "Test message", isUser: true)
        let validationIssues = message.performDeepValidation()
        
        if validationIssues.isEmpty {
            print("✓ Message validation passed")
        } else {
            print("⚠️ Message validation issues: \(validationIssues)")
        }
    }
    
    private static func testMessageSanitization() {
        print("Testing message text updates...")
        
        let message = Message(text: "Original text", isUser: true)
        message.updateText("Updated\0text\0with\0nulls")
        
        print("✓ Message text after update: '\(message.text)'")
        print("✓ Message is valid: \(message.isValid)")
    }
}

// MARK: - Test Runner
extension StringSafetyHelper {
    static func runAllTests() {
        StringSafetyTests.runTests()
        MessageSafetyTests.runTests()
    }
}