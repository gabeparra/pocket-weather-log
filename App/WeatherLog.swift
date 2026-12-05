import SwiftUI
import UniformTypeIdentifiers
import WeatherCore

private enum Desk {
    static let background = Color(red: 0.035, green: 0.039, blue: 0.051)
    static let panel = Color(red: 0.082, green: 0.094, blue: 0.125)
    static let blue = Color(red: 0.45, green: 0.79, blue: 0.95)
}

struct WeatherLog: View {
    @ObservedObject var model: WeatherModel
    @State private var importing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let bulletin = model.bulletin {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Saved bulletin", systemImage: "internaldrive")
                                .font(.subheadline.monospaced())
                                .foregroundStyle(Desk.blue)
                            Text(bulletin.issuedAt.formatted(date: .long, time: .omitted))
                                .font(.title2.bold())
                            Text("Issued \(bulletin.issuedAt.formatted(date: .omitted, time: .shortened)) · \(bulletin.stations.count) stations")
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                        .background(Desk.panel, in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Stations").font(.headline)
                            ForEach(bulletin.stations) { station in
                                NavigationLink {
                                    StationDetail(station: station)
                                } label: {
                                    StationRow(station: station)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("station-\(station.id)")
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 14) {
                            Image(systemName: "cloud.sun")
                                .font(.system(size: 44, weight: .light)).foregroundStyle(Desk.blue)
                                .accessibilityHidden(true)
                            Text("No saved bulletin").font(.title2.bold())
                            Text("Load the three-station sample, or import a JSON bulletin from Files.")
                                .foregroundStyle(.secondary)
                            Button("Load sample", action: model.loadSample)
                                .buttonStyle(.borderedProminent)
                                .foregroundStyle(Desk.background)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20)
                        .background(Desk.panel, in: RoundedRectangle(cornerRadius: 10))
                    }
                    Link(destination: URL(string: "https://gabrielparra.dev")!) {
                        Label("Gabriel Parra", systemImage: "arrow.up.right")
                            .font(.footnote.monospaced())
                    }
                    .accessibilityLabel("Gabriel Parra’s portfolio")
                }
                .padding(.horizontal, 18).padding(.vertical, 12)
            }
            .background(Desk.background)
            .navigationTitle("Pocket Weather")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { importing = true } label: {
                        Label("Import bulletin", systemImage: "square.and.arrow.down")
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(Desk.blue)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let file): model.importFile(file)
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled {
                    model.errorMessage = error.localizedDescription
                }
            }
        }
        .alert("Bulletin unavailable", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )) {
            Button("OK") { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}

private struct StationRow: View {
    let station: Bulletin.Station

    var body: some View {
        HStack(spacing: 14) {
            if let day = station.days.first {
                Image(systemName: day.condition.symbol)
                    .font(.title2).foregroundStyle(Desk.blue).frame(width: 32)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(station.id).font(.caption.monospaced()).foregroundStyle(Desk.blue)
                    Text(station.name).font(.headline)
                    Text(day.condition.title).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Text("\(day.highC)° / \(day.lowC)°")
                    .font(.callout.monospacedDigit())
                    .accessibilityLabel("High \(day.highC), low \(day.lowC) Celsius")
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(14)
        .background(Desk.panel, in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
    }
}

private struct StationDetail: View {
    let station: Bulletin.Station

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("\(station.id) / Daily forecast · °C")
                    .font(.subheadline.monospaced()).foregroundStyle(Desk.blue)
                ForEach(station.days) { day in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(day.date).font(.subheadline.monospaced()).foregroundStyle(.secondary)
                        Label(day.condition.title, systemImage: day.condition.symbol).font(.headline)
                        Text("Low \(day.lowC)°   High \(day.highC)°").font(.body.monospacedDigit())
                        TemperatureRange(day: day, days: station.days)
                    }
                    .padding(16)
                    .background(Desk.panel, in: RoundedRectangle(cornerRadius: 8))
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("forecast-\(day.date)")
                }
            }
            .padding(18)
        }
        .background(Desk.background)
        .navigationTitle(station.name)
    }
}

private struct TemperatureRange: View {
    let day: Bulletin.Day
    let days: [Bulletin.Day]

    var body: some View {
        let low = days.map(\.lowC).min() ?? day.lowC
        let high = days.map(\.highC).max() ?? day.highC
        GeometryReader { geometry in
            let width = geometry.size.width
            let scale = max(0, width - 4) / CGFloat(max(1, high - low))
            ZStack(alignment: .leading) {
                Capsule().fill(Color.secondary.opacity(0.25))
                Capsule().fill(Desk.blue)
                    .frame(width: 4 + CGFloat(day.highC - day.lowC) * scale)
                    .offset(x: CGFloat(day.lowC - low) * scale)
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}

private extension Bulletin.Condition {
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .clear: "sun.max"
        case .clouds: "cloud"
        case .rain: "cloud.rain"
        case .fog: "cloud.fog"
        }
    }
}
