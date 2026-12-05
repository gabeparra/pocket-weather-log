import SwiftUI
import UniformTypeIdentifiers
import WeatherCore

struct WeatherLog: View {
    @ObservedObject var model: WeatherModel
    @State private var importing = false

    var body: some View {
        NavigationStack {
            Group {
                if let bulletin = model.bulletin {
                    List {
                        Section {
                            ForEach(bulletin.stations) { station in
                                NavigationLink {
                                    StationDetail(station: station)
                                } label: {
                                    StationRow(station: station)
                                }
                                .accessibilityIdentifier("station-\(station.id)")
                            }
                        } header: {
                            Text("Stations")
                        } footer: {
                            Text("Bulletin issued \(bulletin.issuedAt.formatted(date: .abbreviated, time: .shortened)). Saved on this device.")
                        }
                    }
                } else {
                    ContentUnavailableView {
                        Label("No saved bulletin", systemImage: "cloud.sun")
                    } description: {
                        Text("Open a sample forecast or import a JSON bulletin from Files.")
                    } actions: {
                        Button("Load sample", action: model.loadSample)
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Pocket Weather")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { importing = true } label: {
                        Label("Import bulletin", systemImage: "square.and.arrow.down")
                    }
                }
            }
        }
        .tint(.teal)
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
                    .font(.title2)
                    .foregroundStyle(.teal)
                    .frame(width: 34)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(station.name).font(.headline)
                    Text(day.condition.title).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(day.highC)° / \(day.lowC)°")
                    .font(.body.monospacedDigit())
                    .accessibilityLabel("High \(day.highC), low \(day.lowC) Celsius")
            }
        }
        .padding(.vertical, 5)
    }
}

private struct StationDetail: View {
    let station: Bulletin.Station

    var body: some View {
        List {
            Section("Daily forecast · °C") {
                ForEach(station.days) { day in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(day.date)
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                        ViewThatFits(in: .horizontal) {
                            HStack {
                                condition(day)
                                Spacer(minLength: 12)
                                temperatures(day)
                            }
                            VStack(alignment: .leading) {
                                condition(day)
                                temperatures(day)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("forecast-\(day.date)")
                }
            }
        }
        .navigationTitle(station.name)
    }

    private func condition(_ day: Bulletin.Day) -> some View {
        Label(day.condition.title, systemImage: day.condition.symbol)
            .font(.headline)
    }

    private func temperatures(_ day: Bulletin.Day) -> some View {
        Text("High \(day.highC)°  Low \(day.lowC)°")
            .font(.subheadline.monospacedDigit())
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
