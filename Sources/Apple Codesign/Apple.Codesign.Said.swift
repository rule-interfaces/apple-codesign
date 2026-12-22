public import Process
public import Process_Interface

extension Apple.Codesign {
    public struct Said: Sendable, Equatable {
        public let status: Process.Status

        public let bytes: [Swift.UInt8]

        public let output: Swift.String

        public let error: Swift.String

        public init(status: Process.Status, output bytes: [Swift.UInt8], error: [Swift.UInt8]) {
            self.status = status
            self.bytes = bytes
            self.output = Swift.String(decoding: bytes, as: Swift.UTF8.self)
            self.error = Swift.String(decoding: error, as: Swift.UTF8.self)
        }
    }
}

extension Apple.Codesign.Said {
    public init(_ running: Process.Running, _ arguments: [Swift.String]) {
        let configuration = Process.Spawn.Configuration(
            executable: arguments[0],
            arguments: Swift.Array(arguments.dropFirst()),
            stdout: .pipe,
            stderr: .pipe
        )
        do throws(Process.Error) {
            let ran = try running(configuration)
            self.init(status: ran.status, output: ran.stdout ?? [], error: ran.stderr ?? [])
        } catch {
            self.init(status: .exited(code: -1), output: [], error: Swift.Array("\(arguments[0]) could not start: \(error)".utf8))
        }
    }

    public func succeeded(_ refusal: Swift.String) throws(Apple.Codesign.Failure) {
        guard status != .exited(code: 0) else { return }
        let said = (error + output).split(separator: "\n").suffix(15).joined(separator: "\n")
        throw .init(said.isEmpty ? refusal : "\(refusal):\n\(said)")
    }
}

extension Apple.Codesign.Said: Swift.Hashable {}
