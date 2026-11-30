import SwiftUI
import WidgetKit

private struct CalorieEntry: TimelineEntry {
    let date: Date
    let goal: Int?
    let remaining: Int?

    var progress: Double {
        guard let goal = goal, goal > 0, let remaining = remaining else { return 0 }
        return min(1, max(0, 1 - Double(remaining) / Double(goal)))
    }
}

private struct CalorieProvider: TimelineProvider {
    func placeholder(in context: Context) -> CalorieEntry {
        CalorieEntry(date: .now, goal: 2_000, remaining: 1_250)
    }

    func getSnapshot(in context: Context, completion: @escaping (CalorieEntry) -> Void) {
        let entry = entry(for: .now)
        completion(context.isPreview && entry.goal == nil ? placeholder(in: context) : entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CalorieEntry>) -> Void) {
        let now = Date.now
        let today = entry(for: now)
        guard let midnight = Calendar.current.dateInterval(of: .day, for: now)?.end else {
            completion(Timeline(entries: [today], policy: .never))
            return
        }
        // Reset the ring at local midnight even if the app stays closed.
        let tomorrow = CalorieEntry(date: midnight, goal: today.goal, remaining: today.goal)
        completion(Timeline(entries: [today, tomorrow], policy: .atEnd))
    }

    private func entry(for date: Date) -> CalorieEntry {
        let defaults = UserDefaults(suiteName: "group.app.calosnap")
        // Shared with Android: goal,remaining,yyyy-MM-dd (local day).
        let fields = defaults?.string(forKey: "energy")?.split(
            separator: ",", omittingEmptySubsequences: false
        )
        guard let fields = fields, fields.count == 3, let goal = Int(fields[0]), goal > 0 else {
            return CalorieEntry(date: date, goal: nil, remaining: nil)
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        let remaining = fields[2] == formatter.string(from: date) ? Int(fields[1]) : goal
        return CalorieEntry(date: date, goal: goal, remaining: remaining)
    }
}

private struct CalorieWidgetView: View {
    @Environment(\.widgetFamily) private var family

    let entry: CalorieEntry
    private let accent = Color(uiColor: .systemOrange)
    private let background = Color(uiColor: .secondarySystemGroupedBackground)

    var body: some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(background, for: .widget)
        } else {
            content.padding(16).background(background)
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CaloSnap")
                .font(.subheadline.weight(.semibold))

            if family == .systemMedium {
                HStack(spacing: 20) {
                    ring(size: 74)
                    calories
                }
            } else {
                ring(size: 35)
                calories
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var calories: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let remaining = entry.remaining {
                Text(remaining.magnitude.formatted())
                    .font(.system(size: family == .systemMedium ? 40 : 26, weight: .bold))
                    .monospacedDigit()
                Text(remaining < 0 ? "kcal over today" : "kcal left today")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Open CaloSnap to set your goal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .lineLimit(2)
        .minimumScaleFactor(0.75)
        .accessibilityElement(children: .combine)
    }

    private func ring(size: CGFloat) -> some View {
        let stroke = StrokeStyle(lineWidth: size * 0.115, lineCap: .round)
        return ZStack {
            Circle().strokeBorder(accent.opacity(0.18), lineWidth: stroke.lineWidth)
            if entry.progress > 0 {
                Circle()
                    .inset(by: stroke.lineWidth / 2)
                    .trim(from: 0, to: entry.progress)
                    .stroke(accent, style: stroke)
                    .rotationEffect(.degrees(-90))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

@main
struct CalorieWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CalorieWidget", provider: CalorieProvider()) { entry in
            CalorieWidgetView(entry: entry)
        }
        .configurationDisplayName("Calories Remaining")
        .description("See how many calories you have left today.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
