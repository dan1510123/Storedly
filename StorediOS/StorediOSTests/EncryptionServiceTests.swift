import XCTest
@testable import StorediOS

final class EncryptionServiceTests: XCTestCase {

    func testRoundTrip() throws {
        let original = "4111111111111111"
        let encrypted = try EncryptionService.encrypt(original)
        let decrypted = try EncryptionService.decrypt(encrypted)
        XCTAssertEqual(decrypted, original)
    }

    func testCiphertextDiffersFromPlaintext() throws {
        let original = "1234"
        let encrypted = try EncryptionService.encrypt(original)
        XCTAssertNotEqual(encrypted, Data(original.utf8))
    }

    func testTamperDetectionThrows() throws {
        let encrypted = try EncryptionService.encrypt("secret")
        var tampered = encrypted
        tampered[tampered.startIndex] ^= 0xFF
        XCTAssertThrowsError(try EncryptionService.decrypt(tampered))
    }

    func testEmptyStringRoundTrip() throws {
        let encrypted = try EncryptionService.encrypt("")
        let decrypted = try EncryptionService.decrypt(encrypted)
        XCTAssertEqual(decrypted, "")
    }

    func testUnicodeRoundTrip() throws {
        let original = "日本語テスト"
        let encrypted = try EncryptionService.encrypt(original)
        let decrypted = try EncryptionService.decrypt(encrypted)
        XCTAssertEqual(decrypted, original)
    }
}
