import SwiftUI

struct RootView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(spacing: 16) {
            switch store.phase {
            case .idle:
                if store.showStats {
                    StatsView(back: { store.showStats = false })
                } else {
                    IdleView(openStats: { store.showStats = true })
                }
            case .running:
                RunningView()
            case .awaitingAnswer:
                QuestionView()
            }
        }
        .padding(20)
    }
}

// MARK: - Inizio: si sceglie solo la modalità

struct IdleView: View {
    @EnvironmentObject var store: Store
    let openStats: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text("Telefono lontano. Scegli come iniziare.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            ForEach(Mode.allCases) { mode in
                Button {
                    store.start(mode)
                } label: {
                    HStack {
                        Text(mode.title).font(.headline)
                        Spacer()
                        Text("\(mode.minutes) min").foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }

            Divider()
            HStack {
                Button("Giardino e statistiche", action: openStats)
                Spacer()
                Button("Esci") { NSApplication.shared.terminate(nil) }
            }
            .buttonStyle(.link)
            .font(.footnote)
        }
    }
}

// MARK: - Durante: nessun numero, forma lenta

struct RunningView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(spacing: 20) {
            SlowDisc(progress: store.progress)
                .frame(width: 140, height: 140)
                .padding(.top, 8)

            Text("In corso")
                .font(.callout)
                .foregroundStyle(.secondary)

            // Gesto volontario e deliberato: tieni premuto 2 secondi.
            Text(store.holding ? "Continua a tenere premuto…" : "Tieni premuto per chiudere")
                .font(.footnote)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(.quaternary, in: Capsule())
                .onLongPressGesture(minimumDuration: 2, perform: {
                    store.holding = false
                    store.endEarly()
                }, onPressingChanged: { pressing in
                    store.holding = pressing
                })
        }
    }
}

/// Un disco che si riempie così piano da non essere percepibile a occhio.
struct SlowDisc: View {
    let progress: Double

    var body: some View {
        ZStack {
            Circle().stroke(.secondary.opacity(0.4), lineWidth: 2)
            Circle()
                .fill(.secondary.opacity(0.55))
                .scaleEffect(max(0.02, progress))
                .animation(.linear(duration: 10), value: progress)
        }
    }
}

// MARK: - Fine: silenziosa, una domanda binaria

struct QuestionView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(spacing: 16) {
            Text("Sessione conclusa.")
                .font(.headline)
            Text("Hai toccato il telefono?")
                .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button("No") { store.answer(touchedPhone: false) }
                    .buttonStyle(.borderedProminent)
                Button("Sì") { store.answer(touchedPhone: true) }
                    .buttonStyle(.bordered)
            }
            .controlSize(.large)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Statistiche: solo fuori dalla sessione

struct StatsView: View {
    @EnvironmentObject var store: Store
    let back: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Garden(level: store.gardenLevel)
                .frame(maxWidth: .infinity)

            statRow("Sessioni senza telefono", "\(store.cleanSessions) su \(store.completedSessions)")
            statRow("Focus questa settimana", format(store.weekFocusMinutes))
            statRow("Focus totale", format(store.totalFocusMinutes))

            Toggle("Suono morbido a fine sessione", isOn: $store.soundEnabled)
                .font(.footnote)

            Button("Indietro", action: back)
                .buttonStyle(.link)
                .font(.footnote)
        }
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit()
        }
        .font(.callout)
    }

    private func format(_ minutes: Int) -> String {
        minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
    }
}

/// Una foglia per ogni ora di focus accumulata. Non scende mai.
struct Garden: View {
    let level: Int

    var body: some View {
        let shown = min(level, 24)
        VStack(spacing: 6) {
            if shown == 0 {
                Image(systemName: "leaf").font(.largeTitle).foregroundStyle(.secondary)
                Text("Il giardino inizia con la prima ora").font(.footnote).foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 6) {
                    ForEach(0..<shown, id: \.self) { _ in
                        Image(systemName: "leaf.fill").foregroundStyle(.green.opacity(0.7))
                    }
                }
            }
        }
    }
}
