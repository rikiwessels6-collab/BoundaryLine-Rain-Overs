// Improvements.swift  (1.5.1)
// Announcement line, read-back before recording, quick time entry, what-if restart slider,
// cut-off reminder, undo, version footer, match report PDF, iCloud sync and the first-run guide.
// None of these change a calculation: they all read the same MatchState figures the board shows.

import SwiftUI
import Combine
import UserNotifications

// MARK: - Version

enum AppInfo {
    static var version: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(v) (\(b))"
    }
}

// MARK: - Plain-English text built from the calculated figures

extension MatchState {

    var minimumOversForResult: Int { isFinal ? rules.minValidOversFinal : rules.minValidOvers }

    /// The line an umpire reads to scorers, referee and broadcast. `restart` is when play (re)starts.
    func announcement(restart: Date, plan: EqualOversPlan?, second: SecondInningsWorksheet?) -> String {
        var parts: [String] = ["\(competition.rawValue): play resumes \(TU.shortTime(restart))."]
        if let w = second {
            parts.append("2nd innings: \(w.revisedOvers) overs" + (w.oversLost > 0 ? " (\(w.oversLost) lost)" : "") + ".")
            parts.append("Innings ends \(TU.shortTime(w.revisedCessation)).")
            parts.append(rules.bowlingRestrictionText(for: w.revisedOvers) + ".")
        } else if let p = plan {
            parts.append("\(p.oversPerTeam) overs a side.")
            parts.append("1st innings ends \(TU.shortTime(p.firstCessation)), \(TU.minBetween(p.firstCessation, p.secondStart)) min break, 2nd innings starts \(TU.shortTime(p.secondStart)), match ends \(TU.shortTime(p.secondCessation)).")
            parts.append(rules.bowlingRestrictionText(for: p.oversPerTeam) + ".")
        }
        return parts.joined(separator: " ")
    }

    /// The announcement for the match as it now stands (after the last recorded restart).
    var currentAnnouncement: String {
        if matchPhase == .second || (matchPhase == .summary && secondInningsStarted) {
            let restart = secondInningsDelays.map(\.end).max() ?? secondInningsFirstBall
            return announcement(restart: restart, plan: nil, second: secondInningsLive)
        }
        let restart = firstInningsDelays.map(\.end).max() ?? LS_actualStart
        return announcement(restart: restart, plan: firstInningsPlan, second: nil)
    }

    /// Plain-words check of a stoppage before it is recorded.
    func readBack(stoppedAt rawStart: Date, restart: Date, oversFaced: Int?) -> String {
        let start = onMatchDay(rawStart)
        let lost = TU.minBetween(start, restart)
        var text = "Off \(TU.shortTime(start)), back on \(TU.shortTime(restart)): \(lost) min lost in the \(matchPhase == .second ? "2nd" : "1st") innings."
        if matchPhase == .second, let w = secondInningsPreview(stoppedAt: rawStart, resumingAt: restart) {
            text += "\n\n\(w.revisedOvers) overs in this innings, ends \(TU.shortTime(w.revisedCessation))."
        } else if let p = firstInningsPreview(stoppedAt: rawStart, resumingAt: restart) {
            text += "\n\n\(p.oversPerTeam) overs a side, match ends \(TU.shortTime(p.secondCessation))."
        }
        if let t = oversFaced, matchPhase != .second { text += "\nComplete overs faced: \(t)." }
        return text
    }

    /// Latest restart that still gives the minimum overs for a result, for a stop at `start`.
    func latestRestartForResult(stoppedAt start: Date) -> Date? {
        let rows = restartDeadlines(stoppedAt: start, horizon: 600, limit: 200)
        return rows.filter { $0.overs >= minimumOversForResult }.map(\.latest).max()
    }
}

// MARK: - Undo (any recorded, corrected or deleted stoppage, late start or 2nd-innings start)

final class UndoCenter: ObservableObject {
    static let shared = UndoCenter()
    @Published private(set) var message: String?
    private var point: Snapshot?
    private var token = UUID()

    /// Runs `change`; if it reports success, the state before it can be restored for 10 seconds.
    @discardableResult
    func perform(_ ms: MatchState, _ message: String, _ change: () -> Bool) -> Bool {
        let before = ms.undoPoint()
        guard change() else { return false }
        point = before
        self.message = message
        let t = UUID(); token = t
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            if self?.token == t { self?.clear() }
        }
        return true
    }

    func undo(_ ms: MatchState) {
        guard let p = point else { return }
        ms.restoreUndoPoint(p)
        clear()
        Haptic.success()
    }

    func clear() { point = nil; message = nil }
}

struct UndoBanner: View {
    @EnvironmentObject var ms: MatchState
    @ObservedObject var undo = UndoCenter.shared
    var body: some View {
        if let m = undo.message {
            HStack {
                Text(m).font(.callout.weight(.semibold)).foregroundStyle(Board.text)
                Spacer()
                Button("Undo") { undo.undo(ms) }
                    .font(.headline).foregroundStyle(Board.gold)
                    .frame(minWidth: 64, minHeight: 44)
            }
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(Board.panelHi)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Board.gold.opacity(0.5)))
            .padding(.horizontal, 16)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}

// MARK: - Quick time entry (big buttons instead of the scroll wheel)

struct TimeNudgeBar: View {
    @Binding var time: Date
    var body: some View {
        HStack(spacing: 6) {
            nudge("−5", -5); nudge("−1", -1)
            Button {
                time = TU.wholeMinute(Date()); Haptic.light()
            } label: {
                Text("Now").font(.system(.body, design: .rounded).weight(.heavy))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Board.bg).background(Board.gold)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)
            nudge("+1", 1); nudge("+5", 5)
        }
    }
    private func nudge(_ label: String, _ m: Int) -> some View {
        Button {
            time = TU.addMin(TU.wholeMinute(time), m); Haptic.light()
        } label: {
            Text(label).font(.system(.body, design: .rounded).weight(.heavy)).monospacedDigit()
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Board.text).background(Board.panelHi)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(m > 0 ? "Add \(m) minute\(m == 1 ? "" : "s")" : "Subtract \(-m) minute\(m == -1 ? "" : "s")")
    }
}

// MARK: - Announcement card

struct AnnouncementCard: View {
    let text: String
    @State private var copied = false
    @State private var share = false
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ANNOUNCEMENT").font(.caption.weight(.heavy)).tracking(1.2).foregroundStyle(Board.dim)
            Text(text).font(.body.weight(.semibold)).foregroundStyle(Board.text)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = text; copied = true; Haptic.success()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
                } label: {
                    Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                Button { share = true } label: {
                    Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .font(.callout.weight(.bold)).foregroundStyle(Board.gold)
            .buttonStyle(.plain)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Board.panel)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .sheet(isPresented: $share) { ShareSheet(items: [text]) }
    }
}

// MARK: - Cut-off reminder (local notification; nothing leaves the device)

enum CutOffAlarm {
    static let ids = ["bl.cutoff.10", "bl.cutoff.0"]

    /// Reminders 10 minutes before and at `cutOff`. Calls back false if notifications are off.
    static func schedule(cutOff: Date, competition: String, completion: @escaping (Bool) -> Void) {
        let c = UNUserNotificationCenter.current()
        c.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { DispatchQueue.main.async { completion(false) }; return }
            c.removePendingNotificationRequests(withIdentifiers: ids)
            let items: [(String, Int, String)] = [
                (ids[0], 10, "10 minutes to the cut-off. Play must restart by \(TU.shortTime(cutOff)) for a result."),
                (ids[1], 0, "Cut-off reached (\(TU.shortTime(cutOff))). After this there is no result.")]
            var scheduled = 0
            for (id, before, body) in items {
                let fire = cutOff.addingTimeInterval(Double(-before * 60))
                let wait = fire.timeIntervalSinceNow
                guard wait > 1 else { continue }
                let content = UNMutableNotificationContent()
                content.title = "\(competition) cut-off"
                content.body = body
                content.sound = .default
                c.add(UNNotificationRequest(identifier: id, content: content,
                                            trigger: UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)))
                scheduled += 1
            }
            DispatchQueue.main.async { completion(scheduled > 0) }
        }
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }
}

struct CutOffRow: View {
    @EnvironmentObject var ms: MatchState
    let stoppedAt: Date
    @State private var setFor: Date?
    @State private var failed = false

    var body: some View {
        if let cut = ms.latestRestartForResult(stoppedAt: stoppedAt) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Last restart for a result (\(ms.minimumOversForResult) overs)").foregroundStyle(Board.dim)
                    Spacer()
                    Text(TU.shortTime(cut)).font(.headline.monospacedDigit()).foregroundStyle(Board.stop)
                }
                .font(.subheadline)
                Button {
                    if setFor == cut { CutOffAlarm.cancel(); setFor = nil; return }
                    CutOffAlarm.schedule(cutOff: cut, competition: ms.competition.rawValue) { ok in
                        if ok { setFor = cut; failed = false; Haptic.success() } else { failed = true; Haptic.warning() }
                    }
                } label: {
                    Label(setFor == cut ? "Reminder set for \(TU.shortTime(TU.addMin(cut, -10))) · tap to cancel"
                                        : "Remind me 10 min before the cut-off",
                          systemImage: setFor == cut ? "bell.fill" : "bell")
                        .font(.callout.weight(.semibold)).foregroundStyle(Board.gold)
                        .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                }
                .buttonStyle(.plain)
                if failed {
                    Text("Couldn't set it: allow notifications for BoundaryLine GWL in Settings, or the cut-off is under 10 minutes away.")
                        .font(.caption).foregroundStyle(Board.stop)
                }
            }
        }
    }
}

// MARK: - Match report (PDF)

enum MatchReport {
    static func html(_ ms: MatchState) -> String {
        func esc(_ s: String) -> String {
            s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
             .replacingOccurrences(of: ">", with: "&gt;")
        }
        let df = DateFormatter(); df.dateStyle = .full
        let plan = ms.firstInningsPlan
        var rows = ""
        func row(_ a: String, _ b: String) { rows += "<tr><td>\(esc(a))</td><td>\(esc(b))</td></tr>" }
        if ms.LS_actualStart > ms.gameStartTime {
            row("Late start", "\(TU.shortTime(ms.gameStartTime)) – \(TU.shortTime(ms.LS_actualStart)) · \(TU.minBetween(ms.gameStartTime, ms.LS_actualStart)) min")
        }
        for d in ms.firstInningsDelays.sorted(by: { $0.start < $1.start }) {
            row("1st innings stoppage", "\(TU.shortTime(d.start)) – \(TU.shortTime(d.end)) · \(d.duration) min")
        }
        for d in ms.secondInningsDelays.sorted(by: { $0.start < $1.start }) {
            row("2nd innings stoppage", "\(TU.shortTime(d.start)) – \(TU.shortTime(d.end)) · \(d.duration) min")
        }
        if rows.isEmpty { rows = "<tr><td colspan=2>No time lost.</td></tr>" }
        let teams = [ms.teamA, ms.teamB].filter { !$0.isEmpty }.joined(separator: " v ")
        var second = ""
        if ms.secondInningsStarted {
            let w = ms.secondInningsLive
            second = """
            <h2>2nd innings</h2><table>
            <tr><td>First ball</td><td>\(TU.shortTime(ms.secondInningsFirstBall))</td></tr>
            <tr><td>Overs</td><td><b>\(w.revisedOvers)</b>\(w.oversLost > 0 ? " (\(w.oversLost) lost)" : "")</td></tr>
            <tr><td>Innings ends</td><td>\(TU.shortTime(w.revisedCessation))</td></tr></table>
            """
        }
        return """
        <html><head><meta charset="utf-8"><style>
        body { font-family: -apple-system, Helvetica; font-size: 11pt; color: #111; }
        h1 { font-size: 20pt; margin: 0 0 2pt 0; } h2 { font-size: 13pt; margin: 16pt 0 4pt 0; border-bottom: 1px solid #999; }
        .sub { color: #555; margin-bottom: 10pt; } table { width: 100%; border-collapse: collapse; }
        td { padding: 4pt 6pt; border-bottom: 1px solid #ddd; vertical-align: top; } td:first-child { width: 38%; color: #444; }
        pre { font-family: Menlo, Courier; font-size: 8.5pt; white-space: pre-wrap; } .foot { color: #777; font-size: 8pt; margin-top: 14pt; }
        </style></head><body>
        <h1>\(esc(ms.competition.fullName))\(ms.isFinal ? " – Final" : "")</h1>
        <div class="sub">\(esc(teams.isEmpty ? "Match report" : teams))\(ms.venue.isEmpty ? "" : " · " + esc(ms.venue)) · \(esc(df.string(from: ms.gameStartTime)))</div>
        <h2>Match</h2><table>
        <tr><td>Scheduled start</td><td>\(TU.shortTime(ms.gameStartTime))</td></tr>
        <tr><td>First ball</td><td>\(TU.shortTime(ms.LS_actualStart))</td></tr>
        <tr><td>Overs a side (1st innings)</td><td><b>\(plan.oversPerTeam)</b></td></tr>
        <tr><td>Innings break</td><td>\(TU.minBetween(plan.firstCessation, plan.secondStart)) min</td></tr>
        <tr><td>1st innings ends</td><td>\(TU.shortTime(plan.firstCessation))</td></tr>
        <tr><td>Match ends</td><td>\(TU.shortTime(ms.secondInningsStarted ? ms.secondInningsLive.revisedCessation : plan.secondCessation))</td></tr>
        <tr><td>Bowlers</td><td>\(esc(ms.rules.bowlingRestrictionText(for: plan.oversPerTeam)))</td></tr></table>
        <h2>Time lost</h2><table>\(rows)</table>
        \(second)
        <h2>Working (Appendix J)</h2><pre>\(esc(ms.generateSummary()))</pre>
        <div class="foot">BoundaryLine GWL \(AppInfo.version) · \(esc(ms.rules.almanacVersion)) · Check figures against the Playing Conditions before announcing.</div>
        </body></html>
        """
    }

    /// A4 PDF of the report, written to a temporary file named for the match.
    static func pdf(_ ms: MatchState) -> URL? {
        let renderer = UIPrintPageRenderer()
        renderer.addPrintFormatter(UIMarkupTextPrintFormatter(markupText: html(ms)), startingAtPageAt: 0)
        let page = CGRect(x: 0, y: 0, width: 595.2, height: 841.8)
        renderer.setValue(page, forKey: "paperRect")
        renderer.setValue(page.insetBy(dx: 40, dy: 44), forKey: "printableRect")
        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, page, nil)
        for i in 0..<max(1, renderer.numberOfPages) {
            UIGraphicsBeginPDFPage()
            renderer.drawPage(at: i, in: UIGraphicsGetPDFContextBounds())
        }
        UIGraphicsEndPDFContext()
        let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
        let name = "\(ms.competition.rawValue) match report \(df.string(from: ms.gameStartTime)).pdf"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do { try (data as Data).write(to: url); return url } catch { return nil }
    }
}

// MARK: - iCloud sync (the current match, between your own devices; off until switched on)

final class CloudSync: ObservableObject {
    static let shared = CloudSync()
    static let enabledKey = "bl.icloudSync.enabled"
    private static let matchKey = "bl.currentMatch.v1"
    private static let seenKey = "bl.icloudSync.lastSeen"

    struct Payload: Codable {
        var snapshot: Snapshot
        var modified: Date
        var deviceID: String
        var deviceName: String
    }

    @Published var enabled: Bool = UserDefaults.standard.bool(forKey: CloudSync.enabledKey) {
        didSet {
            UserDefaults.standard.set(enabled, forKey: Self.enabledKey)
            if enabled { NSUbiquitousKeyValueStore.default.synchronize(); check() }
        }
    }
    /// A newer match from another of your devices, waiting for you to load or ignore it.
    @Published var incoming: Payload?

    private let kvs = NSUbiquitousKeyValueStore.default
    private var bag = Set<AnyCancellable>()
    private weak var ms: MatchState?
    private var lastPushed: Data?
    private static var deviceID: String { UIDevice.current.identifierForVendor?.uuidString ?? "unknown" }

    static func encode(_ p: Payload) -> Data? { try? JSONEncoder().encode(p) }
    static func decode(_ d: Data) -> Payload? { try? JSONDecoder().decode(Payload.self, from: d) }

    func attach(_ ms: MatchState) {
        guard self.ms !== ms else { return }
        self.ms = ms
        NotificationCenter.default.publisher(for: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: kvs)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.check() }
            .store(in: &bag)
        ms.objectWillChange
            .debounce(for: .seconds(2), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in self?.push() }
            .store(in: &bag)
        if enabled { kvs.synchronize(); check() }
    }

    func push() {
        guard enabled, let ms, ms.matchIsActive, incoming == nil else { return }
        let snap = ms.undoPoint()
        // Push only when the match itself changed (ignore id/label/time stamps of the snapshot).
        var probe = snap; probe.id = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
        probe.createdAt = Date(timeIntervalSince1970: 0)
        let sig = try? JSONEncoder().encode(probe)
        guard sig != lastPushed else { return }
        lastPushed = sig
        let p = Payload(snapshot: snap, modified: Date(), deviceID: Self.deviceID, deviceName: UIDevice.current.name)
        guard let data = Self.encode(p) else { return }
        kvs.set(data, forKey: Self.matchKey)
        UserDefaults.standard.set(p.modified.timeIntervalSince1970, forKey: Self.seenKey)
        kvs.synchronize()
    }

    func check() {
        guard enabled, let data = kvs.data(forKey: Self.matchKey), let p = Self.decode(data) else { return }
        let seen = UserDefaults.standard.double(forKey: Self.seenKey)
        if p.deviceID != Self.deviceID && p.modified.timeIntervalSince1970 > seen + 0.5 { incoming = p }
    }

    func load() {
        guard let p = incoming, let ms else { return }
        UserDefaults.standard.set(p.modified.timeIntervalSince1970, forKey: Self.seenKey)
        incoming = nil
        ms.restoreUndoPoint(p.snapshot)
        lastPushed = nil
    }

    func ignore() {
        if let p = incoming { UserDefaults.standard.set(p.modified.timeIntervalSince1970, forKey: Self.seenKey) }
        incoming = nil
    }
}

struct CloudSyncBanner: View {
    @ObservedObject var sync = CloudSync.shared
    var body: some View {
        if let p = sync.incoming {
            VStack(alignment: .leading, spacing: 10) {
                Label("Newer match on \(p.deviceName)", systemImage: "icloud.and.arrow.down")
                    .font(.headline).foregroundStyle(Board.text)
                Text("\(p.snapshot.competitionCode ?? "") · updated \(TU.shortTime(p.modified)). Loading it replaces the match on this device.")
                    .font(.callout).foregroundStyle(Board.dim)
                HStack(spacing: 10) {
                    BigActionButton(title: "Load it", systemImage: "arrow.down.circle.fill", color: Board.rain,
                                    foreground: Board.bg) { sync.load(); Haptic.success() }
                    BigActionButton(title: "Keep mine", systemImage: "xmark", color: Board.panelHi) { sync.ignore() }
                }
            }
            .padding(16)
            .background(Board.panel)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Board.rain.opacity(0.6)))
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - Footer: version and match set-up, so two devices can be compared at a glance

struct MatchFooter: View {
    @EnvironmentObject var ms: MatchState
    @ObservedObject var sync = CloudSync.shared
    var body: some View {
        VStack(spacing: 4) {
            Text("\(ms.competition.rawValue) · start \(TU.shortTime(ms.gameStartTime)) · first ball \(TU.shortTime(ms.LS_actualStart))")
            Text("BoundaryLine GWL \(AppInfo.version)\(sync.enabled ? " · iCloud sync on" : "")")
        }
        .font(.caption.monospacedDigit()).foregroundStyle(Board.dim)
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }
}

// MARK: - First-run guide

struct WalkthroughSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    private let pages: [(String, String, String)] = [
        ("trophy.fill", "1. Pick the competition",
         "Choose the competition on the home screen. Its 2026–27 Playing Conditions are built in and locked for the match."),
        ("clock.fill", "2. Set the start and first ball",
         "Enter the scheduled start. Tap “First ball bowled now”, or record the first ball at the expected time."),
        ("cloud.rain.fill", "3. When you come off",
         "Tap “Rain stoppage”, add when play stopped and a restart time. Drag the slider to try other times. When play restarts, record it, then copy the announcement for the scorers.")]

    var body: some View {
        VStack(spacing: 20) {
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { i in
                    VStack(spacing: 18) {
                        Image(systemName: pages[i].0).font(.system(size: 64)).foregroundStyle(Board.gold)
                        Text(pages[i].1).font(.system(.title, design: .rounded).weight(.heavy)).foregroundStyle(Board.text)
                        Text(pages[i].2).font(.title3).foregroundStyle(Board.dim).multilineTextAlignment(.center)
                            .frame(maxWidth: 520)
                    }
                    .padding(.horizontal, 30)
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            BigActionButton(title: page < pages.count - 1 ? "Next" : "Start using the app",
                            systemImage: page < pages.count - 1 ? "arrow.right" : "checkmark",
                            color: Board.gold, foreground: Board.bg) {
                if page < pages.count - 1 { withAnimation { page += 1 } } else { dismiss() }
            }
            .padding(.horizontal, 24)
            Button("Skip") { dismiss() }.foregroundStyle(Board.dim).padding(.bottom, 12)
        }
        .padding(.top, 30)
        .background(Board.bg.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}

enum Walkthrough {
    static let key = "bl.walkthrough.seen"
    static var shouldShow: Bool {
        if ProcessInfo.processInfo.arguments.contains(where: { $0.hasPrefix("-blDemo") || $0.hasPrefix("-XCTest") }) { return false }
        if NSClassFromString("XCTestCase") != nil { return false }
        return !UserDefaults.standard.bool(forKey: key)
    }
}
