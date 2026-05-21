import SwiftUI

// MARK: - Theme

enum AppTheme {
    static let red        = Color(red: 0.882, green: 0.024, blue: 0.0)
    static let card       = Color(red: 0.11, green: 0.11, blue: 0.13)
    static let subtle     = Color.white.opacity(0.55)
    static let divider    = Color.white.opacity(0.10)
    static let background = Color(red: 0.06, green: 0.06, blue: 0.07)
}

// MARK: - Dashboard state

@MainActor
@Observable
final class DashboardModel {
    var weekends: [RaceWeekend] = []
    var driverStandings: [DriverStanding] = []
    var constructorStandings: [ConstructorStanding] = []
    var isLoading = false
    var errorMessage: String?
    var lastLoaded: Date?

    var resultsCache: [String: RaceWithResults] = [:]
    var loadingRounds: Set<String> = []

    func loadAll() async {
        isLoading = true
        defer { isLoading = false }
        do {
            async let weekendsTask = F1API.fetchSchedule()
            async let driversTask = F1API.fetchDriverStandings()
            async let constructorsTask = F1API.fetchConstructorStandings()
            let (w, d, c) = try await (weekendsTask, driversTask, constructorsTask)
            weekends = w
            driverStandings = d
            constructorStandings = c
            errorMessage = nil
            lastLoaded = Date()
        } catch {
            errorMessage = "Could not load F1 data. Check your internet connection."
        }
    }

    enum ResultKind: String { case race, qualifying, sprint }

    func cacheKey(season: String, round: String, kind: ResultKind) -> String {
        "\(season)-\(round)-\(kind.rawValue)"
    }

    func loadResult(season: String, round: String, kind: ResultKind) async {
        let key = cacheKey(season: season, round: round, kind: kind)
        if resultsCache[key] != nil || loadingRounds.contains(key) { return }
        loadingRounds.insert(key)
        defer { loadingRounds.remove(key) }
        do {
            let result: RaceWithResults?
            switch kind {
            case .race:       result = try await F1API.fetchRaceResult(season: season, round: round)
            case .qualifying: result = try await F1API.fetchQualifyingResult(season: season, round: round)
            case .sprint:     result = try await F1API.fetchSprintResult(season: season, round: round)
            }
            if let result { resultsCache[key] = result }
        } catch {}
    }
}

// MARK: - Root view

struct ContentView: View {
    @Bindable var model: DashboardModel

    var body: some View {
        TabView {
            ScheduleView(model: model)
                .tabItem { Label("Schedule", systemImage: "calendar") }
            ResultsView(model: model)
                .tabItem { Label("Results", systemImage: "flag.checkered") }
            StandingsView(model: model)
                .tabItem { Label("Standings", systemImage: "trophy") }
            SettingsView(model: model)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .preferredColorScheme(.dark)
        .task {
            if model.weekends.isEmpty { await model.loadAll() }
            await rescheduleNotificationsIfNeeded()
        }
        .onChange(of: model.weekends.count) { _, _ in
            Task { await rescheduleNotificationsIfNeeded() }
        }
    }

    private func rescheduleNotificationsIfNeeded() async {
        guard AppSettings.notificationsEnabled, !model.weekends.isEmpty else { return }
        await NotificationScheduler.reschedule(
            weekends: model.weekends,
            leadMinutes: AppSettings.notificationLeadMinutes,
            filter: AppSettings.notifySessionFilter
        )
    }
}

// MARK: - Driver number pill

struct DriverNumberPill: View {
    let number: String?
    let constructorId: String

    var body: some View {
        Text(number ?? "—")
            .font(.system(size: 17, weight: .black, design: .rounded).monospacedDigit().italic())
            .foregroundStyle(ConstructorColors.color(forConstructorId: constructorId))
            .frame(width: 32, alignment: .center)
    }
}

// MARK: - Position pill (gold/silver/bronze for top 3)

struct PositionPill: View {
    let position: String

    var body: some View {
        let pos = Int(position) ?? 0
        let (bg, fg) = colors(for: pos)
        Text(position)
            .font(.callout.monospacedDigit().weight(.heavy))
            .foregroundStyle(fg)
            .frame(width: 30, height: 24)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(bg)
            )
    }

    private func colors(for pos: Int) -> (Color, Color) {
        switch pos {
        case 1: return (Color(red: 0.98, green: 0.82, blue: 0.25), .black)
        case 2: return (Color(red: 0.78, green: 0.78, blue: 0.80), .black)
        case 3: return (Color(red: 0.80, green: 0.50, blue: 0.20), .black)
        default: return (Color.white.opacity(0.06), .white.opacity(0.75))
        }
    }
}

// MARK: - Reusable card section

struct CardSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.subtle)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14))
    }
}
