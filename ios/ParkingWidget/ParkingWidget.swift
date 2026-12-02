import SwiftUI
import WidgetKit

// Flutter 쪽 WidgetService.appGroupId 와 반드시 같아야 함
private let appGroupId = "group.com.hagio.parkingSaver"

struct ParkingEntry: TimelineEntry {
    let date: Date
    let number: String    // 차량 번호 (길면 잘림)
    let time: String      // 저장 날짜/시간 (항상 전부 표시)
    let location: String  // 층 · 구역
    let carId: String
}

struct ParkingProvider: TimelineProvider {
    func placeholder(in context: Context) -> ParkingEntry {
        ParkingEntry(date: Date(), number: "12가 3456", time: "12.02 15:03", location: "B2 · A-15", carId: "")
    }

    func getSnapshot(in context: Context, completion: @escaping (ParkingEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ParkingEntry>) -> Void) {
        // 앱에서 저장할 때마다 home_widget 이 갱신을 요청하므로 자동 갱신은 하지 않음
        completion(Timeline(entries: [loadEntry()], policy: .never))
    }

    private func loadEntry() -> ParkingEntry {
        let d = UserDefaults(suiteName: appGroupId)
        return ParkingEntry(
            date: Date(),
            number: d?.string(forKey: "widget_number") ?? "parkingSaver",
            time: d?.string(forKey: "widget_time") ?? "",
            location: d?.string(forKey: "widget_location") ?? "차량을 추가하세요",
            carId: d?.string(forKey: "car_id") ?? ""
        )
    }
}

struct ParkingWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: ParkingEntry

    // homeWidget 쿼리가 있어야 Flutter의 HomeWidget.widgetClicked 로 전달됨
    private var url: URL? {
        var c = URLComponents()
        c.scheme = "parkingsaver"
        c.host = "park"
        c.queryItems = [
            URLQueryItem(name: "carId", value: entry.carId),
            URLQueryItem(name: "homeWidget", value: nil),
        ]
        return c.url
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 0) {
                Text(entry.number)
                    .lineLimit(1)
                    .truncationMode(.tail)
                if !entry.time.isEmpty {
                    Text(" · \(entry.time)")
                        .lineLimit(1)
                        .fixedSize()          // 날짜·시간은 절대 잘리지 않음
                        .layoutPriority(1)
                }
            }
            .font(.caption)
            .foregroundColor(.secondary)
            Text(entry.location)
                .font(.system(size: family == .accessoryRectangular ? 20 : 26, weight: .bold))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(url)
        .modifier(WidgetBackground())
    }
}

private struct WidgetBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(for: .widget) {
                Color(UIColor.systemBackground)
            }
        } else {
            content
                .padding()
                .background(Color(UIColor.systemBackground))
        }
    }
}

@main
struct ParkingWidget: Widget {
    // Flutter 쪽 WidgetService.iOSName 과 같아야 함
    let kind = "ParkingWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ParkingProvider()) { entry in
            ParkingWidgetView(entry: entry)
        }
        .configurationDisplayName("주차 위치")
        .description("마지막으로 저장한 주차 층과 구역을 보여줍니다.")
        // iOS 홈 화면에는 2x1 크기가 없어 small(2x2)을 쓰고,
        // 잠금 화면에는 가로형(accessoryRectangular)을 지원
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}
