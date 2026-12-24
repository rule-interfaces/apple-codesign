import IETF_RFC_5280
import IETF_RFC_7468
import ISO_8601_1
import ISO_8825_1
public import Time

extension Apple.Codesign {
    public struct Identity: Sendable, Equatable {
        public let name: Swift.String

        public let team: Swift.String

        public let expiry: Time.Instant?

        public init(name: Swift.String, team: Swift.String, expiry: Time.Instant?) {
            self.name = name
            self.team = team
            self.expiry = expiry
        }
    }
}

extension Apple.Codesign.Identity {
    public static func listed(_ text: Swift.String) -> [(hash: Swift.String, name: Swift.String, team: Swift.String)] {
        text.split(separator: "\n").compactMap { line in
            guard let match = line.firstMatch(of: /^\s*\d+\) ([0-9A-F]{40}) "([^"]*\(([A-Z0-9]{10})\))"$/) else { return nil }
            return (Swift.String(match.output.1), Swift.String(match.output.2), Swift.String(match.output.3))
        }
    }

    public static func expiry(of hash: Swift.String, in text: Swift.String) -> Time.Instant? {
        let parts = text.split(separator: "SHA-1 hash: ", omittingEmptySubsequences: true)
        guard let part = parts.first(where: { $0.hasPrefix(hash) }) else { return nil }
        do {
            let messages = try [IETF.RFC.`7468`.Message](ascii: part.drop { $0 != "-" })
            guard let message = messages.first(where: { $0.label == .certificate }) else { return nil }
            let certificate = try IETF.RFC.`5280`.Certificate(derEncoded: message.contents)
            return instant(certificate.tbsCertificate.validity.notAfter)
        } catch {
            return nil
        }
    }

    static func instant(_ time: IETF.RFC.`5280`.Time) -> Time.Instant? {
        do throws(ISO.`8601`.`1`.CalendarDate.Error) {
            let days = try ISO.`8601`.`1`.CalendarDate(year: time.year, month: time.month, day: time.day).daysSinceUnixEpoch
            let seconds = Swift.Int64(days) * 86_400 + Swift.Int64(time.hours * 3_600 + time.minutes * 60 + time.seconds)
            return Time.Instant(secondsSinceUnixEpoch: seconds)
        } catch {
            return nil
        }
    }
}

extension Apple.Codesign.Identity: Swift.Hashable {}
