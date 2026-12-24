import SwiftUI

/// One reset from start to finish, shown full screen over Home.
/// Each stage swaps in place rather than pushing, so there's never a
/// back button that could lose the user's progress.
struct ResetSessionView: View {
    @Environment(AppModel.self) private var model
    @Bindable var session: ResetSession

    var body: some View {
        Group {
            switch session.stage {
            case .capture:
                CameraPicker(onPick: { model.setBefore($0) }, onCancel: { model.close() })
                    .ignoresSafeArea()

            case .findingJobs:
                NavigationStack {
                    FindingJobsView(photo: session.before,
                                    onUseList: { model.useChecklistInstead() },
                                    onCancel: { model.close() })
                }

            case .pickRoom:
                NavigationStack {
                    RoomPickerView(photo: session.before,
                                   suggested: session.guessedRoom ?? session.preferredRoom ?? model.suggestedRoom,
                                   guessedFromPhoto: session.guessedRoom != nil,
                                   notice: session.notice,
                                   onPick: { model.choose($0) }, onCancel: { model.close() })
                }

            case .working:
                NavigationStack {
                    if let room = session.room, let timer = session.timer {
                        ResetView(photo: session.before.map { Image(uiImage: $0) }, room: room,
                                  jobs: $session.jobs, timer: timer,
                                  onSwap: { model.swap($0) },
                                  onFinish: { model.stopWorking() },
                                  onEnd: { model.close() })
                    }
                }

            case .after:
                NavigationStack {
                    AfterPhotoView(before: session.before,
                                   jobsDone: session.jobs.filter(\.isDone).count,
                                   jobsTotal: session.jobs.count,
                                   onTakePhoto: { model.openAfterCamera() },
                                   onPicked: { model.setAfter($0) },
                                   onSkip: { model.skipAfter() })
                }

            case .afterCapture:
                CameraPicker(onPick: { model.setAfter($0) }, onCancel: { model.closeAfterCamera() })
                    .ignoresSafeArea()

            case .result:
                NavigationStack {
                    if let result = model.lastResult {
                        ResultView(result: result, check: model.photoCheck, streak: model.lastStreak,
                                   onReminderSet: { Task { await model.refreshReminders() } },
                                   onDone: { model.closeResult() })
                    }
                }
            }
        }
        .animation(.default, value: session.stage)
    }
}
