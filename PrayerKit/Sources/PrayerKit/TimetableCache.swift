import Foundation

public struct TimetableCache: Sendable {
    public static let appGroup = "group.com.mashoaib.miqat"
    public static let shared = TimetableCache(suiteName: appGroup)

    private static let key = "timetable"
    private static let coordinateKey = "coordinate"
    private static let appVersionKey = "timetableAppVersion"

    public static var currentAppVersion: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
    }

    private let suiteName: String
    private let appVersion: String?

    public init(suiteName: String, appVersion: String? = Self.currentAppVersion) {
        self.suiteName = suiteName
        self.appVersion = appVersion
    }

    public var wasSavedByThisAppVersion: Bool {
        appVersion != nil && defaults?.string(forKey: Self.appVersionKey) == appVersion
    }

    public func save(_ response: PrayerTimesResponse) {
        defaults?.set(try? JSONEncoder().encode(response), forKey: Self.key)
        defaults?.set(appVersion, forKey: Self.appVersionKey)
    }

    public func load() -> PrayerTimesResponse? {
        defaults?.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(PrayerTimesResponse.self, from: $0) }
    }

    public func saveCoordinate(_ coordinate: Coordinate) {
        defaults?.set(try? JSONEncoder().encode(coordinate), forKey: Self.coordinateKey)
    }

    public func loadCoordinate() -> Coordinate? {
        defaults?.data(forKey: Self.coordinateKey).flatMap { try? JSONDecoder().decode(Coordinate.self, from: $0) }
    }

    private var defaults: UserDefaults? {
        UserDefaults(suiteName: suiteName)
    }
}
