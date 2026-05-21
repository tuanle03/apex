import SwiftUI

struct ScheduleView: View {
    @Bindable var model: DashboardModel

    var body: some View {
        NavigationStack {
            Group {
                if model.errorMessage != nil && model.weekends.isEmpty {
                    errorState
                } else if model.weekends.isEmpty && model.isLoading {
                    loadingState
                } else {
                    scrollContent
                }
            }
            .navigationTitle("Schedule")
            .background(AppTheme.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { Task { await model.loadAll() } }) {
                        if model.isLoading {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(model.isLoading)
                }
            }
        }
    }

    private var scrollContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let weekend = upcoming {
                    WeekendHeroCard(weekend: weekend)
                    SessionsCard(weekend: weekend)
                    if let nextRace = upcomingAfter(weekend) {
                        UpNextCard(weekend: nextRace)
                    }
                } else {
                    Text("No upcoming race found.")
                        .foregroundStyle(AppTheme.subtle)
                }
                footer
            }
            .padding(16)
        }
    }

    private var upcoming: RaceWeekend? {
        F1Snapshot(weekends: model.weekends, standings: model.driverStandings)
            .upcomingWeekend()
    }

    private func upcomingAfter(_ w: RaceWeekend) -> RaceWeekend? {
        guard let idx = model.weekends.firstIndex(where: { $0.id == w.id }) else { return nil }
        return model.weekends.dropFirst(idx + 1).first
    }

    private var footer: some View {
        Text("Data: jolpica-f1 API (Ergast-compatible). Times shown in your local time zone.")
            .font(.caption2)
            .foregroundStyle(AppTheme.subtle)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 4)
    }

    private var loadingState: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text("Loading F1 data…").font(.caption).foregroundStyle(AppTheme.subtle)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var errorState: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.largeTitle).foregroundStyle(AppTheme.red)
            Text(model.errorMessage ?? "Unknown error")
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Button("Try again") { Task { await model.loadAll() } }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.red)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Hero card

private struct WeekendHeroCard: View {
    let weekend: RaceWeekend

    var body: some View {
        let next = weekend.nextSession(after: Date())
        ZStack(alignment: .topLeading) {
            CountryGradient.gradient(for: weekend.country)
                .overlay(Color.black.opacity(0.50))
                .clipShape(RoundedRectangle(cornerRadius: 18))

            VStack(alignment: .leading, spacing: 14) {
                // Header row
                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("ROUND \(weekend.round)")
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9).padding(.vertical, 3)
                            .background(Capsule().fill(AppTheme.red))
                        Text(weekend.name)
                            .font(.system(size: 26, weight: .heavy))
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                        HStack(spacing: 6) {
                            Text(weekend.countryFlag).font(.title3)
                            Text("\(weekend.locality), \(weekend.country)")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        Text(weekend.circuitName)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    Spacer()
                    Text(weekend.countryFlag)
                        .font(.system(size: 52))
                        .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
                }

                // Map + circuit track stacked vertically
                CircuitMapView(circuitId: weekend.circuitId)
                    .frame(maxWidth: .infinity)
                    .frame(height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )

                CircuitTrackView(circuitId: weekend.circuitId,
                                 strokeColor: AppTheme.red,
                                 lineWidth: 2.5)
                    .frame(maxWidth: .infinity)
                    .frame(height: 120)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.black.opacity(0.30))
                    )

                // Next session countdown
                if let next {
                    Divider().background(AppTheme.divider)
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("NEXT SESSION")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.6))
                            Text(next.kind.rawValue)
                                .font(.headline)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(next.start, style: .relative)
                                .font(.title2.bold().monospacedDigit())
                                .foregroundStyle(AppTheme.red)
                            Text(next.start.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                } else {
                    Divider().background(AppTheme.divider)
                    Text("Weekend complete")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Sessions list card

private struct SessionsCard: View {
    let weekend: RaceWeekend

    var body: some View {
        let next = weekend.nextSession(after: Date())
        CardSection(title: "SESSIONS") {
            VStack(spacing: 8) {
                ForEach(weekend.sessions) { s in
                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(s.id == next?.id ? AppTheme.red : Color.clear)
                            .frame(width: 3, height: 18)
                        Text(s.kind.rawValue)
                            .font(.callout)
                            .fontWeight(s.id == next?.id ? .semibold : .regular)
                        Spacer()
                        Text(s.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                            .font(.caption)
                            .foregroundStyle(AppTheme.subtle)
                        Text(s.start.formatted(date: .omitted, time: .shortened))
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(s.id == next?.id ? AppTheme.red : .white)
                            .frame(width: 72, alignment: .trailing)
                    }
                }
            }
        }
    }
}

// MARK: - Up next card

private struct UpNextCard: View {
    let weekend: RaceWeekend
    var body: some View {
        CardSection(title: "AFTER THIS WEEKEND") {
            HStack(spacing: 12) {
                Text(weekend.countryFlag).font(.system(size: 36))
                VStack(alignment: .leading, spacing: 2) {
                    Text(weekend.name).font(.callout.weight(.semibold))
                    Text("\(weekend.locality), \(weekend.country) • R\(weekend.round)")
                        .font(.caption)
                        .foregroundStyle(AppTheme.subtle)
                }
                Spacer()
                if let date = weekend.raceDate {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(date.formatted(.dateTime.day().month(.abbreviated)))
                            .font(.callout.weight(.semibold))
                        Text(date, style: .relative)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.subtle)
                    }
                }
            }
        }
    }
}
