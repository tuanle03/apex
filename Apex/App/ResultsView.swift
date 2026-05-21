import SwiftUI

struct ResultsView: View {
    @Bindable var model: DashboardModel
    @State private var expandedRoundId: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(completed) { weekend in
                        RaceResultsCard(
                            weekend: weekend,
                            isExpanded: expandedRoundId == weekend.id,
                            model: model,
                            onToggle: {
                                withAnimation(.snappy(duration: 0.25)) {
                                    expandedRoundId = expandedRoundId == weekend.id ? nil : weekend.id
                                }
                            }
                        )
                    }
                    if completed.isEmpty {
                        Text("No completed races yet this season.")
                            .foregroundStyle(AppTheme.subtle)
                            .padding(.top, 60)
                    }
                }
                .padding(16)
            }
            .navigationTitle("Results")
            .background(AppTheme.background.ignoresSafeArea())
        }
    }

    private var completed: [RaceWeekend] {
        model.weekends.filter(\.isCompleted).reversed()
    }
}

// MARK: - Race result card (collapsible)

private struct RaceResultsCard: View {
    let weekend: RaceWeekend
    let isExpanded: Bool
    @Bindable var model: DashboardModel
    let onToggle: () -> Void

    @State private var resultTab: DashboardModel.ResultKind = .race

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onToggle) {
                HStack(spacing: 12) {
                    Text(weekend.countryFlag).font(.system(size: 36))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(weekend.name).font(.callout.weight(.semibold))
                        Text("\(weekend.locality)  •  Round \(weekend.round)")
                            .font(.caption)
                            .foregroundStyle(AppTheme.subtle)
                    }
                    Spacer()
                    if let date = weekend.raceDate {
                        Text(date.formatted(.dateTime.day().month(.abbreviated)))
                            .font(.callout.weight(.medium))
                            .foregroundStyle(AppTheme.subtle)
                    }
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(AppTheme.subtle)
                }
                .padding(16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded {
                Divider().background(AppTheme.divider)
                VStack(spacing: 12) {
                    resultTabsPicker
                    resultContent
                }
                .padding(16)
            }
        }
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14))
        .frame(maxWidth: .infinity)
    }

    private var resultTabsPicker: some View {
        HStack(spacing: 6) {
            ForEach(visibleResultKinds, id: \.self) { kind in
                Button {
                    resultTab = kind
                    Task { await model.loadResult(season: weekend.season,
                                                  round: weekend.round,
                                                  kind: kind) }
                } label: {
                    Text(label(for: kind))
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(resultTab == kind ? AppTheme.red : Color.white.opacity(0.06)))
                        .foregroundStyle(resultTab == kind ? .white : AppTheme.subtle)
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }

    private var visibleResultKinds: [DashboardModel.ResultKind] {
        weekend.hasSprint ? [.race, .qualifying, .sprint] : [.race, .qualifying]
    }

    private func label(for kind: DashboardModel.ResultKind) -> String {
        switch kind {
        case .race: return "Race"
        case .qualifying: return "Qualifying"
        case .sprint: return "Sprint"
        }
    }

    @ViewBuilder
    private var resultContent: some View {
        let key = model.cacheKey(season: weekend.season, round: weekend.round, kind: resultTab)
        if let cached = model.resultsCache[key] {
            switch resultTab {
            case .race:
                RaceResultsTable(rows: (cached.results ?? []).map(RaceResultRow.init))
            case .qualifying:
                QualifyingTable(rows: cached.qualifyingResults ?? [])
            case .sprint:
                RaceResultsTable(rows: (cached.sprintResults ?? []).map(RaceResultRow.init))
            }
        } else if model.loadingRounds.contains(key) {
            ProgressView().padding(.vertical, 20)
        } else {
            Button("Load results") {
                Task { await model.loadResult(season: weekend.season,
                                              round: weekend.round,
                                              kind: resultTab) }
            }
            .buttonStyle(.bordered)
            .tint(AppTheme.red)
            .onAppear {
                Task { await model.loadResult(season: weekend.season,
                                              round: weekend.round,
                                              kind: resultTab) }
            }
        }
    }
}

// MARK: - Race result row model

private struct RaceResultRow {
    let position: String
    let driver: Driver
    let constructor: Constructor
    let points: String
    let time: String?
    let status: String

    init(_ r: RaceResult) {
        position = r.position
        driver = r.driver
        constructor = r.constructor
        points = r.points
        time = r.time?.time
        status = r.status
    }
}

// MARK: - Race results table

private struct RaceResultsTable: View {
    let rows: [RaceResultRow]
    var body: some View {
        VStack(spacing: 4) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                HStack(spacing: 10) {
                    PositionPill(position: r.position)
                    TeamBadge(constructorId: r.constructor.constructorId, size: 30)
                    DriverNumberPill(number: r.driver.permanentNumber,
                                     constructorId: r.constructor.constructorId)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(r.driver.givenName) \(r.driver.familyName)")
                            .font(.callout.weight(.medium))
                            .lineLimit(1)
                        Text(r.constructor.name)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.subtle)
                            .lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        if let time = r.time, !time.isEmpty {
                            Text(time)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(AppTheme.subtle)
                        } else {
                            Text(r.status)
                                .font(.caption2)
                                .foregroundStyle(AppTheme.subtle)
                        }
                        Text("\(r.points) pts")
                            .font(.caption.monospacedDigit().weight(.semibold))
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - Qualifying table

private struct QualifyingTable: View {
    let rows: [QualifyingResult]
    var body: some View {
        VStack(spacing: 4) {
            ForEach(rows) { r in
                HStack(spacing: 10) {
                    PositionPill(position: r.position)
                    TeamBadge(constructorId: r.constructor.constructorId, size: 30)
                    DriverNumberPill(number: r.driver.permanentNumber,
                                     constructorId: r.constructor.constructorId)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(r.driver.familyName)
                            .font(.callout.weight(.medium))
                            .lineLimit(1)
                        Text(r.constructor.name)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.subtle)
                            .lineLimit(1)
                    }
                    Spacer()
                    // Show best available qualifying time
                    Text(r.q3 ?? r.q2 ?? r.q1 ?? "—")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(AppTheme.subtle)
                }
                .padding(.vertical, 4)
            }
        }
    }
}
