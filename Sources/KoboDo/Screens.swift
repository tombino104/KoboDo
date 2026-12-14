import AppKit
import SwiftUI

// MARK: - Pezzi comuni delle schermate a elenco

/// ScrollView verticale; nelle istantanee di sviluppo è un semplice contenitore (ImageRenderer non disegna le ScrollView).
struct Scroller<C: View>: View {
    @ViewBuilder let content: () -> C
    var body: some View {
        if Snapshot.active {
            GeometryReader { g in
                VStack(alignment: .leading, spacing: 0) { content() }
                    .frame(width: g.size.width, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .clipped()
        } else {
            ScrollView(.vertical, showsIndicators: false) { content() }
        }
    }
}

struct SectionLabel: View {
    let text: String
    let theme: Theme
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .semibold)).tracking(1.1)
            .foregroundStyle(theme.quiet)
            .padding(.top, 20).padding(.bottom, 6)
    }
}

struct Hairline: View {
    let theme: Theme
    var body: some View { Rectangle().fill(theme.hairline).frame(height: 1) }
}

/// Bottoni a segmenti di vetro (indicatore, modalità, lingua).
struct GlassSegments<T: Hashable>: View {
    let options: [T]
    let selected: T
    let title: (T) -> String
    let theme: Theme
    let pick: (T) -> Void
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.self) { o in
                let on = o == selected
                Button { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { pick(o) } } label: {
                    Text(title(o))
                        .font(.system(size: 12, weight: on ? .semibold : .regular))
                        .foregroundStyle(on ? theme.ink : theme.quiet)
                        .lineLimit(1).minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .background {
                            if on {
                                Capsule().fill(Color(hex: theme.glass.selected))
                                    .overlay(Capsule().strokeBorder(Color(hex: theme.glass.highlight), lineWidth: 0.8))
                                    .matchedGeometryEffect(id: "seg", in: ns)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(3)
        .glass(Capsule(), theme: theme, interactive: false)
    }
}

// MARK: - 4 · Statistiche: solo fuori dalla sessione, solo dati misurati

struct StatsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var themes: ThemeStore

    var body: some View {
        let t = themes.current
        let s = store.stats
        VStack(alignment: .leading, spacing: 6) {
            Text(tr("Statistiche", "Statistics"))
                .font(t.displayFont(32))
                .foregroundStyle(t.ink)

            if s.total == 0 {
                Spacer(minLength: 0)
                Text(tr("Ancora niente da misurare. Dopo la prima sessione i numeri compaiono qui.",
                        "Nothing to measure yet. Numbers show up here after your first session."))
                    .font(.system(size: 14))
                    .foregroundStyle(t.quiet)
                Spacer(minLength: 0)
            } else {
                Scroller {
                    VStack(alignment: .leading, spacing: 0) {
                        weekSection(s, t)
                        journey(t)
                        if let q = s.quality {
                            SectionLabel(text: tr("Qualità del focus", "Focus quality"), theme: t)
                            row(tr("Media dichiarata", "Your average rating"), Fmt.percent(q), t)
                            row(tr("Sessioni valutate", "Sessions rated"), "\(s.rated)", t)
                        }
                        SectionLabel(text: tr("Telefono", "Phone"), theme: t)
                        row(tr("Sessioni senza telefono", "Sessions without phone"),
                            tr("\(s.clean) su \(s.answered)", "\(s.clean) of \(s.answered)"), t)
                        if let r = s.cleanRate { row(tr("Quota senza telefono", "Phone-free rate"), Fmt.percent(r), t) }
                        row(tr("Chiuse in anticipo", "Ended early"), "\(s.endedEarly)", t)
                        if let b = s.breaks {
                            row(tr("Pause fatte", "Breaks taken"), tr("\(b.taken) su \(b.offered)", "\(b.taken) of \(b.offered)"), t)
                        }

                        SectionLabel(text: "Focus", theme: t)
                        row(tr("Oggi", "Today"), Fmt.minutes(s.focusToday), t)
                        row(tr("Ultimi 30 giorni", "Last 30 days"), Fmt.minutes(s.focusMonth), t)
                        row(tr("Totale", "Total"), Fmt.minutes(s.focusTotal), t)
                        if let a = s.averageSession { row(tr("Sessione media", "Average session"), Fmt.minutes(a), t) }
                        if let l = s.longestSession { row(tr("Sessione più lunga", "Longest session"), Fmt.minutes(l), t) }
                        row(tr("Giorni attivi (30)", "Active days (30)"), "\(s.activeDays30)", t)
                        if let b = s.bestBand { row(tr("Fascia con più focus", "Most focused time"), b, t) }

                        SectionLabel(text: tr("Per modalità", "By mode"), theme: t)
                        ForEach(s.perMode) { r in
                            row("\(r.mode.title) · \(r.mode.minutes) min",
                                tr("\(r.clean) su \(r.count) senza telefono", "\(r.clean) of \(r.count) phone-free")
                                + (r.quality.map { " · " + Fmt.percent($0) } ?? ""), t)
                        }
                        if let med = s.medianStartDelay {
                            SectionLabel(text: tr("Inizio", "Getting started"), theme: t)
                            row(tr("Tempo tipico per iniziare", "Typical time to start"), Fmt.seconds(med), t)
                            if let b = s.bestStartDelay { row(tr("Il più rapido", "Fastest"), Fmt.seconds(b), t) }
                            if let u = s.startedUnderTwoMinutes {
                                row(tr("Sotto i 2 minuti", "Under 2 minutes"), tr("\(u.count) su \(u.of)", "\(u.count) of \(u.of)"), t)
                            }
                        }
                        if let avg = s.averageSwitches {
                            SectionLabel(text: tr("Distrazioni sul Mac", "Distractions on the Mac"), theme: t)
                            row(tr("Cambi di app per sessione", "App switches per session"), Fmt.decimal(avg), t)
                            if let c = s.switchesWhenClean { row(tr("Se non tocchi il telefono", "When phone-free"), Fmt.decimal(c), t) }
                            if let x = s.switchesWhenTouched { row(tr("Se lo tocchi", "When you touch it"), Fmt.decimal(x), t) }
                        }
                    }
                    .padding(.bottom, 8)
                }
                .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.93),
                                             .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
            }
        }
    }

    /// Questa settimana, con la precedente come unico confronto. Nessun voto, solo la differenza.
    @ViewBuilder
    private func weekSection(_ s: Stats, _ t: Theme) -> some View {
        let now = s.thisWeek, prev = s.previousWeek
        SectionLabel(text: tr("Ultimi 7 giorni", "Last 7 days"), theme: t)
        if let line = s.weekSentence {
            Text(line)
                .font(t.displayFont(19)).foregroundStyle(t.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 10)
        }
        compare(tr("Focus", "Focus"), Fmt.minutes(now.focus),
                s.hasComparison ? Fmt.deltaMinutes(now.focus - prev.focus) : nil, t)
        compare(tr("Sessioni", "Sessions"), "\(now.sessions)",
                s.hasComparison ? Fmt.delta(now.sessions - prev.sessions, unit: "") : nil, t)
        if let r = now.cleanRate {
            let d = prev.cleanRate.map { Fmt.delta(Int(((r - $0) * 100).rounded()), unit: " pt") }
            compare(tr("Senza telefono", "Phone-free"), Fmt.percent(r), d, t)
        }
        if let q = now.quality {
            let d = prev.quality.map { Fmt.delta(Int(((q - $0) * 100).rounded()), unit: " pt") }
            compare(tr("Qualità del focus", "Focus quality"), Fmt.percent(q), d, t)
        }
        week(s, t)
        if s.hasComparison {
            Text(tr("Il confronto è con i 7 giorni prima.", "Compared with the 7 days before."))
                .font(.system(size: 11)).foregroundStyle(t.quiet).padding(.top, 6)
        }
    }

    /// Il percorso: quattro tappe, dove sei e cosa manca. Senza fretta e senza premi.
    @ViewBuilder
    private func journey(_ t: Theme) -> some View {
        let p = store.path
        let st = p.stage
        SectionLabel(text: tr("Percorso", "Your path"), theme: t)
        HStack(spacing: 6) {
            ForEach(Stage.allCases, id: \.self) { x in
                VStack(alignment: .leading, spacing: 5) {
                    Capsule().fill(x <= st ? t.accent : t.hairline).frame(height: 5)
                    Text(x.title).font(.system(size: 10, weight: x == st ? .semibold : .regular))
                        .foregroundStyle(x == st ? t.ink : t.quiet)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
            }
        }
        .padding(.vertical, 6)
        if let n = p.next {
            Text(n).font(.system(size: 12)).foregroundStyle(t.quiet)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 8)
        }
        if store.askEvery > 1 {
            Text(tr("Le domande arrivano una sessione su tre.", "Questions come every third session."))
                .font(.system(size: 12)).foregroundStyle(t.quiet).padding(.bottom, 8)
        }
        Hairline(theme: t)
    }

    private func row(_ title: String, _ value: String, _ t: Theme) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.system(size: 14)).foregroundStyle(t.quiet)
                Spacer(minLength: 8)
                Text(value).font(.system(size: 14, weight: .medium)).monospacedDigit().foregroundStyle(t.ink)
            }
            .padding(.vertical, 7)
            Hairline(theme: t)
        }
    }

    private func compare(_ title: String, _ value: String, _ delta: String?, _ t: Theme) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title).font(.system(size: 14)).foregroundStyle(t.quiet)
                Spacer(minLength: 8)
                if let d = delta {
                    Text(d).font(.system(size: 12, weight: .medium)).monospacedDigit()
                        .foregroundStyle(t.quiet)
                        .padding(.horizontal, 7).padding(.vertical, 2)
                        .background(Capsule().fill(t.hairline))
                }
                Text(value).font(.system(size: 14, weight: .medium)).monospacedDigit().foregroundStyle(t.ink)
            }
            .padding(.vertical, 7)
            Hairline(theme: t)
        }
    }

    /// Sette barre semplici: minuti di focus al giorno. Niente assi, niente legende.
    private func week(_ s: Stats, _ t: Theme) -> some View {
        let days = s.last7
        let peak = max(days.map(\.minutes).max() ?? 1, 1)
        let letters = Lang.current == .it ? ["D", "L", "M", "M", "G", "V", "S"] : ["S", "M", "T", "W", "T", "F", "S"]
        return HStack(alignment: .bottom, spacing: 8) {
            ForEach(0..<days.count, id: \.self) { i in
                let wd = Calendar.current.component(.weekday, from: days[i].day) - 1
                VStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(days[i].minutes > 0 ? t.accent : t.hairline)
                        .frame(height: max(4, 44 * CGFloat(days[i].minutes) / CGFloat(peak)))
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
        VStack(alignment: .leading, spacing: 6) {
            Text(tr("Impostazioni", "Settings"))
                .font(t.displayFont(32))
                .foregroundStyle(t.ink)

            Scroller {
                VStack(alignment: .leading, spacing: 0) {
                    general(t)
                    session(t)
                    focus(t)
                    hotkey(t)
                    appearance(t)
                    data(t)
                    footer(t)
                }
                .padding(.bottom, 8)
            }
            .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.93),
                                         .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
        }
    }

    // MARK: Sezioni

    @ViewBuilder private func general(_ t: Theme) -> some View {
        SectionLabel(text: tr("Generale", "General"), theme: t)
        toggleRow(tr("Avvia con il Mac", "Start with your Mac"),
                  store.launchNote ?? tr("Si apre da sola quando accedi.", "Opens by itself when you log in."),
                  Binding(get: { store.launchAtLogin }, set: { store.setLaunchAtLogin($0) }), t)
        caption(tr("Lingua", "Language"), t)
        GlassSegments(options: Lang.allCases, selected: store.language, title: { $0.label }, theme: t) {
            store.language = $0
        }
        .padding(.bottom, 12)
        Hairline(theme: t)
    }

    @ViewBuilder private func session(_ t: Theme) -> some View {
        SectionLabel(text: tr("Sessione", "Session"), theme: t)
        caption(tr("Quanto manca, a pannello aperto", "Time left, while the panel is open"), t)
        GlassSegments(options: Indicator.allCases, selected: store.indicator, title: { $0.title }, theme: t) {
            store.indicator = $0
        }
        caption(tr("Modalità predefinita", "Default mode"), t)
        GlassSegments(options: Mode.allCases, selected: store.mode, title: { "\($0.title) \($0.minutes)" }, theme: t) {
            store.mode = $0
        }
        .padding(.bottom, 12)
        Hairline(theme: t)
        toggleRow(tr("Proponi una pausa", "Suggest a break"),
                  tr("Dopo ogni sessione, lunga quanto scegli qui sotto.",
                     "After each session, as long as you choose below."), $store.breaksEnabled, t)
        if store.breaksEnabled { breakLengths(t) }
        toggleRow(tr("Apri il pannello alla fine", "Open the panel at the end"),
                  tr("A fine sessione e a fine pausa, senza rubare la tastiera.",
                     "When a session or break ends, without taking the keyboard."), $store.openAtEnd, t)
        toggleRow(tr("Tempo nella barra dei menu", "Time in the menu bar"),
                  tr("Solo i minuti, i secondi restano a :00.", "Minutes only, seconds stay at :00."), $store.showTimeInBar, t)
        toggleRow(tr("Suono alla fine", "Sound at the end"),
                  tr("Un tono morbido, a fine sessione e a fine pausa.", "A soft tone, when a session or a break ends."), $store.soundEnabled, t)
        if store.askEvery > 1 {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(tr("Domande meno spesso", "Fewer questions")).font(.system(size: 14, weight: .semibold)).foregroundStyle(t.ink)
                    Text(tr("Una sessione su tre, perché ormai il telefono resta via.",
                            "Every third session, since your phone stays away now."))
                        .font(.system(size: 12)).foregroundStyle(t.quiet).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Button(tr("Chiedi sempre", "Ask every time")) { store.askAlways() }
                    .buttonStyle(PressStyle())
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(t.accent).fixedSize()
            }
            .padding(.vertical, 11)
            Hairline(theme: t)
        }
        toggleRow(tr("Vibrazione del trackpad", "Trackpad feedback"),
                  tr("Un tocco quando il sasso entra nella conca.", "A tap when the stone reaches the basin."), $store.haptics, t)
        toggleRow(tr("Conta i cambi di app", "Count app switches"),
                  tr("Solo se lo attivi. Tutto resta sul Mac.", "Only if you turn it on. Everything stays on your Mac."),
                  $store.trackSwitches, t)
    }

    @ViewBuilder private func focus(_ t: Theme) -> some View {
        SectionLabel(text: tr("Concentrazione", "Focus mode"), theme: t)
        toggleRow(tr("Usa i Comandi Rapidi", "Use Shortcuts"),
                  tr("All'inizio e alla fine KoboDo esegue un comando rapido, per esempio \"Imposta Concentrazione\".",
                     "KoboDo runs a shortcut when a session starts and ends, for example \"Set Focus\"."),
                  $store.focusEnabled, t)
        if store.focusEnabled {
            shortcutPicker(tr("All'inizio", "On start"), store.focusStart, t) { store.focusStart = $0 }
            shortcutPicker(tr("Alla fine", "On end"), store.focusEnd, t) { store.focusEnd = $0 }
            HStack(spacing: 16) {
                linkButton(tr("Apri Comandi Rapidi", "Open Shortcuts"), t) {
                    NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Shortcuts.app"))
                }
                linkButton(tr("Aggiorna elenco", "Refresh list"), t) { store.loadShortcuts() }
            }
            .padding(.vertical, 10)
            Hairline(theme: t)
        }
    }

    @ViewBuilder private func hotkey(_ t: Theme) -> some View {
        SectionLabel(text: tr("Scorciatoia", "Shortcut"), theme: t)
        toggleRow(tr("Scorciatoia globale", "Global shortcut"),
                  tr("Apre e chiude KoboDo da qualsiasi app.", "Opens and closes KoboDo from any app."),
                  $store.hotkeyEnabled, t)
        if store.hotkeyEnabled {
            HStack {
                Text(store.recordingHotkey ? tr("Premi i tasti… (Esc annulla)", "Press the keys… (Esc cancels)")
                                           : tr("Combinazione", "Keys"))
                    .font(.system(size: 13)).foregroundStyle(t.quiet)
                Spacer()
                Button { store.recordingHotkey.toggle() } label: {
                    Text(store.recordingHotkey ? "…" : store.hotkeyLabel)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(t.ink)
                        .frame(minWidth: 64, minHeight: 30)
                        .padding(.horizontal, 6)
                        .contentShape(Capsule())
                }
                .buttonStyle(PressStyle())
                .glass(Capsule(), theme: t)
            }
            .padding(.vertical, 10)
            Hairline(theme: t)
        }
    }

    @ViewBuilder private func appearance(_ t: Theme) -> some View {
        SectionLabel(text: tr("Aspetto", "Appearance"), theme: t)
        toggleRow(tr("Finestra di vetro", "Glass window"),
                  tr("Lascia passare un po' di quello che c'è dietro.", "Lets a little of what's behind show through."),
                  $store.glassWindow, t)
        if let err = themes.loadError {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Color(hex: "#C0553F"))
                VStack(alignment: .leading, spacing: 2) {
                    Text(tr("themes.json ha un errore", "themes.json has an error"))
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(t.ink)
                    Text(err).font(.system(size: 12)).foregroundStyle(t.quiet)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(hex: "#C0553F").opacity(0.12)))
            .padding(.vertical, 8)
        }
        if let sys = themes.system { systemRow(sys, t) }
        ForEach(themes.themes) { th in themeRow(th, t) }
        Hairline(theme: t)
    }

    @ViewBuilder private func data(_ t: Theme) -> some View {
        SectionLabel(text: tr("Dati", "Data"), theme: t)
        HStack(spacing: 8) {
            pill(tr("Esporta CSV", "Export CSV"), t) { store.exportCSV() }
            pill(tr("Backup", "Back up"), t) { store.exportBackup() }
            pill(tr("Ripristina", "Restore"), t) { store.importBackup() }
        }
        if let note = store.dataNote {
            Text(note).font(.system(size: 12)).foregroundStyle(t.accent).padding(.top, 8)
        }
        HStack(spacing: 16) {
            linkButton(tr("Cartella dati", "Data folder"), t) { NSWorkspace.shared.open(store.dataFolder) }
            linkButton(tr("Ricarica temi", "Reload themes"), t) { themes.reload() }
        }
        .padding(.top, 12)
        Button(store.confirmErase ? tr("Sicuro? Tocca ancora per cancellare tutto", "Sure? Click again to erase everything")
                                  : tr("Cancella tutte le statistiche", "Erase all statistics")) {
            withAnimation(.smooth(duration: 0.25)) {
                if store.confirmErase { store.eraseAll() } else { store.confirmErase = true }
            }
        }
        .buttonStyle(PressStyle())
        .font(.system(size: 13))
        .foregroundStyle(store.confirmErase ? Color(hex: "#C0553F") : t.quiet)
        .padding(.top, 10)
        linkButton(tr("Esci da KoboDo", "Quit KoboDo"), t) { NSApplication.shared.terminate(nil) }
            .padding(.top, 10)
    }

    private func footer(_ t: Theme) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Hairline(theme: t).padding(.vertical, 14)
            HStack {
                Text("KoboDo \(AppInfo.version)")
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(t.ink)
                Spacer()
                Button(store.updateMessage ?? tr("Controlla aggiornamenti", "Check for updates")) { store.checkForUpdates() }
                    .buttonStyle(PressStyle())
                    .font(.system(size: 12))
                    .foregroundStyle(store.updateURL != nil ? t.accent : t.quiet)
            }
            Text(tr("Uso personale, non commerciale.", "Personal, non-commercial use."))
                .font(.system(size: 12)).foregroundStyle(t.quiet)
        }
    }

    // MARK: Righe

    private func caption(_ text: String, _ t: Theme) -> some View {
        Text(text).font(.system(size: 13)).foregroundStyle(t.quiet).padding(.top, 6).padding(.bottom, 8)
    }

    private func linkButton(_ title: String, _ t: Theme, _ action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(PressStyle())
            .font(.system(size: 13))
            .foregroundStyle(t.quiet)
    }

    private func pill(_ title: String, _ t: Theme, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(t.ink)
                .lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 32)
                .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .glass(Capsule(), theme: t)
    }

    private func shortcutPicker(_ title: String, _ value: String, _ t: Theme, _ set: @escaping (String) -> Void) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(title).font(.system(size: 13)).foregroundStyle(t.quiet)
                Spacer()
                Menu {
                    Button(tr("Nessuno", "None")) { set("") }
                    if !store.shortcutNames.isEmpty { Divider() }
                    ForEach(store.shortcutNames, id: \.self) { n in Button(n) { set(n) } }
                } label: {
                    Text(value.isEmpty ? tr("Nessuno", "None") : value)
                        .font(.system(size: 13, weight: .medium))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .tint(t.ink)
            }
            .padding(.vertical, 9)
            Hairline(theme: t)
        }
    }

    /// Una riga per modalità, con − e + in vetro. I valori di partenza sono convenzioni, non leggi.
    private func breakLengths(_ t: Theme) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Mode.allCases) { m in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(m.title).font(.system(size: 13, weight: .semibold)).foregroundStyle(t.ink)
                        Text(tr("dopo \(m.minutes) min", "after \(m.minutes) min"))
                            .font(.system(size: 11)).foregroundStyle(t.quiet)
                    }
                    Spacer(minLength: 0)
                    stepButton("minus", t, store.breakMinutes(m) > Store.breakRange.lowerBound) {
                        store.setBreak(m, store.breakMinutes(m) - 1)
                    }
                    Text("\(store.breakMinutes(m)) min")
                        .font(.system(size: 14, weight: .semibold)).monospacedDigit().foregroundStyle(t.ink)
                        .frame(width: 58)
                        .contentTransition(.numericText())
                        .animation(.smooth(duration: 0.25), value: store.breakMinutes(m))
                    stepButton("plus", t, store.breakMinutes(m) < Store.breakRange.upperBound) {
                        store.setBreak(m, store.breakMinutes(m) + 1)
                    }
                }
                .padding(.vertical, 7)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(tr("Si parte da Pomodoro (25+5), dai dati di DeskTime (52+17) e dai cicli di circa 90 minuti. Sono convenzioni, non regole: prova e regola.",
                        "Defaults come from Pomodoro (25+5), DeskTime's data (52+17) and roughly 90-minute cycles. They're conventions, not rules: try and adjust."))
                    .font(.system(size: 11)).foregroundStyle(t.quiet)
                    .fixedSize(horizontal: false, vertical: true)
                if !store.breakLengths.isEmpty {
                    Button(tr("Ripristina", "Reset")) { store.resetBreaks() }
                        .buttonStyle(PressStyle())
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(t.accent)
                        .fixedSize()
                }
            }
            .padding(.top, 4)
            .padding(.bottom, 11)
            Hairline(theme: t)
        }
    }

    private func stepButton(_ symbol: String, _ t: Theme, _ enabled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 11, weight: .bold)).foregroundStyle(t.ink)
                .frame(width: 30, height: 30).contentShape(Circle())
        }
        .buttonStyle(PressStyle())
        .glass(Circle(), theme: t)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(symbol == "plus" ? tr("Più lunga", "Longer") : tr("Più corta", "Shorter"))
    }

    private func toggleRow(_ title: String, _ detail: String, _ on: Binding<Bool>, _ t: Theme) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(t.ink)
                    Text(detail).font(.system(size: 12)).foregroundStyle(t.quiet)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if Snapshot.active {
                    // Interruttore disegnato: ImageRenderer non disegna i controlli AppKit.
                    Capsule().fill(on.wrappedValue ? t.accent : t.ink.opacity(0.15))
                        .frame(width: 38, height: 22)
                        .overlay(Circle().fill(.white).shadow(color: .black.opacity(0.2), radius: 1, y: 1)
                            .padding(2), alignment: on.wrappedValue ? .trailing : .leading)
                } else {
                    Toggle(title, isOn: on)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(t.accent)
                }
            }
            .padding(.vertical, 11)
            Hairline(theme: t)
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
                    Text(sys.displayName).font(.system(size: 14, weight: on ? .semibold : .regular)).foregroundStyle(t.ink)
                    Text(tr("Segue chiaro e scuro di macOS", "Follows macOS light and dark"))
                        .font(.system(size: 12)).foregroundStyle(t.quiet)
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
                Text(th.displayName).font(.system(size: 14, weight: on ? .semibold : .regular)).foregroundStyle(t.ink)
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
