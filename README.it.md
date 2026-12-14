<h1 align="center">KoboDo</h1>

<p align="center">
  <b>Impara a staccarti dal telefono mentre studi.</b><br>
  Un'app per la barra dei menu di macOS che non blocca niente e lavora per diventare inutile.
</p>

<p align="center">
  <a href="https://github.com/tombino104/KoboDo/releases/latest"><b>Scarica</b></a> ·
  <a href="#installare">Installare</a> ·
  <a href="CHANGELOG.md">Novità</a> ·
  <a href="README.md">English</a>
</p>

<p align="center"><img src="docs/images/hero.it.jpg" alt="KoboDo: la schermata iniziale, una sessione in corso e le statistiche, sotto la barra dei menu" width="100%"></p>

## Com'è una sessione

**1 · Inizio.** Scegli la durata, metti via il telefono e trascina il sasso nella conca. Il gesto è la promessa.

| | Sessione | Pausa dopo |
|---|---|---|
| Breve | 25 min | 5 min |
| Medio | 52 min | 17 min |
| Lungo | 90 min | 20 min |

Sono punti di partenza, non regole: il Pomodoro (25+5), i dati di DeskTime (52+17) e i cicli di circa 90 minuti. Puoi cambiare ogni pausa, da 1 a 60 minuti, in **Impostazioni → Sessione**.

**2 · Durante.** Il pannello non disturba. Aprilo per vedere quanto manca, nel modo che preferisci: un anello che si chiude, un riempimento che sale o una barra. Per chiudere prima, tieni premuto il pulsante per due secondi. Nessuna penalità.

<p align="center"><img src="docs/images/indicators.it.jpg" alt="I tre indicatori del tempo rimasto: anello, riempimento e barra" width="100%"></p>

**3 · Fine, e una pausa.** Allo scadere il pannello si apre da solo, senza prenderti la tastiera. Una sola domanda, fattuale: *hai toccato il telefono?* Poi KoboDo ti propone una pausa della durata che hai scelto per quella sessione. La inizi o la salti. Quando la pausa finisce, il pannello si riapre per avvisarti.

<p align="center"><img src="docs/images/ending.it.jpg" alt="Fine sessione: la domanda, la proposta di pausa, il timer della pausa" width="100%"></p>

Se preferisci che non si apra niente da solo, disattiva **Apri il pannello alla fine** nelle Impostazioni. L'icona nella barra dei menu ti dice comunque a che punto sei:

<p align="center"><img src="docs/images/menubar.it.png" alt="Stati dell'icona nella barra dei menu: pronta, in sessione, finita, in pausa" width="80%"></p>

## Statistiche, senza serie

Solo fuori dalle sessioni, e solo cose misurate davvero. Nessuna serie da difendere.

- Gli ultimi 7 giorni confrontati con i 7 precedenti: focus, sessioni, percentuale senza telefono.
- Le sessioni senza telefono, e quante pause hai fatto davvero.
- Il focus al giorno, al mese e in totale; la sessione media e la più lunga.
- I risultati per durata, e la fascia oraria migliore.
- Il tempo che ci metti a iniziare (l'obiettivo è sotto i 2 minuti).
- Se lo attivi, quante volte cambi app.

<p align="center"><img src="docs/images/stats-settings.it.jpg" alt="Le statistiche e le impostazioni" width="72%"></p>

## Temi

Carta, Salvia e Notte, oppure **Sistema**, che segue la modalità chiara e scura. Tutti i colori stanno in un solo file JSON, e puoi aggiungere i tuoi.

<p align="center"><img src="docs/images/themes.it.jpg" alt="I temi Carta, Salvia e Notte" width="100%"></p>

## Tutto il resto

- **Liquid Glass** su macOS 26 e successivi, con un materiale traslucido sulle versioni precedenti.
- **La sessione sopravvive** a chiusure, crash, riavvii e stop. Se è finita mentre KoboDo era chiusa, la domanda ti aspetta.
- **Concentrazione** con i Comandi Rapidi, se la vuoi: KoboDo esegue un comando a tua scelta all'inizio e alla fine della sessione.
- **Una scorciatoia da tastiera globale** per aprire il pannello, spenta di default. È ⌥⌘K e puoi cambiarla.
- **Vibrazione del trackpad** quando il sasso entra nella conca.
- **Esportazione** in CSV, **backup e ripristino** in JSON. Niente lascia il tuo Mac.
- **Italiano e inglese.** Segue il sistema, oppure scegli tu.
- **Avvio all'accesso**, se lo vuoi.

## Installare

1. Scarica l'ultimo `KoboDo-x.y.z.dmg` da [Releases](https://github.com/tombino104/KoboDo/releases).
2. Aprilo e trascina KoboDo in Applicazioni.
3. L'app è firmata ad-hoc e non è notarizzata, quindi al primo avvio macOS dice *"KoboDo non è stata aperta"*. Per superare l'avviso:
   1. Apri **Impostazioni di Sistema → Privacy e sicurezza**.
   2. Scorri fino a Sicurezza e premi **Apri comunque**.

   Oppure esegui questo comando da Terminale:

   ```bash
   xattr -dr com.apple.quarantine /Applications/KoboDo.app
   ```

Serve macOS 14 o successivo.

## Aggiornare

In **Impostazioni**, premi **Controlla aggiornamenti** (KoboDo controlla solo quando lo chiedi tu). Se c'è una versione nuova, il pulsante diventa **Scarica x.y.z** e apre la pagina della release. Esci da KoboDo e trascina la nuova versione in Applicazioni, sostituendo la vecchia. I dati restano dove sono.

## Concentrazione con i Comandi Rapidi

macOS non ha un'API pubblica per attivare e disattivare la Concentrazione, quindi KoboDo usa i Comandi Rapidi.

1. Apri l'app Comandi Rapidi e crea due comandi:
   - **KoboDo inizio**, con l'azione *Imposta Concentrazione → Non disturbare → Attiva*.
   - **KoboDo fine**, con *Imposta Concentrazione → Non disturbare → Disattiva*.
2. In KoboDo, vai in **Impostazioni → Concentrazione**, attiva **Usa i Comandi Rapidi** e scegli i due comandi.

Va bene qualsiasi comando rapido: puoi usarlo anche per abbassare la luminosità, far partire una playlist e così via.

## I tuoi dati

Tutto resta sul tuo Mac, in `~/Library/Application Support/KoboDo/`:

| File | Cosa contiene |
|---|---|
| `sessions.json` | Le sessioni concluse |
| `active.json` | La sessione in corso, se c'è |
| `themes.json` | Opzionale. I tuoi temi |

## Temi

Tutti i temi stanno in [`Resources/themes.json`](Resources/themes.json): carta, colori della sessione, vetro, carattere dei titoli e trasparenza della finestra. Nessun colore è scritto nel codice.

Per aggiungerne uno tuo:

1. Metti un `themes.json` in `~/Library/Application Support/KoboDo/`. Le voci con lo stesso `id` sostituiscono quelle di serie.
2. Premi **Ricarica temi** nelle Impostazioni.

Se il file ha un errore, le Impostazioni mostrano dove si trova.

## Compilare (senza Xcode)

Bastano i Command Line Tools (`xcode-select --install`).

```bash
./scripts/build-app.sh      # crea build/KoboDo.app
./scripts/make-dmg.sh       # crea il DMG
open build/KoboDo.app
```

Senza Xcode completo i macro di SwiftUI (`@State` e altri) non sono disponibili. Il codice usa invece `ObservableObject` e `@Published`.

`build/KoboDo.app/Contents/MacOS/KoboDo --snapshot <cartella>` crea le immagini del README, in italiano e in inglese. Usa dati di esempio e preferenze a parte, quindi le tue sessioni e impostazioni non vengono toccate. ImageRenderer non sa disegnare il vetro vero, quindi in quelle immagini è imitato.

## Licenza

Solo uso personale, non commerciale. Vedi [LICENSE](LICENSE). Il codice è leggibile, ma non è una licenza open source.
