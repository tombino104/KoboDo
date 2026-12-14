import AppKit
import SwiftUI

struct RootView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    private var viewKey: String {
        switch store.phase {
        case .running: return "running"
        case .awaitingAnswer: return store.pendingTouched == nil ? "question" : "stars"
        case .breakOffer: return "break-offer"
        case .resting: return "resting"
        case .idle:
            if store.farewell { return "farewell" }
            if store.screen == .home, let m = store.milestone { return "milestone-\(m)" }
            if store.screen == .welcome { return "welcome-\(store.welcomeStep)" }
            return "idle-\(store.screen)"
        }
    }

    private var showsNav: Bool {
        store.phase == .idle && store.screen != .welcome && !store.farewell
    }

    var body: some View {
        let t = themes.current
        let running: Bool = { if case .running = store.phase { return true } else { return false } }()
        let dark = running || t.isDark
        VStack(spacing: 0) {
            ZStack {
                Group {
                    switch store.phase {
                    case .running: RunningView()
                    case .awaitingAnswer:
                        if store.pendingTouched == nil { QuestionView() } else { StarsView() }
                    case .breakOffer: BreakOfferView()
                    case .resting: RestingView()
                    case .idle:
                        if store.farewell { FarewellView() } else {
                        switch store.screen {
                        case .welcome: WelcomeView()
                        case .home:
                            if let m = store.milestone { MilestoneView(milestone: m) } else { IdleView() }
                        case .stats: StatsView()
                        case .settings: SettingsView()
                        }
                        }
                    }
                }
                .id(viewKey)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: 0.97)).combined(with: .offset(y: 8)),
                    removal: .opacity))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            if showsNav {
                NavBar()
                    .padding(.top, 14)
                    .transition(.opacity.combined(with: .offset(y: 12)))
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 24)
        .padding(.bottom, 18)
        .frame(width: PanelMetrics.size.width, height: PanelMetrics.size.height)
        .background(Backdrop(theme: t, session: running, glass: store.glassWindow))
        .clipShape(RoundedRectangle(cornerRadius: PanelMetrics.radius, style: .continuous))
        .overlay(
            // Bordo di luce: più chiaro in alto, come il bordo di una lastra di vetro.
            RoundedRectangle(cornerRadius: PanelMetrics.radius, style: .continuous)
                .strokeBorder(LinearGradient(colors: [Color.white.opacity(dark ? 0.28 : 0.75),
                                                      Color.white.opacity(dark ? 0.06 : 0.25)],
                                             startPoint: .top, endPoint: .bottom), lineWidth: 1)
                .allowsHitTesting(false)
        )
        .animation(.smooth(duration: 0.5), value: viewKey)
        .animation(.smooth(duration: 0.4), value: store.glassWindow)
        .environment(\.colorScheme, dark ? .dark : .light)
        .id(store.language) // cambia lingua: si ridisegna tutto
    }
}

// MARK: - Navigazione: una barra di vetro con una pillola che scorre

struct NavBar: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore
    @Namespace private var ns

    var body: some View {
        let t = themes.current
        HStack(spacing: 0) {
            item(tr("Inizia", "Start"), "circle.circle", .home, t)
            item(tr("Statistiche", "Stats"), "chart.bar", .stats, t)
            item(tr("Impostazioni", "Settings"), "gearshape", .settings, t, badge: themes.loadError != nil)
        }
        .padding(4)
        .glass(Capsule(), theme: t, interactive: false)
    }

    private func item(_ title: String, _ icon: String, _ target: Screen, _ t: Theme, badge: Bool = false) -> some View {
        let on = store.screen == target
        return Button {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) { store.screen = target }
        } label: {
            // Solo la voce scelta mostra il nome: le altre restano icone, così nessuna lingua è stretta.
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: on ? 11 : 13, weight: .semibold))
                if on {
                    Text(title).font(.system(size: 12, weight: .semibold))
                        .lineLimit(1).fixedSize()
                        .transition(.opacity)
                }
                if badge { Circle().fill(Color(hex: "#C0553F")).frame(width: 6, height: 6) }
            }
            .foregroundStyle(on ? t.ink : t.quiet)
            .frame(maxWidth: on ? .infinity : 62, minHeight: 34)
            .background {
                if on {
                    Capsule()
                        .fill(Color(hex: t.glass.selected))
                        .overlay(Capsule().strokeBorder(Color(hex: t.glass.highlight), lineWidth: 0.8))
                        .shadow(color: .black.opacity(t.isDark ? 0.35 : 0.10), radius: 6, y: 2)
                        .matchedGeometryEffect(id: "pill", in: ns)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: - Primo avvio

struct WelcomeView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        if store.welcomeStep == 0 { why(t) } else { launch(t) }
    }

    /// Prima di tutto, il perché: altrimenti "non blocca niente" sembra un difetto.
    private func why(_ t: Theme) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("KoboDo").font(.system(size: 13)).foregroundStyle(t.quiet)
            Spacer(minLength: 0)
            Text(tr("Non blocca niente.", "It doesn't block anything."))
                .font(t.displayFont(34)).foregroundStyle(t.ink)
            Text(tr("Un blocco funziona finché non lo togli. KoboDo ti aiuta a imparare a farne a meno.",
                    "A blocker works until you switch it off. KoboDo helps you learn to do without one."))
                .font(.system(size: 14)).foregroundStyle(t.quiet)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 12) {
                point("hand.raised", tr("Il telefono lo metti via tu. Nessuno ti obbliga.",
                                        "You put the phone away yourself. Nobody forces you."), t)
                point("questionmark.circle", tr("Alla fine, una domanda onesta e qualche stella.",
                                                "At the end, one honest question and a few stars."), t)
                point("leaf", tr("Quando non ti servirà più, sarà KoboDo a dirtelo.",
                                 "When you no longer need it, KoboDo will tell you."), t)
            }
            .padding(.top, 4)
            Spacer(minLength: 0)
            choice(tr("Continua", "Continue"), t) { store.welcomeStep = 1 }
        }
    }

    private func point(_ icon: String, _ text: String, _ t: Theme) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: icon).font(.system(size: 13, weight: .semibold)).foregroundStyle(t.accent)
                .frame(width: 18)
            Text(text).font(.system(size: 14, weight: .medium)).foregroundStyle(t.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func launch(_ t: Theme) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("KoboDo")
                .font(.system(size: 13)).foregroundStyle(t.quiet)
            Spacer(minLength: 0)
            Text(tr("Vuoi che si avvii con il Mac?", "Start with your Mac?"))
                .font(t.displayFont(34)).foregroundStyle(t.ink)
            Text(tr("Vive nella barra dei menu e non ti disturba. Puoi cambiare idea nelle Impostazioni.",
                    "It lives in the menu bar and stays out of your way. You can change this in Settings."))
                .font(.system(size: 14)).foregroundStyle(t.quiet)
            VStack(spacing: 12) {
                choice(tr("Sì, avvia con il Mac", "Yes, start with my Mac"), t) { store.finishWelcome(launchAtLogin: true) }
                choice(tr("No, grazie", "No, thanks"), t) { store.finishWelcome(launchAtLogin: false) }
            }
            .padding(.top, 8)
            Spacer(minLength: 0)
        }
    }

    private func choice(_ title: String, _ t: Theme, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(t.ink)
                .frame(maxWidth: .infinity, minHeight: 52)
                .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .glass(Capsule(), theme: t)
    }
}

// MARK: - 1 · Inizio: si sceglie solo la modalità, poi il rito

struct IdleView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore
    @Namespace private var pill

    private let basin = CGPoint(x: 138, y: 54)
    private let stoneHome = CGPoint(x: 138, y: 176)

    var body: some View {
        let t = themes.current
        VStack(alignment: .leading, spacing: 18) {
            Text(tr("Per quanto tempo?", "How long?"))
                .font(t.displayFont(32))
                .foregroundStyle(t.ink)

            modePicker(t)

            rite(t, store.drag)
                .frame(maxWidth: .infinity)

            Text(tr("Telefono lontano? Trascina il sasso nella conca per iniziare.",
                    "Phone away? Drag the stone into the basin to begin."))
                .font(.system(size: 14))
                .foregroundStyle(t.quiet)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            Spacer(minLength: 0)
        }
    }

    private func modePicker(_ t: Theme) -> some View {
        HStack(spacing: 0) {
            ForEach(Mode.allCases) { m in
                let on = store.mode == m
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { store.mode = m }
                } label: {
                    VStack(spacing: 1) {
                        Text(m.title).font(.system(size: 14, weight: .semibold))
                        Text("\(m.minutes) min").font(.system(size: 12)).foregroundStyle(t.quiet)
                        if store.breaksEnabled {
                            Text(tr("pausa \(store.breakMinutes(m))", "break \(store.breakMinutes(m))"))
                                .font(.system(size: 10, weight: .medium)).foregroundStyle(t.quiet.opacity(0.8))
                        }
                    }
                    .foregroundStyle(t.ink)
                    .frame(maxWidth: .infinity, minHeight: store.breaksEnabled ? 62 : 52)
                    .background {
                        if on {
                            Capsule().fill(Color(hex: t.glass.selected))
                                .overlay(Capsule().strokeBorder(Color(hex: t.glass.highlight), lineWidth: 0.8))
                                .shadow(color: .black.opacity(t.isDark ? 0.35 : 0.10), radius: 6, y: 2)
                                .matchedGeometryEffect(id: "sel", in: pill)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(m.title), \(m.minutes) min")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .glass(Capsule(), theme: t, interactive: false)
    }

    /// Il rito: posare il sasso nella conca, come si posa il telefono.
    private func rite(_ t: Theme, _ drag: CGSize) -> some View {
        let dragging = drag != .zero
        return ZStack(alignment: .topLeading) {
            Circle().fill(t.sunken)
                .overlay(Circle().strokeBorder(t.hairline, lineWidth: 1))
                .overlay(Circle().strokeBorder(t.accent.opacity(store.nearBasin && dragging ? 0.8 : 0), lineWidth: 2))
                .shadow(color: .white.opacity(t.isDark ? 0.04 : 0.7), radius: 0, x: 0, y: 1)
                .frame(width: 108, height: 108)
                .scaleEffect(dragging ? 1.04 : 1)
                .offset(x: basin.x - 54, y: basin.y - 54)
                .allowsHitTesting(false)
            ForEach(0..<3, id: \.self) { i in
                Circle().fill(t.quiet.opacity(0.55)).frame(width: 4, height: 4)
                    .offset(x: basin.x - 2, y: 108 + CGFloat(i) * 11)
                    .allowsHitTesting(false)
            }
            ZStack {
                Circle().fill(.clear).frame(width: 56, height: 56)
                    .glass(Circle(), theme: t, interactive: false)
                Circle().fill(t.ink).frame(width: 6, height: 6)
                // Strato AppKit che raccoglie il mouse sopra il vetro: più affidabile dei gesti SwiftUI.
                DragSurface(
                    onChange: { d in
                        withAnimation(.interactiveSpring(response: 0.18, dampingFraction: 0.9)) { store.drag = d }
                        let near = hypot(stoneHome.x + d.width - basin.x, stoneHome.y + d.height - basin.y) < 40
                        if near != store.nearBasin {
                            store.nearBasin = near
                            if near { store.haptic(.alignment) }
                        }
                    },
                    onEnd: { d in
                        let x = stoneHome.x + d.width
                        let y = stoneHome.y + d.height
                        store.nearBasin = false
                        if hypot(x - basin.x, y - basin.y) < 40 {
                            store.haptic(.levelChange)
                            withAnimation(.smooth(duration: 0.28)) {
                                store.drag = CGSize(width: basin.x - stoneHome.x, height: basin.y - stoneHome.y)
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
                                store.start(store.mode)
                                var tx = Transaction(); tx.disablesAnimations = true
                                withTransaction(tx) { store.drag = .zero }
                            }
                        } else {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.68)) { store.drag = .zero }
                        }
                    }
                )
                .liveOnly()
                .frame(width: 64, height: 64)
            }
            .frame(width: 64, height: 64)
            .scaleEffect(dragging ? 1.1 : 1)
            .offset(x: stoneHome.x - 32 + drag.width, y: stoneHome.y - 32 + drag.height)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(tr("Sasso: posalo nella conca per iniziare", "Stone: place it in the basin to begin"))
            .accessibilityAction(named: tr("Inizia", "Start")) { store.start(store.mode) }
        }
        .frame(width: 276, height: 210, alignment: .topLeading)
    }
}

// MARK: - 2 · Durante: quanto manca, nella forma che scegli

struct RunningView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        let ink = Color(hex: t.session.ink)
        let quiet = Color(hex: t.session.quiet)
        VStack(alignment: .leading, spacing: 12) {
            if case let .running(start, end, mode) = store.phase {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tr("Stai lavorando.", "You're working."))
                        .font(t.displayFont(30))
                        .foregroundStyle(ink)
                    Text(tr("\(mode.title) · finisce alle \(Fmt.time(end))", "\(mode.title) · ends at \(Fmt.time(end))"))
                        .font(.system(size: 13))
                        .foregroundStyle(quiet)
                }

                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let total = end.timeIntervalSince(start)
                    let left = max(0, end.timeIntervalSince(ctx.date))
                    let p = total > 0 ? min(1, 1 - left / total) : 1
                    SessionIndicator(kind: store.indicator, progress: p, left: left,
                                     start: start, end: end, theme: t)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            closeControl(t, ink: ink, quiet: quiet)
        }
    }

    /// Chiusura anticipata: gesto volontario. Tieni premuto 2 secondi. Nessuna punizione.
    private func closeControl(_ t: Theme, ink: Color, quiet: Color) -> some View {
        let hold = store.holdProgress
        return HStack(spacing: 14) {
            ZStack {
                Circle().fill(.clear).frame(width: 48, height: 48)
                    .glass(Circle(), theme: t, interactive: false)
                Circle().trim(from: 0, to: hold)
                    .stroke(ink, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 44, height: 44)
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ink.opacity(0.85))
                HoldSurface(duration: 2,
                            onProgress: { p in
                                store.holdProgress = p
                                store.holding = p > 0
                            },
                            onComplete: {
                                store.holdProgress = 0
                                store.holding = false
                                store.haptic(.generic)
                                store.endEarly()
                            })
                    .liveOnly()
                    .frame(width: 48, height: 48)
            }
            .scaleEffect(hold > 0 ? 1.06 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: hold > 0)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(tr("Chiudi la sessione", "End the session"))
            .accessibilityAction(named: tr("Chiudi", "End")) { store.endEarly() }
            VStack(alignment: .leading, spacing: 2) {
                Text(store.holding ? tr("Continua a tenere premuto…", "Keep holding…")
                                   : tr("Tieni premuto per chiudere", "Hold to end early"))
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(ink)
                Text(tr("Due secondi. Nessuna penalità.", "Two seconds. No penalty."))
                    .font(.system(size: 12)).foregroundStyle(quiet)
            }
        }
    }
}

/// Tre modi di vedere quanto manca: un anello che si chiude, un campo che si riempie, una barra.
struct SessionIndicator: View {
    let kind: Indicator
    let progress: Double
    let left: TimeInterval
    let start: Date
    let end: Date
    let theme: Theme

    private var ink: Color { Color(hex: theme.session.ink) }
    private var quiet: Color { Color(hex: theme.session.quiet) }
    private var field: [Color] { theme.session.field.map { Color(hex: $0) } }
    private var bright: Color { field.last ?? ink }

    var body: some View {
        Group {
            switch kind {
            case .ring: ring
            case .fill: fill
            case .bar: bar
            }
        }
        .animation(.linear(duration: 1), value: progress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tr("Mancano \(Fmt.clock(left))", "\(Fmt.clock(left)) left"))
    }

    private var clock: some View {
        Text(Fmt.clock(left))
            .font(theme.displayFont(44))
            .monospacedDigit()
            .foregroundStyle(ink)
            .contentTransition(.numericText(countsDown: true))
            .animation(.smooth(duration: 0.4), value: Int(left))
    }

    private var caption: some View {
        Text(tr("rimasti", "left")).font(.system(size: 12, weight: .medium)).tracking(0.6).foregroundStyle(quiet)
    }

    private var ring: some View {
        ZStack {
            Circle().fill(.clear).frame(width: 150, height: 150)
                .glass(Circle(), theme: theme, interactive: false)
            Circle().stroke(ink.opacity(0.10), lineWidth: 12).frame(width: 196, height: 196)
            Circle().trim(from: 0, to: progress)
                .stroke(AngularGradient(colors: [bright.opacity(0.7), ink], center: .center,
                                        startAngle: .degrees(0), endAngle: .degrees(360 * max(progress, 0.01))),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 196, height: 196)
            VStack(spacing: 2) { clock; caption }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var fill: some View {
        ZStack(alignment: .top) {
            Strata(progress: progress, colors: field)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
            VStack(spacing: 2) { clock; caption }
                .padding(.top, 22)
        }
    }

    private var bar: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 0)
            VStack(spacing: 2) { clock; caption }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(.clear).glass(Capsule(), theme: theme, interactive: false)
                    Capsule()
                        .fill(LinearGradient(colors: [bright.opacity(0.8), ink], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(14, (g.size.width - 8) * progress))
                        .padding(4)
                }
            }
            .frame(height: 22)
            HStack {
                Text(Fmt.time(start)); Spacer(); Text(Fmt.time(end))
            }
            .font(.system(size: 12)).monospacedDigit().foregroundStyle(quiet)
            Spacer(minLength: 0)
        }
    }
}

/// Strati di toni dal più scuro (dietro) al più chiaro (davanti), con bordi appena ondulati:
/// salgono insieme alla sessione, fino a riempire tutto.
struct Strata: View {
    let progress: Double
    let colors: [Color]

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .bottom) {
                (colors.first ?? .black)
                ForEach(0..<colors.count, id: \.self) { i in
                    let lead = Double(colors.count - 1 - i) * 0.05
                    Wave(level: min(1, max(0, progress * (1 - 0.2) + 0.04 + lead * progress.squareRoot())),
                         phase: Double(i) * 1.7)
                        .fill(colors[i])
                        .frame(height: g.size.height)
                }
            }
        }
    }
}

/// Un bordo superiore con una dolce onda; `level` è l'altezza (0...1) del bordo.
struct Wave: Shape {
    var level: Double
    var phase: Double
    var animatableData: Double {
        get { level }
        set { level = newValue }
    }
    func path(in r: CGRect) -> Path {
        var p = Path()
        let top = r.height * (1 - level)
        p.move(to: CGPoint(x: 0, y: r.height))
        p.addLine(to: CGPoint(x: 0, y: top))
        let steps = 24
        for k in 0...steps {
            let x = r.width * CGFloat(k) / CGFloat(steps)
            let y = top + CGFloat(sin(Double(k) / Double(steps) * .pi * 2 + phase)) * 6
            p.addLine(to: CGPoint(x: x, y: y))
        }
        p.addLine(to: CGPoint(x: r.width, y: r.height))
        p.closeSubpath()
        return p
    }
}

// MARK: - 3 · Fine: silenziosa, una domanda binaria, due risposte di pari dignità

struct QuestionView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        VStack(alignment: .leading, spacing: 20) {
            Text(tr("Sessione conclusa", "Session complete"))
                .font(.system(size: 13))
                .foregroundStyle(t.quiet)
            Spacer(minLength: 0)
            Text(tr("Hai toccato il telefono?", "Did you touch your phone?"))
                .font(t.displayFont(36))
                .foregroundStyle(t.ink)
            HStack(spacing: 12) {
                answer(tr("Sì", "Yes"), t) { store.answer(touchedPhone: true) }
                answer("No", t) { store.answer(touchedPhone: false) }
            }
            .padding(.top, 8)
            Spacer(minLength: 0)
            Rectangle().fill(t.hairline).frame(height: 1)
            Text(tr("Qualunque risposta va bene. Conta solo che sia vera.",
                    "Either answer is fine. It only matters that it's true."))
                .font(.system(size: 14))
                .foregroundStyle(t.quiet)
        }
    }

    private func answer(_ title: String, _ t: Theme, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(t.ink)
                .frame(maxWidth: .infinity, minHeight: 56)
                .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .glass(Capsule(), theme: t)
    }
}

// MARK: - 4 · Pausa: proposta dopo la domanda, mai imposta

struct BreakOfferView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        let minutes: Int = { if case let .breakOffer(m, _) = store.phase { return store.breakMinutes(m) }; return 5 }()
        VStack(alignment: .leading, spacing: 20) {
            Text(tr("Sessione salvata", "Session saved"))
                .font(.system(size: 13)).foregroundStyle(t.quiet)
            Spacer(minLength: 0)
            Text(tr("Una pausa di \(minutes) minuti?", "A \(minutes)-minute break?"))
                .font(t.displayFont(34)).foregroundStyle(t.ink)
            Text(tr("Alzati, guarda lontano, bevi un po' d'acqua. Il telefono può restare dov'è.",
                    "Stand up, look into the distance, drink some water. Your phone can stay where it is."))
                .font(.system(size: 14)).foregroundStyle(t.quiet)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 12) {
                big(tr("Inizia la pausa", "Start the break"), t) { store.startBreak() }
                Button(tr("Salta", "Skip")) { store.skipBreak() }
                    .buttonStyle(PressStyle())
                    .font(.system(size: 14)).foregroundStyle(t.quiet)
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .padding(.top, 8)
            Spacer(minLength: 0)
        }
    }

    private func big(_ title: String, _ t: Theme, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(t.ink)
                .frame(maxWidth: .infinity, minHeight: 52).contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .glass(Capsule(), theme: t)
    }
}

struct RestingView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        VStack(alignment: .leading, spacing: 12) {
            if case let .resting(start, end, _) = store.phase {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tr("Pausa.", "Break.")).font(t.displayFont(30)).foregroundStyle(t.ink)
                    Text(tr("Finisce alle \(Fmt.time(end)). Lontano dallo schermo, se puoi.",
                            "Ends at \(Fmt.time(end)). Away from the screen, if you can."))
                        .font(.system(size: 13)).foregroundStyle(t.quiet)
                }
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let total = end.timeIntervalSince(start)
                    let left = max(0, end.timeIntervalSince(ctx.date))
                    let p = total > 0 ? min(1, 1 - left / total) : 1
                    BreakRing(progress: p, left: left, theme: t)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Button { store.endBreak() } label: {
                Text(tr("Ho finito la pausa", "I'm done with the break"))
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(t.ink)
                    .frame(maxWidth: .infinity, minHeight: 46).contentShape(Capsule())
            }
            .buttonStyle(PressStyle())
            .glass(Capsule(), theme: t)
        }
    }
}

/// Anello della pausa, nei colori del tema (non quelli scuri della sessione).
struct BreakRing: View {
    let progress: Double
    let left: TimeInterval
    let theme: Theme

    var body: some View {
        ZStack {
            Circle().fill(.clear).frame(width: 150, height: 150)
                .glass(Circle(), theme: theme, interactive: false)
            Circle().stroke(theme.ink.opacity(0.08), lineWidth: 12).frame(width: 196, height: 196)
            Circle().trim(from: 0, to: progress)
                .stroke(theme.accent, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 196, height: 196)
            VStack(spacing: 2) {
                Text(Fmt.clock(left)).font(theme.displayFont(44)).monospacedDigit().foregroundStyle(theme.ink)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.smooth(duration: 0.4), value: Int(left))
                Text(tr("di pausa", "of break")).font(.system(size: 12, weight: .medium)).foregroundStyle(theme.quiet)
            }
        }
        .animation(.linear(duration: 1), value: progress)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tr("Pausa: mancano \(Fmt.clock(left))", "Break: \(Fmt.clock(left)) left"))
    }
}

// MARK: - 3b · Stelle: quanto è stato buono il focus

struct StarsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore
    @StateObject private var pick = Pick()

    final class Pick: ObservableObject { @Published var hover = 0; @Published var chosen = 0 }

    private var labels: [String] {
        [tr("Disperso", "Scattered"), tr("A tratti", "On and off"), tr("Discreto", "Fair"),
         tr("Buono", "Good"), tr("Profondo", "Deep")]
    }

    var body: some View {
        let t = themes.current
        let lit = pick.chosen > 0 ? pick.chosen : pick.hover
        VStack(alignment: .leading, spacing: 20) {
            Button { store.unanswer() } label: {
                Label(tr("Telefono: \(store.pendingTouched == true ? "sì" : "no")",
                         "Phone: \(store.pendingTouched == true ? "yes" : "no")"), systemImage: "chevron.left")
                    .font(.system(size: 13)).foregroundStyle(t.quiet)
            }
            .buttonStyle(PressStyle())
            Spacer(minLength: 0)
            Text(tr("Com'è stato il focus?", "How was your focus?"))
                .font(t.displayFont(36)).foregroundStyle(t.ink)
            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { i in
                    Button {
                        guard pick.chosen == 0 else { return }
                        pick.chosen = i
                        store.haptic(.levelChange)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { store.rate(i) }
                    } label: {
                        Image(systemName: i <= lit ? "star.fill" : "star")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundStyle(i <= lit ? t.accent : t.quiet.opacity(0.6))
                            .scaleEffect(pick.chosen == i ? 1.18 : 1)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle())
                    .onHover { inside in if inside { pick.hover = i } else if pick.hover == i { pick.hover = 0 } }
                    .accessibilityLabel(tr("\(i) stelle, \(labels[i - 1])", "\(i) stars, \(labels[i - 1])"))
                }
            }
            .padding(.vertical, 6)
            .glass(Capsule(), theme: t, interactive: false)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: lit)
            Text(lit > 0 ? labels[lit - 1] : " ")
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(t.ink)
                .frame(maxWidth: .infinity)
                .contentTransition(.opacity)
            Spacer(minLength: 0)
            Rectangle().fill(t.hairline).frame(height: 1)
            Text(tr("Non come avresti voluto: come è andata davvero.",
                    "Not how you wish it went: how it really went."))
                .font(.system(size: 14)).foregroundStyle(t.quiet)
        }
    }
}

// MARK: - Percorso: i momenti in cui KoboDo si fa da parte

struct MilestoneView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore
    let milestone: Milestone

    var body: some View {
        let t = themes.current
        let s = store.stats
        VStack(alignment: .leading, spacing: 16) {
            Text(kicker(s)).font(.system(size: 13, weight: .medium)).foregroundStyle(t.accent)
            Spacer(minLength: 0)
            Text(title).font(t.displayFont(32)).foregroundStyle(t.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(text).font(.system(size: 14)).foregroundStyle(t.quiet)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            VStack(spacing: 10) {
                big(primary, t) {
                    store.acceptMilestone()
                }
                if let sec = secondary {
                    Button(sec) {
                        if milestone == .free { store.closeMilestone(); store.farewell = true } else { store.closeMilestone() }
                    }
                    .buttonStyle(PressStyle())
                    .font(.system(size: 14)).foregroundStyle(t.quiet)
                    .frame(maxWidth: .infinity, minHeight: 34)
                }
            }
        }
    }

    private func kicker(_ s: Stats) -> String {
        switch milestone {
        case .steady: return tr("8 delle ultime 10 sessioni senza telefono", "8 of your last 10 sessions phone-free")
        case .light: return tr("18 delle ultime 20 senza telefono", "18 of your last 20 phone-free")
        case .free: return tr("Tre settimane, il telefono lasciato stare", "Three weeks, phone left alone")
        case .back: return tr("Il telefono è tornato", "The phone came back")
        }
    }

    private var title: String {
        switch milestone {
        case .steady:
            return store.longerMode == nil ? tr("Stai diventando costante.", "You're getting steady.")
                : tr("Provi una sessione più lunga?", "Try a longer session?")
        case .light: return tr("La domanda quasi non serve più.", "You hardly need the question.")
        case .free: return tr("Non ti servo più.", "You don't need me any more.")
        case .back: return tr("Si torna a chiedere sempre.", "Back to asking every time.")
        }
    }

    private var text: String {
        switch milestone {
        case .steady:
            if let l = store.longerMode {
                return tr("Hai preso il ritmo. \(l.title) dura \(l.minutes) minuti: se vuoi, diventa la tua modalità predefinita. Puoi sempre sceglierne un'altra.",
                          "You've found the rhythm. \(l.title) lasts \(l.minutes) minutes: if you like, it becomes your default. You can always pick another.")
            }
            return tr("Fai già le sessioni più lunghe, e il telefono resta dov'è. Continua così.",
                      "You already do the longest sessions, and the phone stays where it is. Keep going.")
        case .light:
            return tr("Da ora KoboDo fa le domande finali solo una sessione su tre. Se il telefono torna, ricomincia a chiederle ogni volta.",
                      "From now on KoboDo asks its questions only every third session. If the phone comes back, it asks every time again.")
        case .free:
            return tr("Era questo lo scopo. Puoi tenermi per le giornate più difficili, in silenzio, oppure lasciarmi andare. Le tue statistiche restano sul Mac in ogni caso.",
                      "That was the point. You can keep me around quietly for harder days, or let me go. Your statistics stay on your Mac either way.")
        case .back:
            return tr("Un paio di volte nelle ultime sessioni. È normale: per un po' KoboDo ti chiede di nuovo dopo ogni sessione.",
                      "A couple of times in your last sessions. That's normal: for a while KoboDo asks after every session again.")
        }
    }

    private var primary: String {
        switch milestone {
        case .steady: return store.longerMode.map { tr("Usa \($0.title) come predefinita", "Make \($0.title) my default") } ?? "OK"
        case .light: return tr("Chiedi meno spesso", "Ask less often")
        case .free: return tr("Tienimi, in silenzio", "Keep me, quietly")
        case .back: return "OK"
        }
    }

    private var secondary: String? {
        switch milestone {
        case .steady: return store.longerMode == nil ? nil : tr("Non ora", "Not now")
        case .light: return tr("Continua a chiedere", "Keep asking")
        case .free: return tr("Lasciami andare", "Let me go")
        case .back: return nil
        }
    }

    private func big(_ title: String, _ t: Theme, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(t.ink)
                .frame(maxWidth: .infinity, minHeight: 52).contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .glass(Capsule(), theme: t)
    }
}

/// Il congedo: cosa succede se la lasci andare. Niente trucchi per trattenerti.
struct FarewellView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        VStack(alignment: .leading, spacing: 16) {
            Text(tr("Lasciami andare", "Let me go")).font(.system(size: 13)).foregroundStyle(t.quiet)
            Spacer(minLength: 0)
            Text(tr("Grazie. Ce l'hai fatta tu.", "Thank you. You did this."))
                .font(t.displayFont(32)).foregroundStyle(t.ink)
            Text(tr("KoboDo smette di avviarsi con il Mac, si chiude e ti mostra l'app nel Finder: trascinala nel Cestino.",
                    "KoboDo stops starting with your Mac, quits, and shows you the app in Finder: drag it to the Trash."))
                .font(.system(size: 14)).foregroundStyle(t.quiet)
                .fixedSize(horizontal: false, vertical: true)
            Text(tr("Le tue sessioni restano nella cartella dei dati. Se vuoi cancellare anche quelle, fallo prima da Impostazioni → Dati.",
                    "Your sessions stay in the data folder. To delete them too, do it first in Settings → Data."))
                .font(.system(size: 13)).foregroundStyle(t.quiet)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            VStack(spacing: 10) {
                Button { store.letGo() } label: {
                    Text(tr("Chiudi e mostra nel Finder", "Quit and show in Finder"))
                        .font(.system(size: 15, weight: .semibold)).foregroundStyle(t.ink)
                        .frame(maxWidth: .infinity, minHeight: 52).contentShape(Capsule())
                }
                .buttonStyle(PressStyle())
                .glass(Capsule(), theme: t)
                Button(tr("Non ancora", "Not yet")) { store.farewell = false }
                    .buttonStyle(PressStyle())
                    .font(.system(size: 14)).foregroundStyle(t.quiet)
                    .frame(maxWidth: .infinity, minHeight: 34)
            }
        }
    }
}
