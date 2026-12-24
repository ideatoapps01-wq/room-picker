import SwiftUI
import UIKit

/// Daily reminder, privacy, and "Delete all photos and history".
/// Subscription status and restore arrive with the paywall in phase 5.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    @AppStorage(ReminderScheduler.enabledKey) private var reminderOn = false
    @AppStorage(ReminderScheduler.minutesKey) private var reminderMinutes = ReminderScheduler.defaultMinutes

    @State private var isDenied = false
    @State private var isConfirmingDelete = false

    private var reminderTime: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60,
                                  second: 0, of: .now) ?? .now
        } set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            reminderMinutes = (parts.hour ?? 18) * 60 + (parts.minute ?? 0)
        }
    }

    var body: some View {
        Form {
            Section {
                Toggle("Daily Reminder", isOn: $reminderOn)
                if reminderOn {
                    DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute)
                }
            } header: {
                Text("Reminder")
            } footer: {
                if isDenied {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text("Notifications are off for Room Reset.")
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                openURL(url)
                            }
                        }
                    }
                } else {
                    Text("One gentle nudge a day. Skipped on days you've already done a reset.")
                }
            }

            Section {
                Label("Your photos stay on this iPhone. They aren't uploaded or backed up to iCloud.",
                      systemImage: "lock")
                    .foregroundStyle(.secondary)
                Button("Delete All Photos and History", role: .destructive) {
                    isConfirmingDelete = true
                }
                .confirmationDialog("Delete all photos and history?", isPresented: $isConfirmingDelete,
                                    titleVisibility: .visible) {
                    Button("Delete All", role: .destructive) { model.deleteAll() }
                } message: {
                    Text("This removes every before and after photo saved in Room Reset. It can't be undone.")
                }
            } header: {
                Text("Privacy")
            }

            Section {
                LabeledContent("Version", value: Bundle.main.appVersion)
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: reminderOn) { _, isOn in
            Task {
                if isOn {
                    let allowed = await ReminderScheduler.requestPermission()
                    isDenied = !allowed
                    if !allowed { reminderOn = false }
                }
                await model.refreshReminders()
            }
        }
        .onChange(of: reminderMinutes) {
            Task { await model.refreshReminders() }
        }
    }
}

private extension Bundle {
    var appVersion: String {
        let version = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}

#Preview {
    NavigationStack {
        SettingsView()
            .environment(AppModel.preview)
    }
}
