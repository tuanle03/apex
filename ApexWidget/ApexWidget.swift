//
//  ApexWidget.swift
//  ApexWidget
//
//  Created by Tuan Le on 21/5/26.
//

import WidgetKit
import SwiftUI
import MapKit

// MARK: - Colours

private enum W {
    static let red    = Color(red: 0.882, green: 0.024, blue: 0.0)
    static let bg     = Color(red: 0.06,  green: 0.06,  blue: 0.07)
    static let subtle = Color.white.opacity(0.50)
    static let dim    = Color.white.opacity(0.14)
}

// MARK: - Weather

struct WeatherInfo {
    let celsius: Int
    let sfSymbol: String
}

private enum WeatherFetcher {
    private struct WttrResponse: Decodable {
        let currentCondition: [WttrCondition]
        enum CodingKeys: String, CodingKey { case currentCondition = "current_condition" }
    }
    private struct WttrCondition: Decodable {
        let tempC: String
        let weatherCode: String
        enum CodingKeys: String, CodingKey { case tempC = "temp_C"; case weatherCode }
    }

    static func fetch(city: String) async -> WeatherInfo? {
        let encoded = city.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? city
        guard let url = URL(string: "https://wttr.in/\(encoded)?format=j1"),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let resp = try? JSONDecoder().decode(WttrResponse.self, from: data),
              let cond = resp.currentCondition.first,
              let temp = Int(cond.tempC),
              let code = Int(cond.weatherCode)
        else { return nil }
        return WeatherInfo(celsius: temp, sfSymbol: sfSymbol(for: code))
    }

    private static func sfSymbol(for code: Int) -> String {
        switch code {
        case 113:                               return "sun.max.fill"
        case 116:                               return "cloud.sun.fill"
        case 119, 122:                          return "cloud.fill"
        case 143, 248, 260:                     return "cloud.fog.fill"
        case 200, 386, 389, 392, 395:           return "cloud.bolt.rain.fill"
        case 179, 227, 230, 323...338:          return "cloud.snow.fill"
        case 182, 185, 281, 284, 362, 365, 374, 377: return "cloud.sleet.fill"
        default:                                return "cloud.rain.fill"
        }
    }
}

// MARK: - Satellite map snapshot

private enum MapFetcher {
    static func snapshot(circuitId: String) async -> UIImage? {
        guard let coord = coords[circuitId] else { return nil }
        let options = MKMapSnapshotter.Options()
        options.region = MKCoordinateRegion(
            center: coord, latitudinalMeters: 2800, longitudinalMeters: 2800)
        options.mapType = .satellite
        options.size = CGSize(width: 180, height: 130)
        options.scale = 2
        return try? await MKMapSnapshotter(options: options).start().image
    }

    private static let coords: [String: CLLocationCoordinate2D] = [
        "albert_park":   .init(latitude: -37.8497, longitude: 144.9680),
        "americas":      .init(latitude:  30.1328, longitude: -97.6411),
        "bahrain":       .init(latitude:  26.0325, longitude:  50.5106),
        "baku":          .init(latitude:  40.3724, longitude:  49.8533),
        "catalunya":     .init(latitude:  41.5700, longitude:   2.2611),
        "hungaroring":   .init(latitude:  47.5789, longitude:  19.2486),
        "imola":         .init(latitude:  44.3439, longitude:  11.7167),
        "interlagos":    .init(latitude: -23.7036, longitude: -46.6997),
        "jeddah":        .init(latitude:  21.6319, longitude:  39.1044),
        "losail":        .init(latitude:  25.4900, longitude:  51.4542),
        "marina_bay":    .init(latitude:   1.2914, longitude: 103.8640),
        "miami":         .init(latitude:  25.9581, longitude: -80.2389),
        "monaco":        .init(latitude:  43.7347, longitude:   7.4208),
        "monza":         .init(latitude:  45.6156, longitude:   9.2811),
        "red_bull_ring": .init(latitude:  47.2197, longitude:  14.7647),
        "rodriguez":     .init(latitude:  19.4042, longitude: -99.0908),
        "shanghai":      .init(latitude:  31.3389, longitude: 121.2200),
        "silverstone":   .init(latitude:  52.0786, longitude:  -1.0169),
        "spa":           .init(latitude:  50.4372, longitude:   5.9714),
        "suzuka":        .init(latitude:  34.8431, longitude: 136.5406),
        "vegas":         .init(latitude:  36.1147, longitude: -115.1728),
        "villeneuve":    .init(latitude:  45.5000, longitude: -73.5228),
        "yas_marina":    .init(latitude:  24.4672, longitude:  54.6031),
        "zandvoort":     .init(latitude:  52.3888, longitude:   4.5409)
    ]
}

// MARK: - Circuit fetcher

private enum WidgetCircuit {
    struct GeoCollection: Decodable { let features: [GeoFeature] }
    struct GeoFeature:    Decodable { let geometry: GeoGeometry }
    struct GeoGeometry:   Decodable { let coordinates: [[Double]] }

    static func fetchCoords(circuitId: String) async -> [CGPoint] {
        guard let file = urlMap[circuitId],
              let url  = URL(string: "https://raw.githubusercontent.com/bacinger/f1-circuits/master/circuits/\(file).geojson"),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let geo  = try? JSONDecoder().decode(GeoCollection.self, from: data),
              let raw  = geo.features.first?.geometry.coordinates
        else { return [] }
        return raw.map { CGPoint(x: $0[0], y: $0[1]) }
    }

    private static let urlMap: [String: String] = [
        "albert_park":"au-1953","americas":"us-2012","bahrain":"bh-2002","baku":"az-2016",
        "catalunya":"es-1991","hungaroring":"hu-1986","imola":"it-1953","interlagos":"br-1977",
        "jeddah":"sa-2021","losail":"qa-2004","marina_bay":"sg-2008","miami":"us-2022",
        "monaco":"mc-1929","monza":"it-1922","red_bull_ring":"at-1969","ricard":"fr-1969",
        "rodriguez":"mx-1962","shanghai":"cn-2004","silverstone":"gb-1948","spa":"be-1925",
        "suzuka":"jp-1962","vegas":"us-2023","villeneuve":"ca-1978","yas_marina":"ae-2009",
        "zandvoort":"nl-1948"
    ]
}

// MARK: - Track Shape

private struct TrackShape: Shape {
    let points: [CGPoint]
    func path(in rect: CGRect) -> Path {
        guard points.count > 1 else { return Path() }
        let xs = points.map(\.x), ys = points.map(\.y)
        guard let x0 = xs.min(), let x1 = xs.max(),
              let y0 = ys.min(), let y1 = ys.max() else { return Path() }
        let dx = max(x1-x0,1e-6), dy = max(y1-y0,1e-6)
        let pad: CGFloat = 4
        let aw = max(rect.width-pad*2,1), ah = max(rect.height-pad*2,1)
        let sc = min(aw/dx, ah/dy)
        let ox = rect.minX + pad + (aw-dx*sc)/2
        let oy = rect.minY + pad + (ah-dy*sc)/2
        func map(_ p: CGPoint) -> CGPoint { CGPoint(x: ox+(p.x-x0)*sc, y: oy+(dy*sc-(p.y-y0)*sc)) }
        var path = Path()
        path.move(to: map(points[0]))
        for p in points.dropFirst() { path.addLine(to: map(p)) }
        return path
    }
}

// MARK: - Entry

struct ApexEntry: TimelineEntry {
    let date: Date
    let snapshot: F1Snapshot
    let circuitCoords: [CGPoint]
    let mapImage: UIImage?
    let weather: WeatherInfo?
}

// MARK: - Provider

struct ApexProvider: TimelineProvider {
    func placeholder(in context: Context) -> ApexEntry {
        ApexEntry(date: .now, snapshot: .placeholder, circuitCoords: [], mapImage: nil, weather: nil)
    }
    func getSnapshot(in context: Context, completion: @escaping (ApexEntry) -> Void) {
        Task {
            let snap = (try? await F1API.fetchSnapshot()) ?? .placeholder
            async let c = circuitCoords(snap); async let m = mapImage(snap); async let w = weather(snap)
            completion(ApexEntry(date: .now, snapshot: snap,
                                 circuitCoords: await c, mapImage: await m, weather: await w))
        }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ApexEntry>) -> Void) {
        Task {
            let snap = (try? await F1API.fetchSnapshot()) ?? .placeholder
            async let c = circuitCoords(snap); async let m = mapImage(snap); async let w = weather(snap)
            let entry = ApexEntry(date: .now, snapshot: snap,
                                  circuitCoords: await c, mapImage: await m, weather: await w)
            let refresh = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now
            completion(Timeline(entries: [entry], policy: .after(refresh)))
        }
    }
    private func circuitCoords(_ snap: F1Snapshot) async -> [CGPoint] {
        guard let w = snap.upcomingWeekend() else { return [] }
        return await WidgetCircuit.fetchCoords(circuitId: w.circuitId)
    }
    private func mapImage(_ snap: F1Snapshot) async -> UIImage? {
        guard let w = snap.upcomingWeekend() else { return nil }
        return await MapFetcher.snapshot(circuitId: w.circuitId)
    }
    private func weather(_ snap: F1Snapshot) async -> WeatherInfo? {
        guard let w = snap.upcomingWeekend() else { return nil }
        return await WeatherFetcher.fetch(city: w.locality)
    }
}

// MARK: - Router

struct ApexWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    let entry: ApexEntry
    var body: some View {
        switch family {
        case .systemSmall:              ApexSmallView(entry: entry)
        case .systemLarge:              ApexLargeView(entry: entry)
        case .accessoryRectangular:     AccessoryRectangularView(entry: entry)
        case .accessoryInline:          AccessoryInlineView(entry: entry)
        default:                        ApexMediumView(entry: entry)
        }
    }
}

// MARK: - Helpers (shared)

private var f1Badge: some View {
    HStack(spacing: 4) {
        Circle().fill(W.red).frame(width: 6, height: 6)
        Text("FORMULA 1")
            .font(.system(size: 7, weight: .heavy)).foregroundStyle(W.red).kerning(0.8)
    }
}

private func countdownParts(to target: Date, from now: Date) -> (String, String) {
    let diff = max(0, target.timeIntervalSince(now))
    let mins  = Int(diff / 60)
    let hours = mins / 60
    if hours >= 1 { return ("\(hours)", hours == 1 ? "HOUR" : "HOURS") }
    return ("\(mins)", mins == 1 ? "MIN" : "MINS")
}

// MARK: - Small Widget

private struct ApexSmallView: View {
    let entry: ApexEntry
    var body: some View {
        let w = entry.snapshot.upcomingWeekend(now: entry.date)
        VStack(alignment: .leading, spacing: 0) {
            f1Badge.padding(.bottom, 6)
            if let w {
                Text(w.countryFlag).font(.system(size: 28)).padding(.bottom, 2)
                Text(w.name.replacingOccurrences(of: "Grand Prix", with: "GP"))
                    .font(.system(size: 12, weight: .bold)).lineLimit(2)
                Text("Round \(w.round)").font(.system(size: 9)).foregroundStyle(W.subtle)
                Spacer(minLength: 6)
                Divider().background(W.dim)
                if let next = w.nextSession(after: entry.date) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(next.kind.rawValue.uppercased())
                            .font(.system(size: 8, weight: .semibold)).foregroundStyle(W.subtle)
                        // Live countdown timer (auto-updates every second)
                        Text(next.start, style: .timer)
                            .font(.system(size: 16, weight: .black).monospacedDigit())
                            .foregroundStyle(W.red)
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }.padding(.top, 5)
                } else {
                    Text("Weekend complete").font(.caption2).foregroundStyle(W.subtle).padding(.top, 5)
                }
            } else {
                Spacer()
                Text("No upcoming\nrace").font(.caption).foregroundStyle(W.subtle)
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(14)
        .containerBackground(W.bg, for: .widget)
    }
}

// MARK: - Medium Widget

private struct ApexMediumView: View {
    let entry: ApexEntry

    var body: some View {
        let w = entry.snapshot.upcomingWeekend(now: entry.date)
        HStack(alignment: .top, spacing: 0) {
            leftPanel(w)
            Rectangle().fill(W.dim).frame(width: 0.5)
            rightPanel(w)
        }
        .containerBackground(W.bg, for: .widget)
    }

    @ViewBuilder
    private func leftPanel(_ w: RaceWeekend?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            f1Badge.padding(.bottom, 8)
            if let w {
                HStack(alignment: .center, spacing: 6) {
                    Text(w.countryFlag).font(.system(size: 20))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(w.name.replacingOccurrences(of: "Grand Prix", with: "GP"))
                            .font(.system(size: 13, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.8)
                        Text(w.locality).font(.system(size: 9)).foregroundStyle(W.subtle)
                    }
                }.layoutPriority(1)

                Group {
                    if !entry.circuitCoords.isEmpty {
                        TrackShape(points: entry.circuitCoords)
                            .stroke(W.red, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    } else { Color.clear }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity).padding(.top, 6).layoutPriority(-1)

                if let next = w.nextSession(after: entry.date) {
                    let (num, unit) = countdownParts(to: next.start, from: entry.date)
                    Text("\(num) \(unit)")
                        .font(.system(size: 9, weight: .black)).foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(W.red))
                        .frame(maxWidth: .infinity, alignment: .center).padding(.top, 4)
                        .layoutPriority(1)
                } else {
                    Text("FINISHED").font(.system(size: 9, weight: .black)).foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(W.subtle))
                        .frame(maxWidth: .infinity, alignment: .center).padding(.top, 4)
                        .layoutPriority(1)
                }
            } else {
                Spacer()
                Text("No race").font(.caption).foregroundStyle(W.subtle)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.horizontal, 12).padding(.vertical, 12)
    }

    @ViewBuilder
    private func rightPanel(_ w: RaceWeekend?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let w {
                let nextSession = w.nextSession(after: entry.date)
                let groups = dayGroups(w.sessions)
                ForEach(groups, id: \.label) { group in
                    let allPast = group.sessions.allSatisfy { $0.start < entry.date }
                    Text(group.label)
                        .font(.system(size: 7.5, weight: .semibold))
                        .foregroundStyle(allPast ? W.dim : W.subtle)
                        .padding(.top, group.label == groups.first?.label ? 0 : 5).padding(.bottom, 2)
                    ForEach(group.sessions) { s in
                        sessionRow(s, isNext: s.id == nextSession?.id, isPast: s.start < entry.date)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.horizontal, 10).padding(.vertical, 12)
    }

    private func sessionRow(_ s: RaceSession, isNext: Bool, isPast: Bool) -> some View {
        HStack(spacing: 0) {
            Group {
                if isNext {
                    RoundedRectangle(cornerRadius: 1).fill(W.red).frame(width: 2, height: 12)
                } else if isPast {
                    Image(systemName: "checkmark").font(.system(size: 7, weight: .bold))
                        .foregroundStyle(W.dim).frame(width: 2, alignment: .center)
                } else { Color.clear.frame(width: 2) }
            }.padding(.trailing, 4)
            Text(s.kind.rawValue.uppercased())
                .font(.system(size: isPast ? 9 : isNext ? 10 : 9.5,
                              weight: isNext ? .black : isPast ? .regular : .medium))
                .foregroundStyle(isPast ? W.dim : isNext ? .white : W.subtle)
                .strikethrough(isPast, color: W.dim)
            Spacer(minLength: 4)
            Text(s.start.formatted(date: .omitted, time: .shortened))
                .font(.system(size: 9.5, weight: isNext ? .bold : .regular).monospacedDigit())
                .foregroundStyle(isPast ? W.dim : isNext ? W.red : W.subtle)
        }.padding(.vertical, 2)
    }

    private struct DayGroup { let label: String; let sessions: [RaceSession] }
    private func dayGroups(_ sessions: [RaceSession]) -> [DayGroup] {
        let fmt = DateFormatter(); fmt.dateFormat = "EEE d MMM"
        var result: [DayGroup] = []; var key = ""; var bucket: [RaceSession] = []
        for s in sessions {
            let k = fmt.string(from: s.start).uppercased()
            if k != key { if !bucket.isEmpty { result.append(.init(label: key, sessions: bucket)) }; key = k; bucket = [s] }
            else { bucket.append(s) }
        }
        if !bucket.isEmpty { result.append(.init(label: key, sessions: bucket)) }
        return result
    }
}

// MARK: - Large Widget

private struct ApexLargeView: View {
    let entry: ApexEntry

    var body: some View {
        let w = entry.snapshot.upcomingWeekend(now: entry.date)
        VStack(alignment: .leading, spacing: 0) {
            // Header
            headerSection(w).padding(.bottom, 10)

            // Map + Circuit row
            if let w {
                HStack(spacing: 8) {
                    // Satellite map
                    Group {
                        if let img = entry.mapImage {
                            Image(uiImage: img).resizable().scaledToFill()
                        } else {
                            RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.05))
                                .overlay(Image(systemName: "map").foregroundStyle(W.subtle))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 100)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(W.dim, lineWidth: 0.5))

                    // Circuit track
                    Group {
                        if !entry.circuitCoords.isEmpty {
                            TrackShape(points: entry.circuitCoords)
                                .stroke(W.red, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        } else {
                            Color.clear
                        }
                    }
                    .frame(maxWidth: .infinity).frame(height: 100)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.04)))
                }
                .padding(.bottom, 10)

                // Location + weather
                HStack(spacing: 6) {
                    Text(w.countryFlag).font(.system(size: 13))
                    Text("\(w.locality), \(w.country)")
                        .font(.system(size: 11)).foregroundStyle(W.subtle)
                    if let wx = entry.weather {
                        Spacer()
                        Image(systemName: wx.sfSymbol)
                            .font(.system(size: 11)).foregroundStyle(W.subtle)
                        Text("\(wx.celsius)°C")
                            .font(.system(size: 11, weight: .semibold)).foregroundStyle(W.subtle)
                    }
                }
                .padding(.bottom, 10)

                Rectangle().fill(W.dim).frame(height: 0.5).padding(.bottom, 10)

                // All sessions
                let nextSess = w.nextSession(after: entry.date)
                ForEach(w.sessions) { s in
                    largeSessionRow(s,
                                    isNext: s.id == nextSess?.id,
                                    isPast: s.start < entry.date)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .containerBackground(W.bg, for: .widget)
    }

    @ViewBuilder
    private func headerSection(_ w: RaceWeekend?) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                f1Badge
                if let w {
                    Text(w.name.replacingOccurrences(of: "Grand Prix", with: "GP"))
                        .font(.system(size: 18, weight: .heavy)).lineLimit(1)
                    Text("Round \(w.round)").font(.system(size: 10)).foregroundStyle(W.subtle)
                }
            }
            Spacer()
            if let w {
                VStack(alignment: .trailing, spacing: 3) {
                    Text(w.countryFlag).font(.system(size: 28))
                    if let next = w.nextSession(after: entry.date) {
                        // Live countdown badge
                        Text(next.start, style: .timer)
                            .font(.system(size: 11, weight: .black).monospacedDigit())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(W.red))
                    }
                }
            }
        }
    }

    private func largeSessionRow(_ s: RaceSession, isNext: Bool, isPast: Bool) -> some View {
        HStack(spacing: 8) {
            // Indicator
            Group {
                if isNext {
                    RoundedRectangle(cornerRadius: 1.5).fill(W.red).frame(width: 3, height: 14)
                } else if isPast {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 10)).foregroundStyle(W.dim)
                        .frame(width: 3, alignment: .center)
                } else {
                    Circle().fill(W.dim).frame(width: 4, height: 4)
                        .frame(width: 3, alignment: .center)
                }
            }

            Text(s.kind.rawValue)
                .font(.system(size: isNext ? 12 : 11, weight: isNext ? .black : isPast ? .regular : .medium))
                .foregroundStyle(isPast ? W.dim : isNext ? .white : W.subtle)
                .strikethrough(isPast, color: W.dim)

            Spacer()

            Text(s.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                .font(.system(size: 10)).foregroundStyle(isPast ? W.dim : W.subtle)
            Text(s.start.formatted(date: .omitted, time: .shortened))
                .font(.system(size: isNext ? 12 : 11, weight: isNext ? .bold : .regular).monospacedDigit())
                .foregroundStyle(isPast ? W.dim : isNext ? W.red : W.subtle)
                .frame(width: 46, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Lock Screen: Rectangular

private struct AccessoryRectangularView: View {
    let entry: ApexEntry
    var body: some View {
        let w = entry.snapshot.upcomingWeekend(now: entry.date)
        ZStack(alignment: .trailing) {
            // Circuit as faint watermark on the right — không chiếm chỗ text
            if !entry.circuitCoords.isEmpty {
                TrackShape(points: entry.circuitCoords)
                    .stroke(style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                    .widgetAccentable()
                    .opacity(0.40)
                    .frame(width: 52, height: 52)
            }

            // Text fills full width
            VStack(alignment: .leading, spacing: 2) {
                if let w {
                    HStack(spacing: 3) {
                        Text(w.name.replacingOccurrences(of: "Grand Prix", with: "GP"))
                            .font(.system(size: 12, weight: .heavy)).lineLimit(1)
                        Text(w.countryFlag).font(.system(size: 10))
                        Spacer()
                    }
                    if let next = w.nextSession(after: entry.date) {
                        Text(next.kind.rawValue)
                            .font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
                        Text(next.start, style: .timer)
                            .font(.system(size: 14, weight: .black).monospacedDigit())
                            .widgetAccentable()
                    } else {
                        Text("Weekend complete").font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                } else {
                    Text("No upcoming race").font(.system(size: 10))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .containerBackground(.fill, for: .widget)
    }
}

// MARK: - Lock Screen: Inline

private struct AccessoryInlineView: View {
    let entry: ApexEntry
    var body: some View {
        let w = entry.snapshot.upcomingWeekend(now: entry.date)
        if let w, let next = w.nextSession(after: entry.date) {
            Label {
                Text("\(w.name.replacingOccurrences(of: "Grand Prix", with: "GP")) · \(next.kind.shortLabel) · ")
                + Text(next.start, style: .timer)
            } icon: {
                Image(systemName: "flag.checkered")
            }
        } else {
            Label("No upcoming race", systemImage: "flag.checkered")
        }
    }
}

// MARK: - Widget Configuration

struct ApexWidget: Widget {
    let kind = "ApexWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ApexProvider()) { entry in
            ApexWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Next F1 Race")
        .description("Upcoming Formula 1 race, schedule, weather and circuit map.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryRectangular, .accessoryInline
        ])
    }
}

// MARK: - Previews

#Preview("Small", as: .systemSmall) {
    ApexWidget()
} timeline: {
    ApexEntry(date: .now, snapshot: .placeholder, circuitCoords: [], mapImage: nil, weather: nil)
}

#Preview("Medium", as: .systemMedium) {
    ApexWidget()
} timeline: {
    ApexEntry(date: .now, snapshot: .placeholder, circuitCoords: [], mapImage: nil, weather: nil)
}

#Preview("Large", as: .systemLarge) {
    ApexWidget()
} timeline: {
    ApexEntry(date: .now, snapshot: .placeholder, circuitCoords: [], mapImage: nil, weather: nil)
}

#Preview("Lock Screen", as: .accessoryRectangular) {
    ApexWidget()
} timeline: {
    ApexEntry(date: .now, snapshot: .placeholder, circuitCoords: [], mapImage: nil, weather: nil)
}

