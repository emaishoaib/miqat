import Foundation
import Testing
@testable import PrayerKit

struct ServerPrayerTimesProviderTests {
    let body = Data("""
    {
      "version": "masjid:3",
      "mosque": {
        "id": "masjid",
        "name": "Masjid Solihull",
        "address": "1 High Street, Solihull",
        "latitude": 52.4118,
        "longitude": -1.7776,
        "distance_meters": 120.5
      },
      "time_zone": "Europe/London",
      "days": [
        {
          "date": "2027-06-01",
          "times": [
            {"prayer": "fajr", "begins": "2027-06-01T03:00:00+01:00", "jamaat": "2027-06-01T03:30:00+01:00"},
            {"prayer": "sunrise", "begins": "2027-06-01T04:50:00+01:00", "jamaat": null}
          ]
        }
      ]
    }
    """.utf8)

    @Test func readsTheMosqueAndItsDistance() throws {
        let response = try #require(try ServerPrayerTimesProvider.response(from: body, statusCode: 200))

        guard case let .mosque(mosque, distance) = response.source else {
            Issue.record("Expected a mosque source")
            return
        }
        #expect(mosque.id == "masjid")
        #expect(mosque.name == "Masjid Solihull")
        #expect(distance == 120.5)
    }

    @Test func readsTheMosqueWebsite() throws {
        let websiteBody = Data("""
        {
          "version": "masjid:3",
          "mosque": {
            "id": "masjid",
            "name": "Masjid Solihull",
            "address": "1 High Street, Solihull",
            "website": "https://example.org/",
            "latitude": 52.4118,
            "longitude": -1.7776,
            "distance_meters": 120.5
          },
          "time_zone": "Europe/London",
          "days": []
        }
        """.utf8)

        let response = try #require(try ServerPrayerTimesProvider.response(from: websiteBody, statusCode: 200))

        guard case let .mosque(mosque, _) = response.source else {
            Issue.record("Expected a mosque source")
            return
        }
        #expect(mosque.website == URL(string: "https://example.org/"))
    }

    @Test func readsAMosqueWithoutAWebsite() throws {
        let response = try #require(try ServerPrayerTimesProvider.response(from: body, statusCode: 200))

        guard case let .mosque(mosque, _) = response.source else {
            Issue.record("Expected a mosque source")
            return
        }
        #expect(mosque.website == nil)
    }

    @Test func readsTheTimetableVersion() throws {
        let response = try #require(try ServerPrayerTimesProvider.response(from: body, statusCode: 200))

        #expect(response.version == "masjid:3")
    }

    @Test func returnsNothingWhenTheTimetableIsUnchanged() throws {
        #expect(try ServerPrayerTimesProvider.response(from: Data(), statusCode: 304) == nil)
    }

    @Test func readsEachDayStartingAtLocalMidnight() throws {
        let response = try #require(try ServerPrayerTimesProvider.response(from: body, statusCode: 200))
        let day = try #require(response.days.first)

        #expect(day.date == ISO8601DateFormatter().date(from: "2027-05-31T23:00:00Z"))
        #expect(day.times.map(\.prayer) == [.fajr, .sunrise])
        #expect(day.times[0].begins == ISO8601DateFormatter().date(from: "2027-06-01T02:00:00Z"))
        #expect(day.times[1].jamaat == nil)
    }

    @Test func readsTheCityWhenTheTimesAreCalculatedForIt() throws {
        let cityBody = Data("""
        {
          "version": "place-solihull:1",
          "mosque": null,
          "city": {"id": "place-solihull", "name": "Solihull"},
          "time_zone": "Europe/London",
          "days": [
            {
              "date": "2027-06-01",
              "times": [{"prayer": "fajr", "begins": "2027-06-01T03:00:00+01:00", "jamaat": null}]
            }
          ]
        }
        """.utf8)

        let response = try #require(try ServerPrayerTimesProvider.response(from: cityBody, statusCode: 200))

        #expect(response.source == .city(name: "Solihull"))
        #expect(response.days.first?.times.first?.jamaat == nil)
    }

    @Test func readsHowTheCityTimesAreCalculated() throws {
        let cityBody = Data("""
        {
          "version": "place-solihull:1",
          "mosque": null,
          "city": {"id": "place-solihull", "name": "Solihull", "method": "Moonsighting Committee Worldwide", "asr_school": "Hanafi"},
          "time_zone": "Europe/London",
          "days": []
        }
        """.utf8)

        let response = try #require(try ServerPrayerTimesProvider.response(from: cityBody, statusCode: 200))

        #expect(response.source == .city(name: "Solihull", method: "Moonsighting Committee Worldwide", asrSchool: "Hanafi"))
    }

    @Test func showsTheKhutbahInPlaceOfFridaysDhuhr() throws {
        let fridayBody = Data("""
        {
          "version": "masjid:3",
          "city": {"id": "solihull", "name": "Solihull"},
          "time_zone": "Europe/London",
          "days": [
            {
              "date": "2027-06-04",
              "times": [
                {"prayer": "dhuhr", "begins": "2027-06-04T13:06:00+01:00", "jamaat": "2027-06-04T13:30:00+01:00", "khutbah": "2027-06-04T13:20:00+01:00"}
              ]
            }
          ]
        }
        """.utf8)

        let response = try #require(try ServerPrayerTimesProvider.response(from: fridayBody, statusCode: 200))

        let dhuhr = try #require(response.days.first?.time(for: .dhuhr))
        let khutbah = try Date("2027-06-04T12:20:00Z", strategy: .iso8601)
        #expect(dhuhr.name == "Khutbah")
        #expect(dhuhr.khutbah == khutbah)
        #expect(dhuhr.begins == khutbah)
        #expect(dhuhr.jamaat == nil)
    }

    @Test func showsDhuhrOnAFridayWithoutAKhutbah() throws {
        let fridayBody = Data("""
        {
          "version": "masjid:3",
          "city": {"id": "solihull", "name": "Solihull"},
          "time_zone": "Europe/London",
          "days": [
            {
              "date": "2027-06-04",
              "times": [
                {"prayer": "dhuhr", "begins": "2027-06-04T13:06:00+01:00", "jamaat": "2027-06-04T13:30:00+01:00", "khutbah": null}
              ]
            }
          ]
        }
        """.utf8)

        let response = try #require(try ServerPrayerTimesProvider.response(from: fridayBody, statusCode: 200))

        let dhuhr = try #require(response.days.first?.time(for: .dhuhr))
        #expect(dhuhr.name == "Dhuhr")
        #expect(dhuhr.begins == (try Date("2027-06-04T12:06:00Z", strategy: .iso8601)))
        #expect(dhuhr.jamaat == (try Date("2027-06-04T12:30:00Z", strategy: .iso8601)))
    }

    @Test func readsAPrayerTimeWithoutAKhutbah() throws {
        let response = try #require(try ServerPrayerTimesProvider.response(from: body, statusCode: 200))

        let fajr = try #require(response.days.first?.time(for: .fajr))
        #expect(fajr.khutbah == nil)
    }

    @Test func readsTheNearbyMosqueWithTheCityTimes() throws {
        let cityBody = Data("""
        {
          "version": "place-solihull:1+nearby:masjid:abc",
          "mosque": null,
          "city": {"id": "place-solihull", "name": "Solihull"},
          "nearby_mosque": {"id": "masjid", "name": "Masjid Solihull", "website": "https://example.org/"},
          "time_zone": "Europe/London",
          "days": []
        }
        """.utf8)

        let response = try #require(try ServerPrayerTimesProvider.response(from: cityBody, statusCode: 200))

        #expect(response.nearbyMosque == NearbyMosque(id: "masjid", name: "Masjid Solihull", website: URL(string: "https://example.org/")!))
    }

    @Test func readsATimetableWithoutANearbyMosque() throws {
        let response = try #require(try ServerPrayerTimesProvider.response(from: body, statusCode: 200))

        #expect(response.nearbyMosque == nil)
    }

    @Test func readsTheSourceOfEachDay() throws {
        let mixedBody = Data("""
        {
          "version": "masjid:3+place-solihull:1",
          "mosque": null,
          "city": {"id": "place-solihull", "name": "Solihull"},
          "time_zone": "Europe/London",
          "days": [
            {
              "date": "2027-06-01",
              "mosque": {
                "id": "masjid",
                "name": "Masjid Solihull",
                "address": "1 High Street, Solihull",
                "latitude": 52.4118,
                "longitude": -1.7776,
                "distance_meters": 120.5
              },
              "city": null,
              "times": []
            },
            {
              "date": "2027-06-02",
              "mosque": null,
              "city": {"id": "place-solihull", "name": "Solihull"},
              "times": []
            }
          ]
        }
        """.utf8)

        let response = try #require(try ServerPrayerTimesProvider.response(from: mixedBody, statusCode: 200))

        #expect(response.source == .city(name: "Solihull"))
        guard case let .mosque(mosque, distance) = response.days[0].source else {
            Issue.record("Expected a mosque source")
            return
        }
        #expect(mosque.id == "masjid")
        #expect(distance == 120.5)
        #expect(response.days[1].source == .city(name: "Solihull"))
    }

    @Test func readsADayThatDoesNotNameItsSource() throws {
        let response = try #require(try ServerPrayerTimesProvider.response(from: body, statusCode: 200))

        #expect(response.days.first?.source == nil)
    }

    @Test func reportsUnavailableWhenTheServerHasNoTimes() {
        #expect(throws: PrayerTimesError.unavailable) {
            try ServerPrayerTimesProvider.response(from: Data(), statusCode: 404)
        }
    }

    @Test func reportsOtherServerFailures() {
        #expect(throws: PrayerTimesError.server(statusCode: 500)) {
            try ServerPrayerTimesProvider.response(from: Data(), statusCode: 500)
        }
    }
}
