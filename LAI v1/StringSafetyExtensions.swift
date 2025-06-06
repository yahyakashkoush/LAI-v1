import Foundation

// MARK: - String Safety Extensions
extension String {
    /// Safely trims characters with validation to prevent crashes from corrupted Unicode data
    func safeTrimming(charactersIn characterSet: CharacterSet) -> String {
        // First, validate that the string contains valid Unicode
        guard self.isValidUnicode else {
            print("StringSafety: Invalid Unicode detected, returning sanitized string")
            return self.sanitized
        }
        
        // Perform the trimming operation with error handling
        do {
            return self.trimmingCharacters(in: characterSet)
        } catch {
            print("StringSafety: Error during trimming: \(error)")
            return self.sanitized
        }
    }
    
    /// Checks if the string contains valid Unicode data
    var isValidUnicode: Bool {
        // Try to encode and decode the string to validate Unicode
        guard let data = self.data(using: .utf8),
              let reconstructed = String(data: data, encoding: .utf8) else {
            return false
        }
        
        // Additional validation: check for null bytes and control characters
        return !self.contains("\0") && reconstructed == self
    }
    
    /// Returns a sanitized version of the string, removing invalid characters
    var sanitized: String {
        // Remove null bytes and other problematic characters
        let cleaned = self.replacingOccurrences(of: "\0", with: "")
                         .replacingOccurrences(of: "\u{FFFD}", with: "") // Unicode replacement character
        
        // Ensure the result is valid UTF-8
        guard let data = cleaned.data(using: .utf8),
              let validString = String(data: data, encoding: .utf8) else {
            return "Invalid text content"
        }
        
        return validString
    }
    
    /// Safely trims whitespace and newlines
    var safelyTrimmed: String {
        return self.safeTrimming(charactersIn: .whitespacesAndNewlines)
    }
    
    /// Validates string length and content
    var isValidForMessage: Bool {
        guard self.isValidUnicode else { return false }
        
        let trimmed = self.safelyTrimmed
        return !trimmed.isEmpty && trimmed.count <= 100000
    }
}

// MARK: - Safe String Operations
class StringSafetyHelper {
    static func safelyTrimString(_ string: String, characterSet: CharacterSet = .whitespacesAndNewlines) -> String {
        return string.safeTrimming(charactersIn: characterSet)
    }
    
    static func validateAndSanitizeText(_ text: String) -> String {
        guard !text.isEmpty else { return text }
        
        // First sanitize, then trim
        let sanitized = text.sanitized
        return sanitized.safelyTrimmed
    }
    
    static func isStringSafeForProcessing(_ string: String) -> Bool {
        return string.isValidUnicode && string.count < 1000000 // 1MB limit
    }
}