import SwiftUI

// MARK: - Scoreboard palette (dark, high contrast, readable in sun and under lights)

enum Board {
    static let bg        = Color(red: 0.035, green: 0.075, blue: 0.060)
    static let panel     = Color(red: 0.070, green: 0.130, blue: 0.105)
    static let panelHi   = Color(red: 0.100, green: 0.175, blue: 0.140)
    static let line      = Color.white.opacity(0.10)
    static let text      = Color.white
    static let dim       = Color.white.opacity(0.62)
    static let gold      = Color(red: 0.93, green: 0.80, blue: 0.45)
    static let pitch     = Color(red: 0.20, green: 0.78, blue: 0.48)
    static let rain      = Color(red: 0.38, green: 0.68, blue: 0.95)
    static let stop      = Color(red: 0.93, green: 0.33, blue: 0.27)
}

// MARK: - Root of the match-day experience

struct MatchDayView: View {
    @EnvironmentObject var ms: MatchState
    @State private var showWorking = false
    @State private var showShare = false

    var body: some View {
        VStack(spacing: 0) {
            PhasePicker(phase: $ms.matchPhase)
                .padding(.horizontal, 16).padding(.bottom, 10)
            ScrollView {
                VStack(spacing: 14) {
                    CloudSyncBanner().padding(.horizontal, -16)
                    switch ms.matchPhase {
                    case .before:  BeforePlayPanel()
                    case .first:   FirstInningsPanel()
                    case .second:  SecondInningsPanel()
                    case .summary: SummaryPanel(showShare: $showShare)
                    }
                    Button { showWorking = true } label: {
                        Label("Show working (Appendix J sheets)", systemImage: "list.number")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(Board.dim)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                    }
                    .buttonStyle(.plain)
                    MatchFooter()
                }
                .padding(.horizontal, 16).padding(.bottom, 90)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Board.bg.ignoresSafeArea())
        .overlay(alignment: .bottom) { UndoBanner().padding(.bottom, 8) }
        .sheet(isPresented: $showWorking) { WorkingSheet().environmentObject(ms) }
        .sheet(isPresented: $showShare) { ShareSheet(items: [ms.generateSummary()]) }
    }
}

// MARK: - Phase picker

struct PhasePicker: View {
    @Binding var phase: MatchPhase
    var body: some View {
        HStack(spacing: 6) {
            ForEach(MatchPhase.allCases, id: \.self) { p in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { phase = p }
                    Haptic.light()
                } label: {
                    Text(p.rawValue)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(phase == p ? Board.bg : Board.text)
                        .background(phase == p ? Board.gold : Board.panel)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(phase == p ? .isSelected : [])
            }
        }
    }
}

// MARK: - Building blocks

/// The figures an umpire announces, in scoreboard type.
struct AnswerBoard: View {
    let caption: String
    let headline: String
    let headlineUnit: String
    let rows: [(String, String)]
    var note: String? = nil
    var tint: Color = Board.gold

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(caption.uppercased())
                .font(.caption.weight(.heavy)).tracking(1.2)
                .foregroundStyle(tint)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(headline)
                    .font(.system(size: 84, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Board.text)
                    .minimumScaleFactor(0.5).lineLimit(1)
                Text(headlineUnit)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Board.dim)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                      alignment: .leading, spacing: 10) {
                ForEach(rows.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(rows[i].0)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Board.dim)
                        Text(rows[i].1)
                            .font(.system(.title2, design: .rounded).weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(Board.text)
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Board.panelHi)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            if let note {
                Text(note).font(.footnote).foregroundStyle(Board.dim)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Board.panel)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Board.line))
    }
}

struct BigActionButton: View {
    let title: String
    let systemImage: String
    let color: Color
    var foreground: Color = .white
    let action: () -> Void
    var body: some View {
        Button {
            action()
        } label: {
            Label(title, systemImage: systemImage)
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .frame(maxWidth: .infinity, minHeight: 64)
                .foregroundStyle(foreground)
                .background(color)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct BoardSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(.caption.weight(.heavy)).tracking(1.2)
                .foregroundStyle(Board.dim)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Board.panel)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct BoardTimeRow: View {
    let label: String
    @Binding var time: Date
    var body: some View {
        HStack {
            Text(label).font(.body.weight(.semibold)).foregroundStyle(Board.text)
            Spacer()
            DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .environment(\.colorScheme, .dark)
        }
    }
}

/// A time that stays blank until the umpire adds it.
struct OptionalTimeRow: View {
    let label: String
    @Binding var time: Date?
    var body: some View {
        HStack {
            Text(label).font(.body.weight(.semibold)).foregroundStyle(Board.text)
            Spacer()
            if let t = time {
                DatePicker("", selection: Binding(get: { t }, set: { time = $0 }), displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .environment(\.colorScheme, .dark)
                Button { time = nil } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Board.dim)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear \(label)")
            } else {
                Button {
                    time = Calendar.current.dateInterval(of: .minute, for: Date())?.start ?? Date()
                } label: {
                    Text("Add time")
                        .font(.body.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .foregroundStyle(Board.gold)
                        .overlay(Capsule().stroke(Board.gold.opacity(0.6)))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct BlockingBanner: View {
    let warnings: [ValidationWarning]
    var body: some View {
        if !warnings.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(warnings) { w in
                    Label(w.message, systemImage: "exclamationmark.octagon.fill")
                        .font(.callout.weight(.semibold))
                }
            }
            .foregroundStyle(.white)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Board.stop)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}

struct RulesFooter: View {
    @EnvironmentObject var ms: MatchState
    let overs: Int
    var body: some View {
        BoardSection(title: "Bowlers and fielding") {
            Text(ms.rules.bowlingRestrictionText(for: overs))
                .font(.body.weight(.semibold)).foregroundStyle(Board.text)
            PowerplayDisplay(competition: ms.competition, rules: ms.rules, overs: overs)
                .foregroundStyle(Board.text)
            let minimum = ms.isFinal ? ms.rules.minValidOversFinal : ms.rules.minValidOvers
            if overs < minimum {
                Label("Below the \(minimum)-over minimum for a result", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout.weight(.bold)).foregroundStyle(Board.stop)
            }
            if ms.competition.isInternational {
                Text("ICC: DLS targets are not calculated by this app.")
                    .font(.footnote).foregroundStyle(Board.dim)
            }
        }
    }
}

// MARK: - Before play

struct BeforePlayPanel: View {
    @EnvironmentObject var ms: MatchState
    @State private var firstBall = Date()

    private var plan: EqualOversPlan { ms.firstInningsPlan }
    private var lateBy: Int { TU.minBetween(ms.gameStartTime, ms.LS_actualStart) }

    var body: some View {
        VStack(spacing: 14) {
            AnswerBoard(
                caption: lateBy > 0 ? "If play starts at \(TU.shortTime(ms.LS_actualStart))" : "Full match",
                headline: "\(plan.oversPerTeam)", headlineUnit: "overs a side",
                rows: [("Innings break", "\(TU.minBetween(plan.firstCessation, plan.secondStart)) min"),
                       ("1st innings ends", TU.shortTime(plan.firstCessation)),
                       ("2nd innings starts", TU.shortTime(plan.secondStart)),
                       ("Match ends", TU.shortTime(plan.secondCessation))],
                note: lateBy > 0 ? "Late start: \(lateBy) min lost." : nil)

            BoardSection(title: "Start of play") {
                BoardTimeRow(label: "Scheduled start", time: Binding(
                    get: { ms.gameStartTime },
                    set: { ms.setScheduledStart(clock: $0) }))
                BoardTimeRow(label: "Expected first ball", time: Binding(
                    get: { ms.LS_actualStart },
                    set: { ms.LS_actualStart = max(ms.onMatchDay($0), ms.gameStartTime); ms.updateIntervalIfNeeded() }))
                if let latest = ms.latestPermissibleStart {
                    HStack {
                        Text("Latest first ball (5 overs a side)").foregroundStyle(Board.dim)
                        Spacer()
                        Text(TU.shortTime(latest)).font(.headline.monospacedDigit())
                            .foregroundStyle(ms.LS_actualStart > latest ? Board.stop : Board.gold)
                    }
                    .font(.subheadline)
                }
            }

            BigActionButton(title: "First ball bowled now", systemImage: "figure.cricket", color: Board.pitch,
                            foreground: Board.bg) {
                ms.recordFirstBall(at: Date())
                Haptic.success()
            }
            Button("Record first ball at the expected time instead") {
                ms.recordFirstBall(at: ms.LS_actualStart)
                Haptic.success()
            }
            .font(.callout.weight(.semibold)).foregroundStyle(Board.gold)

            RulesFooter(overs: plan.oversPerTeam)
        }
    }
}

// MARK: - Stoppage calculator (shared by both innings)
// Used after the umpires come off: enter when play stopped and a proposed restart, read the overs,
// and record the stoppage once play actually restarts.

struct StoppageControl: View {
    @EnvironmentObject var ms: MatchState
    @State private var oversFaced: Int? = nil
    @State private var stoppedAtValue: Date? = nil
    @State private var restartAtValue: Date? = nil
    @State private var message: String?
    @State private var recorded = false
    @State private var open = false
    @State private var showStartBy = false
    @State private var confirming = false

    #if DEBUG
    /// Debug-only screenshot set-up: opens the calculator with these times and the start-by table.
    static var demo: (Date, Date)?
    #endif

    static func nowToMinute() -> Date {
        Calendar.current.dateInterval(of: .minute, for: Date())?.start ?? Date()
    }
    /// A restart clock time earlier than the stop time is the next day (after midnight).
    private var restart: Date? {
        guard let s = stoppedAtValue, let r = restartAtValue else { return nil }
        return r <= s ? TU.addMin(r, 24 * 60) : r
    }
    /// The restart clock time is the same as or before the stop, so it would be read as after midnight.
    private var restartIsNextDay: Bool {
        guard let s = stoppedAtValue, let r = restartAtValue else { return false }
        return TU.restartIsNextDay(stop: s, restart: r)
    }

    var body: some View {
        VStack(spacing: 12) {
            if open { form } else {
                BigActionButton(title: "Rain stoppage: work out the restart", systemImage: "cloud.rain.fill",
                                color: Board.rain, foreground: Board.bg) {
                    stoppedAtValue = nil
                    restartAtValue = nil
                    oversFaced = nil
                    message = nil; recorded = false
                    withAnimation { open = true }
                }
                if recorded {
                    Text("Stoppage recorded. The board above shows the revised match.")
                        .font(.callout).foregroundStyle(Board.pitch)
                }
            }
        }
        .onAppear {
            // A stoppage started with the earlier live button is carried into the form.
            if let o = ms.openStoppageStart { stoppedAtValue = o; ms.cancelOpenStoppage(); open = true }
        }
        #if DEBUG
        .task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            if let d = StoppageControl.demo { stoppedAtValue = d.0; restartAtValue = d.1; open = true; showStartBy = true }
        }
        #endif
    }

    private var form: some View {
        VStack(spacing: 12) {
            BoardSection(title: "Rain stoppage") {
                OptionalTimeRow(label: "Play stopped at", time: $stoppedAtValue)
                OptionalTimeRow(label: "Restart at", time: $restartAtValue)
                if ms.matchPhase != .second {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Complete overs faced").font(.body.weight(.semibold)).foregroundStyle(Board.text)
                            Text("For the termination check. Ignore balls of an unfinished over: 12.3 → 12.")
                                .font(.caption).foregroundStyle(Board.dim)
                        }
                        Spacer()
                        if let o = oversFaced {
                            Stepper("\(o)", value: Binding(get: { o }, set: { oversFaced = $0 }), in: 0...ms.rules.maxOversPerTeam)
                                .fixedSize().foregroundStyle(Board.text)
                            Button { oversFaced = nil } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Board.dim) }
                                .buttonStyle(.plain)
                        } else {
                            Button { oversFaced = 0 } label: {
                                Text("Add").font(.body.weight(.semibold))
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .foregroundStyle(Board.gold)
                                    .overlay(Capsule().stroke(Board.gold.opacity(0.6)))
                            }.buttonStyle(.plain)
                        }
                    }
                }
                if ms.matchPhase == .second {
                    VStack(alignment: .leading, spacing: 6) {
                        Stepper(value: $ms.secondInningsCompletedOvers, in: 0...ms.rules.maxOversPerTeam) {
                            Text("Overs bowled: \(ms.secondInningsCompletedOvers).\(ms.secondInningsCompletedBalls)")
                                .font(.body.weight(.semibold).monospacedDigit()).foregroundStyle(Board.text)
                        }
                        Stepper(value: $ms.secondInningsCompletedBalls, in: 0...5) {
                            Text("Balls in the unfinished over").foregroundStyle(Board.dim)
                        }
                        Text("At the stoppage. The app checks the revised overs against this.")
                            .font(.caption).foregroundStyle(Board.dim)
                    }
                }
                if let s = stoppedAtValue, let r = restart {
                    HStack {
                        Text("Time off").foregroundStyle(Board.dim)
                        Spacer()
                        Text("\(TU.minBetween(s, r)) min").font(.headline.monospacedDigit()).foregroundStyle(Board.rain)
                    }
                    if restartIsNextDay {
                        Label("The restart is earlier than the stop, so it counts as after midnight. Check both times.",
                              systemImage: "moon.zzz.fill")
                            .font(.callout.weight(.semibold)).foregroundStyle(Board.stop)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Slider(value: Binding(
                            get: { Double(min(300, max(1, TU.minBetween(s, r)))) },
                            set: { restartAtValue = TU.addMin(TU.wholeMinute(s), Int($0.rounded())) }),
                               in: 1...300, step: 1)
                            .tint(Board.rain)
                        Text("Drag to try other restart times").font(.caption).foregroundStyle(Board.dim)
                    }
                    result(stoppedAt: s, restart: r)
                } else {
                    Text(stoppedAtValue == nil ? "Add when play stopped." : "Add a restart time to see the overs.")
                        .font(.callout).foregroundStyle(Board.dim)
                }
            }
            if let s = stoppedAtValue {
                BoardSection(title: "Cut-off") { CutOffRow(stoppedAt: s) }
                startByTable(stoppedAt: s)
            }
            BigActionButton(title: "Record stoppage (play restarted)", systemImage: "checkmark.circle.fill",
                            color: restart == nil ? Board.panelHi : Board.pitch,
                            foreground: restart == nil ? Board.dim : Board.bg) {
                guard stoppedAtValue != nil, restart != nil else {
                    message = "Add both times first."; Haptic.warning(); return
                }
                confirming = true
            }
            .alert(confirmTitle, isPresented: $confirming) {
                Button(confirmButton) { record() }
                Button("Change", role: .cancel) { }
            } message: {
                Text(readBackText)
            }
            if let message {
                Text(message).font(.callout.weight(.semibold)).foregroundStyle(Board.stop)
            }
            Button("Cancel") { withAnimation { open = false }; message = nil }
                .font(.callout.weight(.semibold)).foregroundStyle(Board.dim)
        }
        .onChange(of: stoppedAtValue) { _, _ in message = nil }
        .onChange(of: restartAtValue) { _, _ in message = nil }
    }

    private var confirmTitle: String { restartIsNextDay ? "Restart after midnight?" : "Check before recording" }
    private var confirmButton: String { restartIsNextDay ? "Yes, after midnight" : "Record" }

    private var readBackText: String {
        guard let s = stoppedAtValue, let r = restart else { return "" }
        let text = ms.readBack(stoppedAt: s, restart: r, oversFaced: ms.matchPhase == .second ? nil : oversFaced)
        guard restartIsNextDay else { return text }
        return "The restart time is earlier than the stop time, so it is read as the next day: \(TU.minBetween(ms.onMatchDay(s), r)) min off.\n\n" + text
    }

    private func record() {
        guard let s = stoppedAtValue, let r = restart else { return }
        var error: String?
        UndoCenter.shared.perform(ms, "Stoppage \(TU.shortTime(ms.onMatchDay(s)))–\(TU.shortTime(r)) recorded") {
            error = ms.recordStoppage(from: s, to: r)
            if error == nil, ms.matchPhase != .second { ms.firstInningsOversFaced = oversFaced }
            return error == nil
        }
        message = error
        if error == nil {
            Haptic.success(); recorded = true
            withAnimation { open = false }
        } else { Haptic.warning() }
    }

    @ViewBuilder private func result(stoppedAt: Date, restart: Date) -> some View {
        if ms.matchPhase == .second, let w = ms.secondInningsPreview(stoppedAt: stoppedAt, resumingAt: restart) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Restart at \(TU.shortTime(restart)):").font(.subheadline).foregroundStyle(Board.dim)
                Text("\(w.revisedOvers) overs in this innings").font(.system(.title, design: .rounded).weight(.heavy))
                    .foregroundStyle(Board.gold)
                Text("\(w.oversLost) overs lost · innings ends \(TU.shortTime(w.revisedCessation))")
                    .font(.headline).foregroundStyle(Board.text)
                if let end = ms.secondInningsEndMessage(w) {
                    Label(end, systemImage: "flag.slash.fill")
                        .font(.callout.weight(.bold)).foregroundStyle(Board.stop)
                }
                AnnouncementCard(text: ms.announcement(restart: restart, plan: nil, second: w))
                    .padding(.top, 6)
            }
        } else if let p = ms.firstInningsPreview(stoppedAt: stoppedAt, resumingAt: restart) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Restart at \(TU.shortTime(restart)):").font(.subheadline).foregroundStyle(Board.dim)
                Text("\(p.oversPerTeam) overs a side").font(.system(.title, design: .rounded).weight(.heavy))
                    .foregroundStyle(Board.gold)
                Text("1st innings ends \(TU.shortTime(p.firstCessation)) · break \(TU.minBetween(p.firstCessation, p.secondStart)) min · match ends \(TU.shortTime(p.secondCessation))")
                    .font(.headline).foregroundStyle(Board.text)
                AnnouncementCard(text: ms.announcement(restart: restart, plan: p, second: nil))
                    .padding(.top, 6)
                if let t = oversFaced {
                    let c = ms.terminationCheck(restartingAt: restart, oversFaced: t,
                        totalLost: max(0, TU.minBetween(ms.gameStartTime, ms.LS_actualStart)) + ms.C_playingTimeLost + TU.minBetween(ms.onMatchDay(stoppedAt), restart))
                    if c.terminated {
                        Label("1st innings TERMINATED: only \(TU.fmtOvers(c.potentialOvers)) overs possible after the restart, \(t) already faced. 2nd innings: \(c.secondInningsOvers) overs.",
                              systemImage: "flag.slash.fill")
                            .font(.callout.weight(.bold)).foregroundStyle(Board.stop)
                    } else {
                        Text("Termination check: \(TU.fmtOvers(c.potentialOvers)) overs possible after the restart > \(t) faced, so the innings continues.")
                            .font(.footnote).foregroundStyle(Board.dim)
                    }
                } else if ms.firstInningsPlayed(before: stoppedAt) >= p.inningsMinutes {
                    Label("Long innings already: add Overs faced to check for termination.",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.callout.weight(.semibold)).foregroundStyle(Board.stop)
                }
            }
        } else {
            Text("Restart must be after play stopped.").font(.callout).foregroundStyle(Board.stop)
        }
    }

    @ViewBuilder private func startByTable(stoppedAt: Date) -> some View {
        let rows = ms.restartDeadlines(stoppedAt: stoppedAt, limit: 4)
        if !rows.isEmpty {
            Button { withAnimation { showStartBy.toggle() } } label: {
                Label(showStartBy ? "Hide start-by times" : "Show start-by times (latest restart for each overs figure)",
                      systemImage: showStartBy ? "chevron.up" : "chevron.down")
                    .font(.callout.weight(.semibold)).foregroundStyle(Board.gold)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
        }
        if showStartBy && !rows.isEmpty {
            BoardSection(title: ms.matchPhase == .second ? "Start by (overs this innings)" : "Start by (overs a side)") {
                ForEach(rows, id: \.overs) { row in
                    HStack {
                        Text("\(row.overs) overs").font(.headline.monospacedDigit()).foregroundStyle(Board.text)
                        Spacer()
                        Text("restart by \(TU.shortTime(row.latest))")
                            .font(.headline.monospacedDigit()).foregroundStyle(Board.gold)
                    }
                }
                Text("Latest restart that still gives that many overs, from a stop at \(TU.shortTime(stoppedAt)).")
                    .font(.footnote).foregroundStyle(Board.dim)
            }
        }
    }
}

// MARK: - Recorded stoppages (tap to correct)

struct StoppageListSection: View {
    @EnvironmentObject var ms: MatchState
    let second: Bool
    @State private var editing: InningsDelay?
    @State private var editingLateStart = false

    private var delays: [InningsDelay] { (second ? ms.secondInningsDelays : ms.firstInningsDelays).sorted { $0.start < $1.start } }

    var body: some View {
        if !delays.isEmpty || (!second && ms.LS_actualStart > ms.gameStartTime) {
            BoardSection(title: ms.matchPhase == .summary
                         ? (second ? "Time lost: 2nd innings" : "Time lost: 1st innings")
                         : "Time lost") {
                if !second && ms.LS_actualStart > ms.gameStartTime {
                    Button { editingLateStart = true } label: {
                        row(label: "Late start", from: ms.gameStartTime, to: ms.LS_actualStart, editable: true)
                    }
                    .buttonStyle(.plain)
                }
                ForEach(delays) { d in
                    Button { editing = d } label: {
                        row(label: second && d.start == ms.A3_startOfInnings ? "Delayed start" : "Stoppage",
                            from: d.start, to: d.end, editable: true)
                    }
                    .buttonStyle(.plain)
                }
                if !second, ms.matchPhase == .first, ms.undoFirstInningsDelays != nil {
                    Button("Undo last change") { ms.undoLastFirstInningsChange() }
                        .font(.callout.weight(.semibold)).foregroundStyle(Board.gold)
                }
            }
            .sheet(item: $editing) { d in
                StoppageEditSheet(delay: d, second: second).environmentObject(ms)
            }
            .sheet(isPresented: $editingLateStart) {
                LateStartEditSheet().environmentObject(ms)
            }
        }
    }

    private func row(label: String, from: Date, to: Date, editable: Bool = false) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.subheadline.weight(.semibold)).foregroundStyle(Board.text)
                Text("\(TU.shortTime(from)) – \(TU.shortTime(to))")
                    .font(.caption.monospacedDigit()).foregroundStyle(Board.dim)
            }
            Spacer()
            Text("\(TU.minBetween(from, to)) min").font(.headline.monospacedDigit()).foregroundStyle(Board.rain)
            if editable { Image(systemName: "pencil").foregroundStyle(Board.dim) }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

struct LateStartEditSheet: View {
    @EnvironmentObject var ms: MatchState
    @Environment(\.dismiss) private var dismiss
    @State private var firstBall = Date()
    @State private var failed = false

    var body: some View {
        NavigationStack {
            Form {
                HStack {
                    Text("Scheduled start"); Spacer()
                    Text(TU.shortTime(ms.gameStartTime)).monospacedDigit().foregroundStyle(.secondary)
                }
                DatePicker("First ball", selection: $firstBall, displayedComponents: .hourAndMinute)
                Text("Late start: \(TU.minBetween(ms.gameStartTime, ms.onMatchDay(firstBall))) min").monospacedDigit()
                if failed {
                    Text("The first ball can't be after a recorded stoppage. Correct or delete the stoppage first.")
                        .foregroundStyle(.red)
                }
                Section {
                    Button("Remove late start (play started on time)", role: .destructive) {
                        if UndoCenter.shared.perform(ms, "Late start removed", { ms.correctFirstBall(to: ms.gameStartTime) }) { dismiss() } else { failed = true }
                    }
                }
            }
            .navigationTitle("Correct late start")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { firstBall = ms.LS_actualStart }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if UndoCenter.shared.perform(ms, "First ball changed to \(TU.shortTime(ms.onMatchDay(firstBall)))", { ms.correctFirstBall(to: firstBall) }) { dismiss() } else { failed = true; Haptic.warning() }
                    }
                }
            }
        }
    }
}

struct StoppageEditSheet: View {
    @EnvironmentObject var ms: MatchState
    @Environment(\.dismiss) private var dismiss
    let delay: InningsDelay
    let second: Bool
    @State private var start: Date
    @State private var end: Date
    @State private var failed = false
    @State private var confirmNextDay = false

    init(delay: InningsDelay, second: Bool) {
        self.delay = delay
        self.second = second
        _start = State(initialValue: delay.start)
        _end = State(initialValue: delay.end)
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Play stopped", selection: $start, displayedComponents: .hourAndMinute)
                DatePicker("Play resumed", selection: $end, displayedComponents: .hourAndMinute)
                Text("\(TU.signedMinBetween(start, end)) min").monospacedDigit()
                if TU.restartIsNextDay(stop: start, restart: end) {
                    Text("Play resumed is earlier than play stopped, so it counts as after midnight. Check both times.")
                        .foregroundStyle(.red)
                }
                if let o = ms.overs(replacing: delay.id, start: start, end: end) {
                    Text(second ? "\(o) overs in this innings" : "\(o) overs a side")
                        .font(.title2.weight(.heavy)).foregroundStyle(Board.gold)
                }
                Section("Start by (from a stop at \(TU.shortTime(start)))") {
                    ForEach(ms.restartDeadlines(replacing: delay.id, stoppedAt: start), id: \.overs) { row in
                        HStack {
                            Text("\(row.overs) overs").monospacedDigit()
                            Spacer()
                            Text("restart by \(TU.shortTime(row.latest))").monospacedDigit()
                                .font(.body.weight(.semibold))
                        }
                    }
                }
                if failed {
                    Text("Those times overlap another stoppage or run backwards.").foregroundStyle(.red)
                }
                if !second {
                    Section("Termination check") {
                        if let t = ms.firstInningsOversFaced {
                            Stepper("Complete overs faced: \(t)",
                                    value: Binding(get: { t }, set: { ms.firstInningsOversFaced = $0 }), in: 0...ms.rules.maxOversPerTeam)
                            let c = ms.terminationCheck(restartingAt: end, oversFaced: t)
                            Text(c.terminated ? "Terminated: \(TU.fmtOvers(c.potentialOvers)) overs possible ≤ \(t) faced. 2nd innings \(c.secondInningsOvers) overs."
                                              : "Continues: \(TU.fmtOvers(c.potentialOvers)) overs possible > \(t) faced.")
                                .foregroundStyle(c.terminated ? .red : .secondary)
                            Button("Remove overs faced") { ms.firstInningsOversFaced = nil }
                        } else {
                            Button("Add complete overs faced (12.3 → 12)") { ms.firstInningsOversFaced = 0 }
                        }
                    }
                }
                Section {
                    Button("Delete this stoppage", role: .destructive) {
                        UndoCenter.shared.perform(ms, "Stoppage \(TU.shortTime(delay.start))–\(TU.shortTime(delay.end)) deleted") {
                            if second { ms.secondInningsDelays.removeAll { $0.id == delay.id } }
                            else { ms.deleteFirstInningsDelay(id: delay.id) }
                            return true
                        }
                        dismiss()
                    }
                }
            }
            .navigationTitle("Correct stoppage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if TU.restartIsNextDay(stop: start, restart: end) { confirmNextDay = true } else { save() }
                    }
                }
            }
            .alert("Resumed after midnight?", isPresented: $confirmNextDay) {
                Button("Yes, after midnight") { save() }
                Button("Change", role: .cancel) { }
            } message: {
                Text("Play resumed (\(TU.shortTime(end))) is earlier than play stopped (\(TU.shortTime(start))), so it is read as the next day.")
            }
        }
    }

    private func save() {
        let s0 = ms.onMatchDay(start)
        var e0 = ms.onMatchDay(end)
        if e0 <= s0 { e0 = TU.addMin(e0, 24 * 60) }
        let ok = UndoCenter.shared.perform(ms, "Stoppage changed to \(TU.shortTime(s0))–\(TU.shortTime(e0))") {
            second ? ms.editSecondInningsDelay(id: delay.id, start: s0, end: e0)
                   : ms.editFirstInningsDelay(id: delay.id, start: s0, end: e0)
        }
        if ok { dismiss() } else { failed = true; Haptic.warning() }
    }
}

// MARK: - First innings

struct FirstInningsPanel: View {
    @EnvironmentObject var ms: MatchState
    private var plan: EqualOversPlan { ms.firstInningsPlan }
    private var loss: MatchState.FirstInningsLoss { ms.firstInningsLoss }

    var body: some View {
        VStack(spacing: 14) {
            BlockingBanner(warnings: ms.blockingWarnings)
            if ms.firstBallAfterLatestStart, let latest = ms.latestPermissibleStart {
                BlockingBanner(warnings: [ValidationWarning(message: "First ball is after the latest permissible start (\(TU.shortTime(latest))): a 5-over match is not possible (CA almanac 2026/27 p.47–48).", severity: .error)])
            }
            if let tc = ms.recordedTermination, tc.terminated {
                VStack(alignment: .leading, spacing: 6) {
                    Label("1ST INNINGS TERMINATED", systemImage: "flag.slash.fill")
                        .font(.headline.weight(.heavy))
                    Text("Only \(TU.fmtOvers(tc.potentialOvers)) overs could be bowled from the restart to \(TU.shortTime(tc.cutOff)), and \(tc.oversFaced) were already faced. 2nd innings: \(tc.secondInningsOvers) overs. Tap 1st innings complete.")
                        .font(.callout)
                }
                .foregroundStyle(.white)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Board.stop)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .onAppear { Haptic.warning() }
            } else if ms.firstInningsOversFaced == nil, ms.firstInningsTimeUsedUp {
                VStack(alignment: .leading, spacing: 6) {
                    Label("CHECK FOR TERMINATION", systemImage: "exclamationmark.triangle.fill")
                        .font(.headline.weight(.heavy))
                    Text("The 1st innings had \(ms.B_timeInProgress) min of play before the last stoppage, more than the \(plan.inningsMinutes) min a \(plan.oversPerTeam)-over innings lasts. Tap the stoppage below and add the overs faced to check.")
                        .font(.callout)
                }
                .foregroundStyle(.white)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Board.stop)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .onAppear { Haptic.warning() }
            }
            AnswerBoard(
                caption: loss.totalLoss > 0 ? "Revised match" : "Full match",
                headline: "\(plan.oversPerTeam)", headlineUnit: "overs a side",
                rows: [("Innings break", "\(TU.minBetween(plan.firstCessation, plan.secondStart)) min"),
                       ("1st innings ends", TU.shortTime(plan.firstCessation)),
                       ("2nd innings starts", TU.shortTime(plan.secondStart)),
                       ("Match ends", TU.shortTime(plan.secondCessation))],
                note: loss.totalLoss > 0
                    ? "Time lost \(loss.totalLoss) min" +
                      (loss.extraApplied > 0 ? " · extra time used \(loss.extraApplied) min" : "") +
                      (loss.intervalCredit > 0 ? " · break shortened by \(loss.intervalCredit) min" : "")
                    : nil)
            if loss.totalLoss > 0 { AnnouncementCard(text: ms.currentAnnouncement) }
            StoppageControl()
            StoppageListSection(second: false)
            BigActionButton(title: "1st innings complete", systemImage: "flag.checkered",
                            color: Board.panelHi) {
                ms.matchPhase = .second
                Haptic.light()
            }
            RulesFooter(overs: plan.oversPerTeam)
        }
    }
}

// MARK: - Second innings

struct SecondInningsPanel: View {
    @EnvironmentObject var ms: MatchState
    @State private var overs: Int = 0
    @State private var firstBall = Date()

    var body: some View {
        if ms.secondInningsStarted { started } else { setup }
    }

    private var setup: some View {
        let plan = ms.firstInningsPlan
        let early = TU.minBetween(ms.onMatchDay(firstBall), plan.secondStart)
        let late = TU.minBetween(plan.secondStart, ms.onMatchDay(firstBall))
        let preview = ms.secondInningsStartPreview(at: firstBall, overs: overs)
        return VStack(spacing: 14) {
            AnswerBoard(caption: "2nd innings", headline: "\(preview.revisedOvers)", headlineUnit: "overs",
                        rows: [("Scheduled start", TU.shortTime(plan.secondStart)),
                               ("First ball", TU.shortTime(ms.onMatchDay(firstBall))),
                               ("Innings ends", TU.shortTime(preview.revisedCessation)),
                               ("Overs lost", "\(preview.oversLost)")],
                        note: early > 0 ? "Starting \(early) min early: that time is credited if play is lost later."
                            : (late > 0 ? "Starting \(late) min late: lost playing time (cl. 13.7.2.2.1)." : nil))
            BoardSection(title: "Set up") {
                Stepper(value: $overs, in: 1...ms.rules.maxOversPerTeam) {
                    Text("Overs: \(overs)").font(.body.weight(.semibold)).foregroundStyle(Board.text)
                }
                Text(ms.recordedTermination?.terminated == true
                     ? "1st innings terminated: \(ms.secondInningsDefaultOvers) overs (termination sheet, A = S)."
                     : "The 1st innings allocation (\(plan.oversPerTeam)) before any late start.")
                    .font(.footnote).foregroundStyle(Board.dim)
                BoardTimeRow(label: "First ball", time: $firstBall)
            }
            BigActionButton(title: "First ball bowled now", systemImage: "figure.cricket", color: Board.pitch,
                            foreground: Board.bg) {
                UndoCenter.shared.perform(ms, "2nd innings started") { ms.beginSecondInnings(at: Date(), overs: overs); return true }
                Haptic.success()
            }
            Button("Record first ball at \(TU.shortTime(firstBall)) instead") {
                UndoCenter.shared.perform(ms, "2nd innings started \(TU.shortTime(ms.onMatchDay(firstBall)))") { ms.beginSecondInnings(at: firstBall, overs: overs); return true }
                Haptic.success()
            }
            .font(.callout.weight(.semibold)).foregroundStyle(Board.gold)
        }
        .onAppear {
            if overs == 0 { overs = ms.secondInningsDefaultOvers }
            firstBall = max(Date(), Calendar.current.date(byAdding: .minute, value: 0, to: plan.firstCessation) ?? Date())
            if firstBall > plan.secondStart { firstBall = plan.secondStart }
        }
    }

    private var started: some View {
        let w = ms.secondInningsLive
        return VStack(spacing: 14) {
            BlockingBanner(warnings: ms.blockingWarnings)
            AnswerBoard(
                caption: w.oversLost > 0 ? "Revised 2nd innings" : "2nd innings",
                headline: "\(w.revisedOvers)", headlineUnit: "overs",
                rows: [("Innings ends", TU.shortTime(w.revisedCessation)),
                       ("Overs lost", "\(w.oversLost)"),
                       ("First ball", TU.shortTime(ms.secondInningsFirstBall)),
                       ("Time lost", "\(w.interruptionMinutes) min")],
                note: w.allowanceMinutes > 0 ? "\(w.allowanceMinutes) min credited (extra time / early start) before overs were lost." : nil)
            if let end = ms.secondInningsEndMessage(w), !ms.blockingWarnings.contains(where: { $0.message == end }) {
                BlockingBanner(warnings: [ValidationWarning(message: end, severity: .error)])
            }
            AnnouncementCard(text: ms.currentAnnouncement)
            StoppageControl()
            StoppageListSection(second: true)
            BoardSection(title: "Overs bowled so far") {
                Stepper(value: $ms.secondInningsCompletedOvers, in: 0...ms.rules.maxOversPerTeam) {
                    Text("\(ms.secondInningsCompletedOvers).\(ms.secondInningsCompletedBalls) overs")
                        .font(.body.weight(.semibold).monospacedDigit()).foregroundStyle(Board.text)
                }
                Stepper(value: $ms.secondInningsCompletedBalls, in: 0...5) {
                    Text("Balls in current over").foregroundStyle(Board.dim)
                }
                Text("Keep this current: the app checks the revised overs against it.")
                    .font(.caption).foregroundStyle(Board.dim)
            }
            RulesFooter(overs: w.revisedOvers)
            Button("Restart 2nd innings set-up") { ms.secondInningsStarted = false }
                .font(.footnote).foregroundStyle(Board.dim)
        }
    }
}

// MARK: - Summary

struct SummaryPanel: View {
    @EnvironmentObject var ms: MatchState
    @Binding var showShare: Bool
    @State private var saved = false
    @State private var reportURL: URL?
    @State private var reportFailed = false

    var body: some View {
        let plan = ms.firstInningsPlan
        let w = ms.secondInningsLive
        VStack(spacing: 14) {
            AnswerBoard(caption: ms.competition.fullName,
                        headline: "\(ms.secondInningsStarted ? w.revisedOvers : plan.oversPerTeam)",
                        headlineUnit: ms.secondInningsStarted ? "overs (2nd inns)" : "overs a side",
                        rows: [("Scheduled start", TU.shortTime(ms.gameStartTime)),
                               ("First ball", TU.shortTime(ms.LS_actualStart)),
                               ("1st innings overs", "\(plan.oversPerTeam)"),
                               ("Match ends", TU.shortTime(ms.secondInningsStarted ? w.revisedCessation : plan.secondCessation))])
            StoppageListSection(second: false)
            StoppageListSection(second: true)
            AnnouncementCard(text: ms.currentAnnouncement)
            BigActionButton(title: "Match report (PDF)", systemImage: "doc.richtext.fill",
                            color: Board.gold, foreground: Board.bg) {
                if let url = MatchReport.pdf(ms) { reportURL = url } else { reportFailed = true }
            }
            if reportFailed { Text("Couldn't create the PDF.").font(.callout).foregroundStyle(Board.stop) }
            BigActionButton(title: "Share as text", systemImage: "square.and.arrow.up",
                            color: Board.panelHi) { showShare = true }
            BigActionButton(title: saved ? "Saved" : "Save match", systemImage: saved ? "checkmark" : "tray.and.arrow.down",
                            color: Board.panelHi) {
                ms.saveCurrentMatch(); saved = true; Haptic.success()
            }
        }
        .sheet(item: Binding(get: { reportURL.map { ReportFile(url: $0) } }, set: { reportURL = $0?.url })) { f in
            ShareSheet(items: [f.url])
        }
    }
}

// MARK: - Detailed Appendix J sheets (the original screens)

struct WorkingSheet: View {
    @EnvironmentObject var ms: MatchState
    @Environment(\.dismiss) private var dismiss
    @State private var tab: Tab = .firstInns

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                TabBar(selection: $tab, competition: ms.competition)
                Group {
                    switch tab {
                    case .lateStart:   LateStartODCView()
                    case .firstInns:   FirstInningsView()
                    case .termination: TerminationCheckView()
                    case .secondStart: SecondInningsStartView()
                    case .secondInter: SecondInningsInterruptionView()
                    case .powerplays:  PowerplayHelperView()
                    case .breaks:      BreaksAndDelaysView()
                    case .summary:     LiveMatchSummaryView()
                    }
                }
                .environmentObject(ms)
            }
            .padding(.top, 8)
            .navigationTitle("Working")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

/// Identifiable wrapper so the report sheet can be driven by its file.
struct ReportFile: Identifiable { let url: URL; var id: String { url.path } }
