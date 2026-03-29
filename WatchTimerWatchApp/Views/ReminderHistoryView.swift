import SwiftUI

struct ReminderHistoryView: View {
    @ObservedObject var store: ReminderHistoryStore

    var body: some View {
        List(store.items) { item in
            VStack(alignment: .leading, spacing: 4) {
                Text(item.scheduledTime, style: .time)
                Text(item.status.rawValue)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("最近提醒")
    }
}
