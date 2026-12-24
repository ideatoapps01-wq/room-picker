import StoreKit
import SwiftUI
import UIKit

/// Subscription, daily reminder, privacy, and "Delete all photos and history".
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    @AppStorage(ReminderScheduler.enabledKey) private var reminderOn = false
    @AppStorage(ReminderScheduler.minutesKey) private var reminderMinutes = ReminderScheduler.defaultMinutes
    @AppStorage(MyRooms.key) private var myRoomsRaw = ""

    @State private var isDenied = false
    @State private var isConfirmingDelete = false
    @State private var isManagingSubscription = false
    @State private var isRestoring = false
    /// When the next reminder fires, shown under the toggle.
    @State private var nextReminder: Date?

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
            subscriptionSection

            Section {
                NavigationLink {
                    PlannerView()
                } label: {
                    Label("Weekly Plan", systemImage: "calendar")
                }
                NavigationLink {
                    MyRoomsView()
                } label: {
                    // With an icon, like Weekly Plan above, so the two rows line up.
                    LabeledContent {
                        Text(MyRooms.decode(myRoomsRaw).count, format: .number)
                    } label: {
                        Label("My Rooms", systemImage: "house")
                    }
                }
            } footer: {
                Text("Up next and the daily reminder only suggest the rooms you pick.")
            }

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
                } else if reminderOn, let nextReminder {
                    Text("Next reminder: \(nextReminder.reminderLabel). Skipped on days you've already done a reset.")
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
                Link("Terms of Use", destination: Plans.termsURL)
                Link("Privacy Policy", destination: Plans.privacyURL)
                LabeledContent("Version", value: Bundle.main.appVersion)
            }
        }
        .manageSubscriptionsSheet(isPresented: $isManagingSubscription)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: reminderOn) { _, isOn in
            Task {
                if isOn {
                    let allowed = await ReminderScheduler.requestPermission()
                    isDenied = !allowed
                    if !allowed { reminderOn = false }
                }
                await refresh()
            }
        }
        .onChange(of: reminderMinutes) {
            Task { await refresh() }
        }
        .onChange(of: myRoomsRaw) {
            // The reminder names the next room.
            Task { await refresh() }
        }
        .task {
            // Notifications may have been turned off in iOS Settings since.
            if reminderOn { isDenied = !(await ReminderScheduler.isAuthorized()) }
            await refresh()
        }
    }
}

private extension SettingsView {
    func refresh() async {
        await model.refreshReminders()
        nextReminder = await ReminderScheduler.nextReminder()
    }

    @ViewBuilder
    var subscriptionSection: some View {
        @Bindable var model = model
        Section {
            if model.access.isSubscribed {
                LabeledContent("Room Reset Plus", value: String(localized: "Active"))
                Button("Manage Subscription") { isManagingSubscription = true }
            } else {
                LabeledContent("Free resets left", value: model.freeResetsLeft, format: .number)
                Button("See Plans") { model.isShowingPaywall = true }
            }
            Button {
                Task {
                    isRestoring = true
                    await model.access.restore()
                    isRestoring = false
                }
            } label: {
                HStack {
                    Text("Restore Purchases")
                    if isRestoring {
                        Spacer()
                        ProgressView()
                    }
                }
            }
            .disabled(isRestoring)
        } header: {
            Text("Subscription")
        }
    }
}

private extension Date {
    /// "today at 6:00 PM", "tomorrow at 6:00 PM", or "Friday at 6:00 PM".
    var reminderLabel: String {
        let calendar = Calendar.current
        let time = formatted(date: .omitted, time: .shortened)
        if calendar.isDateInToday(self) { return String(localized: "today at \(time)") }
        if calendar.isDateInTomorrow(self) { return String(localized: "tomorrow at \(time)") }
        return String(localized: "\(formatted(.dateTime.weekday(.wide))) at \(time)")
    }
}

private extension Bundle {
    var appVersion: String {
        let version = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        SettingsView()
            .environment(AppModel.preview)
    }
}
#endif
