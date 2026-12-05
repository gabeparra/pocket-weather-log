import Foundation

/// One local writer. Validate the entire issue before replacing the saved bulletin.
public struct BulletinArchive: Sendable {
    public static let byteLimit = 64 * 1024
    public let file: URL

    public init(file: URL) {
        self.file = file
    }

    public func restore() throws -> Bulletin? {
        do {
            return try Bulletin.decode(Self.read(file))
        } catch let error as CocoaError where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile {
            return nil
        }
    }

    public func importFile(_ source: URL) throws -> Bulletin {
        try save(Self.read(source))
    }

    public func importSample() throws -> Bulletin {
        guard let source = Bundle.module.url(forResource: "SampleBulletin", withExtension: "json") else {
            throw BulletinError.missingSample
        }
        return try importFile(source)
    }

    @discardableResult
    public func save(_ data: Data) throws -> Bulletin {
        let incoming = try Bulletin.decode(data)
        let existing: Bulletin?
        do {
            existing = try restore()
        } catch is BulletinError {
            // An explicit valid import can repair an unreadable bulletin.
            existing = nil
        }
        if let existing {
            guard incoming.issuedAt >= existing.issuedAt else { throw BulletinError.olderIssue }
            if incoming.issuedAt == existing.issuedAt {
                guard incoming == existing else { throw BulletinError.conflictingIssue }
                return existing
            }
        }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try data.write(to: file, options: .atomic)
        return incoming
    }

    private static func read(_ url: URL) throws -> Data {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var data = Data()
        while let chunk = try handle.read(upToCount: byteLimit + 1 - data.count), !chunk.isEmpty {
            data.append(chunk)
            if data.count > byteLimit { throw BulletinError.tooLarge }
        }
        return data
    }
}
