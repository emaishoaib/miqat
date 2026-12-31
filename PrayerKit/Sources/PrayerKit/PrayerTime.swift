import Foundation

public struct PrayerTime: Codable, Hashable, Sendable {
    public let prayer: Prayer
    public let begins: Date
    public let jamaat: Date?
    public let khutbah: Date?

    public init(prayer: Prayer, begins: Date, jamaat: Date? = nil, khutbah: Date? = nil) {
        self.prayer = prayer
        self.begins = begins
        self.jamaat = jamaat
        self.khutbah = khutbah
    }

    public var name: String {
        khutbah == nil ? prayer.name : "Khutbah"
    }
}
