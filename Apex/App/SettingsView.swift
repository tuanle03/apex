import SwiftUI
import UserNotifications

struct SettingsView: View {
    var model: DashboardModel

    @AppStorage(AppSettingsKey.notificationsEnabled)    private var notificationsEnabled = false
    @AppStorage(AppSettingsKey.notificationLeadMinutes) private var notificationLeadMinutes: Int = 15
    @AppStorage(AppSettingsKey.notifySessionFilter)     private var notifySessionFilterRaw: String = SessionFilter.qualifyingAndRace.rawValue

    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined

    private let leadOptions = [5, 10, 15, 30, 60]

    var body: some View {
        NavigationStack {
            Form {
                notificationsSection
                aboutSection
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Settings")
        }
        .task { notificationStatus = await NotificationScheduler.authorizationStatus() }
    }

    // MARK: - Notifications section

    private var notificationsSection: some View {
        Section {
            Toggle("Notify before each session", isOn: $notificationsEnabled)
                .onChange(of: notificationsEnabled) { _, newValue in
                    Task { await handleNotificationToggle(newValue) }
                }

            if notificationStatus == .denied {
                Label(
                    "Notifications are blocked. Enable them in Settings → Notifications → Apex.",
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.caption)
                .foregroundStyle(.yellow)
            }

            Picker("Notify me for", selection: Binding(
                get: { SessionFilter(rawValue: notifySessionFilterRaw) ?? .qualifyingAndRace },
                set: { notifySessionFilterRaw = $0.rawValue; rescheduleIfEnabled() }
            )) {
                ForEach(SessionFilter.allCases) { f in
                    Text(f.label).tag(f)
                }
            }
            .disabled(!notificationsEnabled)

            Picker("Lead time", selection: $notificationLeadMinutes) {
                ForEach(leadOptions, id: \.self) { mins in
                    Text("\(mins) min").tag(mins)
                }
            }
            .disabled(!notificationsEnabled)
            .onChange(of: notificationLeadMinutes) { _, _ in rescheduleIfEnabled() }

        } header: {
            Text("NOTIFICATIONS")
        } footer: {
            Text("Local banners that appear on your lock screen shortly before each session begins.")
        }
    }

    // MARK: - About section

    private var aboutSection: some View {
        Section("ABOUT") {
            HStack {
                Text("Version")
                Spacer()
                Text(appVersion).foregroundStyle(AppTheme.subtle)
            }
            Text("F1 data: jolpica-f1 (Ergast-compatible). Circuit outlines: bacinger/f1-circuits (MIT). Team logos: formula1.com + Wikimedia Commons. Times shown in your local time zone.")
                .font(.caption)
                .foregroundStyle(AppTheme.subtle)
        }
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    // MARK: - Actions

    private func handleNotificationToggle(_ enabled: Bool) async {
        if enabled {
            let status = await NotificationScheduler.authorizationStatus()
            if status == .notDetermined {
                let granted = await NotificationScheduler.requestAuthorization()
                if !granted { notificationsEnabled = false }
            } else if status == .denied {
                notificationsEnabled = false
            }
            notificationStatus = await NotificationScheduler.authorizationStatus()
        }
        rescheduleIfEnabled()
    }

    private func rescheduleIfEnabled() {
        let weekends = model.weekends
        let enabled = notificationsEnabled
        let lead = notificationLeadMinutes
        let filter = SessionFilter(rawValue: notifySessionFilterRaw) ?? .qualifyingAndRace
        Task {
            if enabled {
                await NotificationScheduler.reschedule(weekends: weekends,
                                                       leadMinutes: lead,
                                                       filter: filter)
            } else {
                NotificationScheduler.cancelAll()
            }
        }
    }
}
