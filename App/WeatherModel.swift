import Foundation
import Combine
import WeatherCore

@MainActor
final class WeatherModel: ObservableObject {
    @Published private(set) var bulletin: Bulletin?
    @Published var errorMessage: String?
    private let archive: BulletinArchive

    init(file: URL) {
        archive = BulletinArchive(file: file)
        do {
            bulletin = try archive.restore()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadSample() {
        update { try archive.importSample() }
    }

    func importFile(_ url: URL) {
        let granted = url.startAccessingSecurityScopedResource()
        defer { if granted { url.stopAccessingSecurityScopedResource() } }
        update { try archive.importFile(url) }
    }

    private func update(_ action: () throws -> Bulletin) {
        do {
            bulletin = try action()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
