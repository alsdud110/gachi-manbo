import AppIntents
import SwiftUI
import WidgetKit

// 앱(lib/data/home_widgets.dart)이 마지막으로 연 때 저장한 값을 그린다. 서버에 묻지 않는다.
private let appGroup = "group.com.gachimanbo.app"

struct Snapshot: Decodable {
  struct Group: Decodable { let id: String; let name: String; let goal: Int; let done: Int; let total: Int }
  let signedIn: Bool
  let day: String
  let updated: Double
  let steps: Int
  let linked: Bool
  let groups: [Group]

  static func load() -> Snapshot? {
    guard let json = UserDefaults(suiteName: appGroup)?.string(forKey: "gachi") else { return nil }
    return try? JSONDecoder().decode(Snapshot.self, from: Data(json.utf8))
  }

  static let sample = Snapshot(
    signedIn: true, day: kstDay(.now), updated: Date.now.timeIntervalSince1970 * 1000, steps: 8240, linked: true,
    groups: [Group(id: "", name: "우리 가족 만보방", goal: 10000, done: 3, total: 5)])
}

private var kst: Calendar {
  var c = Calendar(identifier: .gregorian)
  c.timeZone = TimeZone(identifier: "Asia/Seoul")!
  return c
}

func kstDay(_ d: Date) -> String {
  let p = kst.dateComponents([.year, .month, .day], from: d)
  return String(format: "%04d-%02d-%02d", p.year!, p.month!, p.day!)
}

// MARK: 그룹 고르기 (위젯 길게 누르기 → 위젯 편집)

struct GroupEntity: AppEntity {
  let id: String
  let name: String
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "그룹"
  static let defaultQuery = GroupQuery()
  var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct GroupQuery: EntityQuery {
  private func all() -> [GroupEntity] { (Snapshot.load()?.groups ?? []).map { GroupEntity(id: $0.id, name: $0.name) } }
  func entities(for identifiers: [String]) async throws -> [GroupEntity] { all().filter { identifiers.contains($0.id) } }
  func suggestedEntities() async throws -> [GroupEntity] { all() }
  func defaultResult() async -> GroupEntity? { all().first }
}

struct SelectGroup: WidgetConfigurationIntent {
  static let title: LocalizedStringResource = "그룹"
  static let description = IntentDescription("위젯에 보여줄 그룹을 골라요.")
  @Parameter(title: "그룹") var group: GroupEntity?
}

// MARK: 타임라인

struct Entry: TimelineEntry {
  let date: Date
  let snap: Snapshot?
  let groupId: String?
}

struct Provider: AppIntentTimelineProvider {
  func placeholder(in context: Context) -> Entry { Entry(date: .now, snap: .sample, groupId: nil) }

  func snapshot(for config: SelectGroup, in context: Context) async -> Entry {
    let snap = Snapshot.load()
    return Entry(date: .now, snap: context.isPreview && snap?.groups.isEmpty != false ? .sample : snap, groupId: config.group?.id)
  }

  func timeline(for config: SelectGroup, in context: Context) async -> Timeline<Entry> {
    let snap = Snapshot.load()
    // 한국 밤 12시에 한 번 더 그려서 어제 숫자를 0으로 바꾼다.
    let midnight = kst.nextDate(after: .now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime)!
    return Timeline(
      entries: [Entry(date: .now, snap: snap, groupId: config.group?.id), Entry(date: midnight, snap: snap, groupId: config.group?.id)],
      policy: .after(midnight.addingTimeInterval(60)))
  }
}

// MARK: 화면 (A안: 그룹 달성 + 내 걸음)

private extension Color {
  static let paper = Color(red: 0x15 / 255, green: 0x19 / 255, blue: 0x16 / 255)
  static let line = Color(red: 0x2B / 255, green: 0x31 / 255, blue: 0x2C / 255)
  static let ink = Color(red: 0xF1 / 255, green: 0xF0 / 255, blue: 0xEA / 255)
  static let soft = Color(red: 0xB4 / 255, green: 0xB7 / 255, blue: 0xB0 / 255)
  static let faint = Color(red: 0x8C / 255, green: 0x91 / 255, blue: 0x8A / 255)
  static let accent = Color(red: 0xB8 / 255, green: 0xF0 / 255, blue: 0x4A / 255)
}

private func num(_ size: CGFloat) -> Font { .custom("BricolageGrotesque-Bold", size: size) }

private func comma(_ n: Int) -> String {
  let f = NumberFormatter()
  f.numberStyle = .decimal
  return f.string(from: NSNumber(value: n)) ?? "\(n)"
}

struct GroupWidgetView: View {
  let entry: Entry

  var body: some View {
    content
      .foregroundStyle(Color.ink)
      .containerBackground(Color.paper, for: .widget)
  }

  @ViewBuilder private var content: some View {
    if let snap = entry.snap, snap.signedIn {
      if let g = snap.groups.first(where: { $0.id == entry.groupId }) ?? snap.groups.first {
        groupView(snap, g).widgetURL(URL(string: "gachimanbo://group?id=\(g.id)&homeWidget"))
      } else {
        message("그룹을\n골라 주세요", "위젯을 길게 눌러 편집")
      }
    } else {
      message("로그인하면\n보여요", "눌러서 앱 열기")
    }
  }

  private func groupView(_ snap: Snapshot, _ g: Snapshot.Group) -> some View {
    // 저장한 날이 지났으면(자정 뒤 앱을 아직 안 열었으면) 오늘 숫자는 0이다.
    let fresh = snap.day == kstDay(entry.date)
    let steps = fresh ? snap.steps : 0
    let done = fresh ? g.done : 0
    let progress = g.goal > 0 ? min(1, Double(steps) / Double(g.goal)) : 0
    let updated = Date(timeIntervalSince1970: snap.updated / 1000)
    return VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 4) {
        Text(g.name).font(.system(size: 12, weight: .bold)).foregroundStyle(Color.soft).lineLimit(1)
        Spacer(minLength: 0)
        if fresh {
          Text("\(updated.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute())) 기준")
            .font(.system(size: 10)).foregroundStyle(Color.faint).lineLimit(1).fixedSize()
        }
      }
      Spacer(minLength: 0)
      HStack(alignment: .firstTextBaseline, spacing: 0) {
        Text("\(done)").font(num(40)).foregroundStyle(done > 0 ? Color.accent : Color.faint)
        Text(" / \(g.total)").font(num(18)).foregroundStyle(Color.faint)
        Text(" 명 달성").font(.system(size: 12))
      }
      .lineLimit(1).minimumScaleFactor(0.6)
      Spacer(minLength: 0)
      VStack(alignment: .leading, spacing: 6) {
        GeometryReader { geo in
          ZStack(alignment: .leading) {
            Capsule().fill(Color.line)
            Capsule().fill(Color.accent).frame(width: geo.size.width * progress)
          }
        }
        .frame(height: 4)
        HStack {
          Text(snap.linked ? "나 \(comma(steps))보" : "걸음 연동 전")
          Spacer(minLength: 4)
          if snap.linked { Text(steps >= g.goal ? "오늘 달성" : "\(comma(g.goal - steps)) 남음").foregroundStyle(steps >= g.goal ? Color.accent : Color.faint) }
        }
        .font(.system(size: 11)).foregroundStyle(Color.faint).lineLimit(1).minimumScaleFactor(0.8)
      }
    }
  }

  private func message(_ title: String, _ caption: String) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      Text("같이만보").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.soft)
      Spacer(minLength: 0)
      Text(title).font(.system(size: 14, weight: .semibold)).lineSpacing(2)
      Spacer(minLength: 0)
      Text(caption).font(.system(size: 11)).foregroundStyle(Color.faint)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

@main
struct GroupWidget: Widget {
  var body: some WidgetConfiguration {
    AppIntentConfiguration(kind: "GroupWidget", intent: SelectGroup.self, provider: Provider()) { entry in
      GroupWidgetView(entry: entry)
    }
    .configurationDisplayName("같이만보 그룹")
    .description("그룹에서 오늘 몇 명이 목표를 채웠는지 보여줘요.")
    .supportedFamilies([.systemSmall])
  }
}
