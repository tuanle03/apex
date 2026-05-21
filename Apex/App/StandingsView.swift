import SwiftUI

struct StandingsView: View {
    @Bindable var model: DashboardModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    wdcSection
                    wccSection
                }
                .padding(16)
            }
            .navigationTitle("Standings")
            .background(AppTheme.background.ignoresSafeArea())
        }
    }

    private var wdcSection: some View {
        CardSection(title: "WDC – DRIVERS' CHAMPIONSHIP") {
            VStack(spacing: 6) {
                ForEach(model.driverStandings) { d in
                    HStack(spacing: 12) {
                        Text(d.position)
                            .font(.callout.monospacedDigit().weight(.semibold))
                            .foregroundStyle(AppTheme.subtle)
                            .frame(width: 24, alignment: .trailing)
                        TeamBadge(constructorId: d.constructors.first?.constructorId ?? "", size: 36)
                        DriverNumberPill(number: d.driver.permanentNumber,
                                         constructorId: d.constructors.first?.constructorId ?? "")
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(d.driver.givenName) \(d.driver.familyName)")
                                .font(.callout.weight(.semibold))
                                .lineLimit(1)
                            Text(d.constructors.first?.name ?? "")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.subtle)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 0) {
                            Text(d.points)
                                .font(.callout.monospacedDigit().weight(.bold))
                            Text("\(d.wins) wins")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.subtle)
                        }
                    }
                    .padding(.vertical, 5)
                }
            }
        }
    }

    private var wccSection: some View {
        CardSection(title: "WCC – CONSTRUCTORS' CHAMPIONSHIP") {
            VStack(spacing: 6) {
                ForEach(model.constructorStandings) { c in
                    HStack(spacing: 12) {
                        Text(c.position)
                            .font(.callout.monospacedDigit().weight(.semibold))
                            .foregroundStyle(AppTheme.subtle)
                            .frame(width: 24, alignment: .trailing)
                        TeamBadge(constructorId: c.constructor.constructorId, size: 36)
                        Text(c.constructor.name)
                            .font(.callout.weight(.semibold))
                            .lineLimit(1)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 0) {
                            Text(c.points)
                                .font(.callout.monospacedDigit().weight(.bold))
                            Text("\(c.wins) wins")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.subtle)
                        }
                    }
                    .padding(.vertical, 5)
                }
            }
        }
    }
}
