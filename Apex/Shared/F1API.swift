import Foundation

struct F1API {

    private static let base = "https://api.jolpi.ca/ergast/f1"

    private static let utcFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func fetchSnapshot() async throws -> F1Snapshot {
        async let weekends = fetchSchedule()
        async let standings = fetchDriverStandings()
        return F1Snapshot(weekends: try await weekends,
                          standings: (try? await standings) ?? [])
    }

    static func fetchSchedule() async throws -> [RaceWeekend] {
        let url = URL(string: "\(base)/current.json")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(ScheduleResponse.self, from: data)
        return decoded.mrData.raceTable.races.map(makeWeekend)
    }

    static func fetchDriverStandings() async throws -> [DriverStanding] {
        let url = URL(string: "\(base)/current/driverStandings.json")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(DriverStandingsResponse.self, from: data)
        return decoded.mrData.standingsTable.standingsLists.first?.driverStandings ?? []
    }

    static func fetchConstructorStandings() async throws -> [ConstructorStanding] {
        let url = URL(string: "\(base)/current/constructorStandings.json")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(ConstructorStandingsResponse.self, from: data)
        return decoded.mrData.standingsTable.standingsLists.first?.constructorStandings ?? []
    }

    static func fetchRaceResult(season: String, round: String) async throws -> RaceWithResults? {
        try await fetchResultsEndpoint(path: "\(season)/\(round)/results.json")
    }

    static func fetchQualifyingResult(season: String, round: String) async throws -> RaceWithResults? {
        try await fetchResultsEndpoint(path: "\(season)/\(round)/qualifying.json")
    }

    static func fetchSprintResult(season: String, round: String) async throws -> RaceWithResults? {
        try await fetchResultsEndpoint(path: "\(season)/\(round)/sprint.json")
    }

    private static func fetchResultsEndpoint(path: String) async throws -> RaceWithResults? {
        let url = URL(string: "\(base)/\(path)")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(ResultsResponse.self, from: data)
        return decoded.mrData.raceTable.races.first
    }

    private static func makeWeekend(_ race: Race) -> RaceWeekend {
        var sessions: [RaceSession] = []

        func add(_ kind: SessionKind, _ stub: SessionStub?) {
            guard let stub, let date = parseDate(stub) else { return }
            sessions.append(RaceSession(kind: kind, start: date))
        }

        add(.fp1, race.firstPractice)
        add(.fp2, race.secondPractice)
        add(.fp3, race.thirdPractice)
        add(.sprintQuali, race.sprintQualifying)
        add(.sprint, race.sprint)
        add(.qualifying, race.qualifying)

        let gpDate = parseDate(SessionStub(date: race.date, time: race.time))
        if let gp = gpDate { sessions.append(RaceSession(kind: .grandPrix, start: gp)) }
        sessions.sort { $0.start < $1.start }

        return RaceWeekend(
            round: race.round,
            season: race.season,
            name: race.raceName,
            locality: race.circuit.location.locality,
            country: race.circuit.location.country,
            countryFlag: CountryFlags.flag(for: race.circuit.location.country),
            circuitId: race.circuit.circuitId,
            circuitName: race.circuit.circuitName,
            raceDate: gpDate,
            sessions: sessions
        )
    }

    private static func parseDate(_ stub: SessionStub) -> Date? {
        let time = stub.time ?? "00:00:00Z"
        return utcFormatter.date(from: "\(stub.date)T\(time)")
    }
}

struct F1Snapshot {
    let weekends: [RaceWeekend]
    let standings: [DriverStanding]

    func upcomingWeekend(now: Date = Date()) -> RaceWeekend? {
        weekends.first { $0.sessions.contains { $0.start > now } } ?? weekends.last
    }

    static let placeholder = F1Snapshot(weekends: [], standings: [])
}
