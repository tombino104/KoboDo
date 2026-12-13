import AppKit
import SwiftUI

struct RootView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    private var viewKey: String {
        switch store.phase {
        case .running: return "running"
        case .awaitingAnswer: return "question"
        case .idle: return "idle-\(store.screen)"
        }
    }

    var body: some View {
        let t = themes.current
        let running: Bool = { if case .running = store.phase { return true } else { return false } }()
        ZStack {
            Group {
                switch store.phase {
                case .running:
                    RunningView()
                case .awaitingAnswer:
                    QuestionView()
                case .idle:
                    switch store.screen {
                    case .welcome: WelcomeView()
                    case .home: IdleView()
                    case .stats: StatsView()
                    case .settings: SettingsView()
                    }
                }
            }
            .id(viewKey)
            .transition(.asymmetric(
                insertion: .opacity.combined(with: .scale(scale: 0.97)).combined(with: .offset(y: 8)),
                removal: .opacity))
        }
        .padding(24)
        .frame(width: 320, height: 520)
        .background(Backdrop(theme: t, session: running))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Color.white.opacity((running || t.isDark) ? 0.10 : 0.55), lineWidth: 1)
        )
        .background(WindowStyler())
        .animation(.smooth(duration: 0.5), value: viewKey)
        .environment(\.colorScheme, (running || t.isDark) ? .dark : .light)
    }
}

// MARK: - Elementi comuni

struct NavFooter: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        VStack(spacing: 14) {
            Rectangle().fill(t.hairline).frame(height: 1)
            HStack {
                item("Inizia", .home)
                Spacer()
                item("Statistiche", .stats)
                Spacer()
                item("Impostazioni", .settings)
            }
        }
    }

    private func item(_ title: String, _ target: Screen) -> some View {
        let t = themes.current
        let on = store.screen == target
        return Button(title) { store.screen = target }
            .buttonStyle(PressStyle())
            .font(.system(size: 13, weight: on ? .semibold : .regular))
            .foregroundStyle(on ? t.ink : t.quiet)
    }
}

// MARK: - Primo avvio

struct WelcomeView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        VStack(alignment: .leading, spacing: 20) {
            Text("KoboDo")
                .font(.system(size: 13)).foregroundStyle(t.quiet)
            Spacer(minLength: 0)
            Text("Vuoi che si avvii con il Mac?")
                .font(t.displayFont(34)).foregroundStyle(t.ink)
            Text("Vive nella barra dei menu e non ti disturba. Puoi cambiare idea nelle Impostazioni.")
                .font(.system(size: 14)).foregroundStyle(t.quiet)
            VStack(spacing: 12) {
                choice("Sì, avvia con il Mac", t) { store.finishWelcome(launchAtLogin: true) }
                choice("No, grazie", t) { store.finishWelcome(launchAtLogin: false) }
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

    private let basin = CGPoint(x: 136, y: 54)
    private let stoneHome = CGPoint(x: 136, y: 176)

    var body: some View {
        let t = themes.current
        let drag = store.drag
        VStack(alignment: .leading, spacing: 20) {
            Text("Per quanto tempo?")
                .font(t.displayFont(32))
                .foregroundStyle(t.ink)

            modePicker(t)

            rite(t, drag)
                .frame(maxWidth: .infinity)

            Text("Telefono lontano? Trascina il sasso nella conca per iniziare.")
                .font(.system(size: 14))
                .foregroundStyle(t.quiet)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            Spacer(minLength: 0)
            NavFooter()
        }
    }

    private func modePicker(_ t: Theme) -> some View {
        HStack(spacing: 0) {
            ForEach(Mode.allCases) { m in
                let on = store.mode == m
                Button {
                    withAnimation(.smooth(duration: 0.35)) { store.mode = m }
                } label: {
                    VStack(spacing: 1) {
                        Text(m.title).font(.system(size: 14, weight: .semibold))
                        Text("\(m.minutes) min").font(.system(size: 12)).foregroundStyle(t.quiet)
                    }
                    .foregroundStyle(t.ink)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background {
                        if on {
                            Capsule().fill(Color(hex: t.glass.selected))
                                .matchedGeometryEffect(id: "sel", in: pill)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(m.title), \(m.minutes) minuti")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(3)
        .glass(Capsule(), theme: t)
    }

    /// Il rito: posare il sasso nella conca, come si posa il telefono.
    /// Il sasso si sposta con `offset` (non cambia il layout) e il gesto lavora in coordinate globali,
    /// così la traslazione non dipende dalla posizione del sasso che si sta muovendo.
    private func rite(_ t: Theme, _ drag: CGSize) -> some View {
        let dragging = drag != .zero
        return ZStack(alignment: .topLeading) {
            Circle().fill(t.sunken)
                .overlay(Circle().stroke(t.hairline, lineWidth: 1))
                .shadow(color: .white.opacity(t.isDark ? 0.04 : 0.7), radius: 0, x: 0, y: 1)
                .frame(width: 108, height: 108)
                .scaleEffect(dragging ? 1.04 : 1)
                .offset(x: basin.x - 54, y: basin.y - 54)
                .allowsHitTesting(false)
            ForEach(0..<3, id: \.self) { i in
                Circle().fill(t.quiet.opacity(0.55)).frame(width: 4, height: 4)
                    .offset(x: 134, y: 108 + CGFloat(i) * 11)
                    .allowsHitTesting(false)
            }
            ZStack {
                Circle().fill(.clear).frame(width: 56, height: 56)
                    .glass(Circle(), theme: t, interactive: false)
                Circle().fill(t.ink).frame(width: 6, height: 6)
                // Strato AppKit che raccoglie il mouse sopra il vetro: più affidabile dei gesti SwiftUI nel popover.
                DragSurface(
                    onChange: { d in
                        withAnimation(.interactiveSpring(response: 0.18, dampingFraction: 0.9)) { store.drag = d }
                    },
                    onEnd: { d in
                        let x = stoneHome.x + d.width
                        let y = stoneHome.y + d.height
                        if hypot(x - basin.x, y - basin.y) < 40 {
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
                .frame(width: 64, height: 64)
            }
            .frame(width: 64, height: 64)
            .scaleEffect(dragging ? 1.1 : 1)
            .offset(x: stoneHome.x - 32 + drag.width, y: stoneHome.y - 32 + drag.height)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Sasso: posalo nella conca per iniziare")
            .accessibilityAction(named: "Inizia") { store.start(store.mode) }
        }
        .frame(width: 272, height: 210, alignment: .topLeading)
    }
}

// MARK: - 2 · Durante: nessun numero, un campo di toni quasi fermo

struct RunningView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        let ink = Color(hex: t.session.ink)
        let quiet = Color(hex: t.session.quiet)
        let hold = store.holdProgress
        VStack(alignment: .leading, spacing: 14) {
            Text("Stai lavorando.")
                .font(t.displayFont(30))
                .foregroundStyle(ink)
            Text("Il telefono resta lontano. Qui non c'è niente da guardare: il campo cambia troppo piano per essere visto.")
                .font(.system(size: 13))
                .foregroundStyle(quiet)
                .fixedSize(horizontal: false, vertical: true)

            Strata(progress: store.progress, colors: t.session.field.map { Color(hex: $0) })
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
                .frame(maxHeight: .infinity)
                .accessibilityHidden(true)

            // Chiusura anticipata: gesto volontario. Tieni premuto 2 secondi. Nessuna punizione.
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(.clear).frame(width: 52, height: 52)
                        .glass(Circle(), theme: t, interactive: false)
                    Circle().stroke(quiet.opacity(0.35), lineWidth: 2).frame(width: 52, height: 52)
                    Circle().trim(from: 0, to: hold)
                        .stroke(ink, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 52, height: 52)
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ink.opacity(0.85))
                    HoldSurface(duration: 2,
                                onProgress: { p in
                                    store.holdProgress = p
                                    store.holding = p > 0
                                },
                                onComplete: {
                                    store.holdProgress = 0
                                    store.holding = false
                                    store.endEarly()
                                })
                        .frame(width: 52, height: 52)
                }
                .scaleEffect(hold > 0 ? 1.06 : 1)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: hold > 0)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Chiudi la sessione")
                .accessibilityAction(named: "Chiudi") { store.endEarly() }
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.holding ? "Continua a tenere premuto…" : "Tieni premuto per chiudere")
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(ink)
                    Text("Due secondi. Nessuna penalità.")
                        .font(.system(size: 12)).foregroundStyle(quiet)
                }
            }
        }
    }
}

/// Strati di toni dal più scuro (dietro) al più chiaro (davanti), con bordi appena ondulati e fermi.
/// L'insieme sale di pochi punti in tutta la sessione: troppo piano per essere visto.
struct Strata: View {
    let progress: Double
    let colors: [Color]

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .bottom) {
                (colors.first ?? .black)
                ForEach(0..<colors.count, id: \.self) { i in
                    let base = 1.0 - Double(i) / Double(max(colors.count, 1)) * 0.9
                    Wave(level: min(1, base * 0.92 + progress * 0.05 * Double(i)), phase: Double(i) * 1.7)
                        .fill(colors[i])
                        .frame(height: g.size.height)
                }
            }
        }
        .animation(.linear(duration: 10), value: progress)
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
            let y = top + CGFloat(sin(Double(k) / Double(steps) * .pi * 2 + phase)) * 7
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
            Text("Sessione conclusa")
                .font(.system(size: 13))
                .foregroundStyle(t.quiet)
            Spacer(minLength: 0)
            Text("Hai toccato il telefono?")
                .font(t.displayFont(36))
                .foregroundStyle(t.ink)
            HStack(spacing: 12) {
                answer("Sì", t) { store.answer(touchedPhone: true) }
                answer("No", t) { store.answer(touchedPhone: false) }
            }
            .padding(.top, 8)
            Spacer(minLength: 0)
            Rectangle().fill(t.hairline).frame(height: 1)
            Text("Qualunque risposta va bene. Conta solo che sia vera.")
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

// MARK: - 4 · Statistiche: solo fuori dalla sessione, solo dati misurati

struct StatsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        let s = store.stats
        VStack(alignment: .leading, spacing: 14) {
            Text("Statistiche")
                .font(t.displayFont(32))
                .foregroundStyle(t.ink)

            if s.total == 0 {
                Spacer(minLength: 0)
                Text("Ancora niente da misurare. Dopo la prima sessione i numeri compaiono qui.")
                    .font(.system(size: 14))
                    .foregroundStyle(t.quiet)
                Spacer(minLength: 0)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        section("Telefono", t) {
                            row("Sessioni senza telefono", "\(s.clean) su \(s.completed)", t)
                            if let r = s.cleanRate { row("Quota senza telefono", Fmt.percent(r), t) }
                            row("Chiuse in anticipo", "\(s.endedEarly)", t)
                        }
                        section("Focus", t) {
                            row("Oggi", Fmt.minutes(s.focusToday), t)
                            row("Ultimi 7 giorni", Fmt.minutes(s.focusWeek), t)
                            row("Ultimi 30 giorni", Fmt.minutes(s.focusMonth), t)
                            row("Totale", Fmt.minutes(s.focusTotal), t)
                            if let a = s.averageSession { row("Sessione media", Fmt.minutes(a), t) }
                            if let l = s.longestSession { row("Sessione più lunga", Fmt.minutes(l), t) }
                            row("Giorni attivi (30)", "\(s.activeDays30)", t)
                            if let b = s.bestBand { row("Fascia con più focus", b, t) }
                            week(s, t)
                        }
                        section("Per modalità", t) {
                            ForEach(s.perMode) { r in
                                row("\(r.mode.title) · \(r.mode.minutes) min", "\(r.clean) su \(r.count) senza telefono", t)
                            }
                        }
                        if let med = s.medianStartDelay {
                            section("Inizio", t) {
                                row("Tempo tipico per iniziare", Fmt.seconds(med), t)
                                if let b = s.bestStartDelay { row("Il più rapido", Fmt.seconds(b), t) }
                                if let u = s.startedUnderTwoMinutes { row("Sotto i 2 minuti", "\(u.count) su \(u.of)", t) }
                            }
                        }
                        if let avg = s.averageSwitches {
                            section("Distrazioni sul Mac", t) {
                                row("Cambi di app per sessione", Fmt.decimal(avg), t)
                                if let c = s.switchesWhenClean { row("Se non tocchi il telefono", Fmt.decimal(c), t) }
                                if let x = s.switchesWhenTouched { row("Se lo tocchi", Fmt.decimal(x), t) }
                            }
                        }
                    }
                    .padding(.bottom, 4)
                }
            }
            NavFooter()
        }
    }

    private func section<C: View>(_ title: String, _ t: Theme, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.1)
                .foregroundStyle(t.quiet)
                .padding(.bottom, 4)
            content()
        }
    }

    private func row(_ title: String, _ value: String, _ t: Theme) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.system(size: 14)).foregroundStyle(t.quiet)
                Spacer(minLength: 8)
                Text(value).font(.system(size: 14, weight: .medium)).monospacedDigit().foregroundStyle(t.ink)
            }
            .padding(.vertical, 7)
            Rectangle().fill(t.hairline).frame(height: 1)
        }
    }

    /// Sette barre semplici: minuti di focus al giorno. Niente assi, niente legende.
    private func week(_ s: Stats, _ t: Theme) -> some View {
        let days = s.last7
        let peak = max(days.map(\.minutes).max() ?? 1, 1)
        let letters = ["D", "L", "M", "M", "G", "V", "S"]
        return HStack(alignment: .bottom, spacing: 8) {
            ForEach(0..<days.count, id: \.self) { i in
                let wd = Calendar.current.component(.weekday, from: days[i].day) - 1
                VStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(days[i].minutes > 0 ? t.accent : t.hairline)
                        .frame(height: max(3, 44 * CGFloat(days[i].minutes) / CGFloat(peak)))
                    Text(letters[wd]).font(.system(size: 11)).foregroundStyle(t.quiet)
                }
                .frame(maxWidth: .infinity, alignment: .bottom)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(Fmt.minutes(days[i].minutes))")
            }
        }
        .frame(height: 64, alignment: .bottom)
        .padding(.top, 12)
    }
}

// MARK: - 5 · Impostazioni

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        VStack(alignment: .leading, spacing: 16) {
            Text("Impostazioni")
                .font(t.displayFont(32))
                .foregroundStyle(t.ink)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    toggleRow("Avvia con il Mac", store.launchNote ?? "Si apre da sola quando accedi.",
                              Binding(get: { store.launchAtLogin }, set: { store.setLaunchAtLogin($0) }), t)
                    toggleRow("Tempo nella barra dei menu", "Solo i minuti, i secondi restano a :00. Spento di default.", $store.showTimeInBar, t)
                    toggleRow("Suono a fine sessione", "Un tono morbido. Spento di default.", $store.soundEnabled, t)
                    toggleRow("Conta i cambi di app", "Solo se lo attivi. Tutto resta sul Mac.", $store.trackSwitches, t)

                    label("MODALITÀ PREDEFINITA", t)
                    HStack(spacing: 8) {
                        ForEach(Mode.allCases) { m in
                            let on = store.mode == m
                            Button { withAnimation(.smooth(duration: 0.3)) { store.mode = m } } label: {
                                Text("\(m.title) \(m.minutes)")
                                    .font(.system(size: 13, weight: on ? .semibold : .regular))
                                    .foregroundStyle(t.ink)
                                    .frame(maxWidth: .infinity, minHeight: 36)
                                    .background(Capsule().fill(on ? Color(hex: t.glass.selected) : .clear))
                                    .contentShape(Capsule())
                            }
                            .buttonStyle(PressStyle())
                            .glass(Capsule(), theme: t)
                        }
                    }

                    label("TEMA", t)
                    if let sys = themes.system { systemRow(sys, t) }
                    ForEach(themes.themes) { th in themeRow(th, t) }

                    label("DATI", t)
                    HStack(spacing: 16) {
                        Button("Cartella dati") { NSWorkspace.shared.open(store.dataFolder) }
                        Button("Ricarica temi") { themes.reload() }
                    }
                    .buttonStyle(PressStyle())
                    .font(.system(size: 13))
                    .foregroundStyle(t.quiet)
                    Button(store.confirmErase ? "Sicuro? Tocca ancora per cancellare tutto" : "Cancella tutte le statistiche") {
                        withAnimation(.smooth(duration: 0.25)) {
                            if store.confirmErase { store.eraseAll() } else { store.confirmErase = true }
                        }
                    }
                    .buttonStyle(PressStyle())
                    .font(.system(size: 13))
                    .foregroundStyle(store.confirmErase ? Color(hex: "#B5483A") : t.quiet)
                    .padding(.top, 10)

                    Button("Esci da KoboDo") { NSApplication.shared.terminate(nil) }
                        .buttonStyle(PressStyle())
                        .font(.system(size: 13))
                        .foregroundStyle(t.quiet)
                        .padding(.top, 10)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("KoboDo \(AppInfo.version)")
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(t.ink)
                    Spacer()
                    Button(store.updateMessage ?? "Controlla aggiornamenti") { store.checkForUpdates() }
                        .buttonStyle(PressStyle())
                        .font(.system(size: 12))
                        .foregroundStyle(store.updateURL != nil ? t.accent : t.quiet)
                }
                Text("Uso personale, non commerciale.")
                    .font(.system(size: 12)).foregroundStyle(t.quiet)
            }
            NavFooter()
        }
    }

    private func label(_ text: String, _ t: Theme) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold)).tracking(1.1)
            .foregroundStyle(t.quiet)
            .padding(.top, 18).padding(.bottom, 8)
    }

    private func toggleRow(_ title: String, _ detail: String, _ on: Binding<Bool>, _ t: Theme) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(t.ink)
                    Text(detail).font(.system(size: 13)).foregroundStyle(t.quiet)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Toggle(title, isOn: on)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tint(t.accent)
            }
            .padding(.vertical, 12)
            Rectangle().fill(t.hairline).frame(height: 1)
        }
    }

    private func systemRow(_ sys: SystemRule, _ t: Theme) -> some View {
        let on = themes.checkedID == sys.id
        let light = themes.themes.first { $0.id == sys.light }
        let dark = themes.themes.first { $0.id == sys.dark }
        return Button { withAnimation(.smooth(duration: 0.5)) { themes.selectedID = sys.id } } label: {
            HStack(spacing: 10) {
                HStack(spacing: -6) {
                    Circle().fill(Color(hex: light?.colors.paperTop ?? "#EEEEEE")).frame(width: 18, height: 18)
                    Circle().fill(Color(hex: dark?.colors.paperTop ?? "#222222")).frame(width: 18, height: 18)
                }
                .overlay(Capsule().stroke(t.hairline, lineWidth: 0.5))
                VStack(alignment: .leading, spacing: 1) {
                    Text(sys.name).font(.system(size: 14, weight: on ? .semibold : .regular)).foregroundStyle(t.ink)
                    Text("Segue chiaro e scuro di macOS").font(.system(size: 12)).foregroundStyle(t.quiet)
                }
                Spacer()
                if on { Image(systemName: "checkmark").font(.system(size: 12, weight: .semibold)).foregroundStyle(t.accent) }
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func themeRow(_ th: Theme, _ t: Theme) -> some View {
        let on = themes.checkedID == th.id
        return Button { withAnimation(.smooth(duration: 0.5)) { themes.selectedID = th.id } } label: {
            HStack(spacing: 10) {
                HStack(spacing: -6) {
                    Circle().fill(Color(hex: th.colors.paperTop)).frame(width: 18, height: 18)
                    Circle().fill(Color(hex: th.session.paper)).frame(width: 18, height: 18)
                    Circle().fill(Color(hex: th.colors.accent)).frame(width: 18, height: 18)
                }
                .overlay(Capsule().stroke(t.hairline, lineWidth: 0.5))
                Text(th.name).font(.system(size: 14, weight: on ? .semibold : .regular)).foregroundStyle(t.ink)
                Spacer()
                if on { Image(systemName: "checkmark").font(.system(size: 12, weight: .semibold)).foregroundStyle(t.accent) }
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}


/// Superficie circolare che traduce il mouse in uno spostamento (in punti, y verso il basso).
struct DragSurface: NSViewRepresentable {
    var onChange: (CGSize) -> Void
    var onEnd: (CGSize) -> Void

    func makeNSView(context: Context) -> DragNSView {
        let v = DragNSView()
        v.onChange = onChange; v.onEnd = onEnd
        return v
    }
    func updateNSView(_ v: DragNSView, context: Context) {
        v.onChange = onChange; v.onEnd = onEnd
    }
}

final class DragNSView: NSView {
    var onChange: (CGSize) -> Void = { _ in }
    var onEnd: (CGSize) -> Void = { _ in }
    private var origin: NSPoint = .zero

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let p = convert(point, from: superview)
        let c = NSPoint(x: bounds.midX, y: bounds.midY)
        return hypot(p.x - c.x, p.y - c.y) <= bounds.width / 2 ? self : nil
    }
    override func mouseDown(with event: NSEvent) { origin = event.locationInWindow }
    override func mouseDragged(with event: NSEvent) { onChange(delta(event)) }
    override func mouseUp(with event: NSEvent) { onEnd(delta(event)) }

    private func delta(_ e: NSEvent) -> CGSize {
        CGSize(width: e.locationInWindow.x - origin.x, height: -(e.locationInWindow.y - origin.y))
    }
}


/// Superficie circolare che misura da quanto tempo il mouse resta premuto.
struct HoldSurface: NSViewRepresentable {
    var duration: Double
    var onProgress: (Double) -> Void
    var onComplete: () -> Void

    func makeNSView(context: Context) -> HoldNSView { let v = HoldNSView(); update(v); return v }
    func updateNSView(_ v: HoldNSView, context: Context) { update(v) }
    private func update(_ v: HoldNSView) {
        v.duration = duration; v.onProgress = onProgress; v.onComplete = onComplete
    }
}

final class HoldNSView: NSView {
    var duration = 2.0
    var onProgress: (Double) -> Void = { _ in }
    var onComplete: () -> Void = { }
    private var timer: Timer?
    private var t0 = Date()

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? {
        let p = convert(point, from: superview)
        return hypot(p.x - bounds.midX, p.y - bounds.midY) <= bounds.width / 2 ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        t0 = Date()
        timer?.invalidate()
        let tm = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            guard let self else { return }
            let p = min(1, Date().timeIntervalSince(self.t0) / self.duration)
            self.onProgress(p)
            if p >= 1 { self.stop(); self.onComplete() }
        }
        RunLoop.main.add(tm, forMode: .common)
        timer = tm
    }
    override func mouseUp(with event: NSEvent) { stop(); onProgress(0) }

    private func stop() { timer?.invalidate(); timer = nil }
    deinit { timer?.invalidate() }
}
