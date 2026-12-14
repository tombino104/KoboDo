# KoboDo

*[Read in English](README.md)*

Un'app per la barra dei menu di macOS che ti aiuta a **imparare a staccarti dal telefono** mentre studi o lavori. Non blocca niente.
Idea guida: un oggetto che lavora per diventare inutile.

## Come funziona

- **Inizio.** Scegli la durata (Breve 25 min, Medio 52, Lungo 90), metti via il telefono e trascina il sasso nella conca.
- **Durante.** Aprendo il pannello vedi quanto manca, come anello che si chiude, riempimento o barra (lo scegli nelle Impostazioni). L'icona nella barra dei menu mostra il sasso posato nella conca. Se vuoi, mostra anche i minuti rimasti (`24:00`).
- **Chiusura anticipata.** Solo di proposito: tieni premuto il pulsante per due secondi. Nessuna penalità.
- **Fine.** Sull'icona compare un punto. Una sola domanda, fattuale: *hai toccato il telefono?* Sì o no.
- **Statistiche.** Solo fuori dalle sessioni, e solo cose misurate davvero:
  - Gli ultimi 7 giorni confrontati con i 7 precedenti.
  - Le sessioni senza telefono.
  - Il focus al giorno, al mese e in totale.
  - La sessione media e la più lunga.
  - I risultati per durata.
  - La fascia oraria migliore.
  - Il tempo che ci metti a iniziare (obiettivo: sotto i 2 minuti).
  - Se lo attivi, quante volte cambi app.
  - Nessuna serie da difendere.

La sessione sopravvive a chiusure, crash, riavvii e stop. Se è finita mentre KoboDo era chiusa, la domanda ti aspetta.

## Funzioni

- Pannello in Liquid Glass su macOS 26 e successivi (materiale traslucido sulle versioni precedenti), con i temi in un solo file JSON.
- **Concentrazione** opzionale con i Comandi Rapidi: KoboDo esegue un comando a tua scelta all'inizio e alla fine della sessione.
- **Scorciatoia da tastiera globale** opzionale per aprire il pannello. Di default è ⌥⌘K e si può cambiare.
- **Vibrazione del trackpad** quando il sasso entra nella conca (trackpad Force Touch).
- **Esportazione** in CSV, **backup e ripristino** dei dati in JSON.
- **Italiano e inglese.** Di default segue la lingua del sistema, e puoi cambiarla nelle Impostazioni.
- Avvio all'accesso, se lo vuoi.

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

`build/KoboDo.app/Contents/MacOS/KoboDo --snapshot <cartella>` salva in PNG le schermate principali, per controllare l'impaginazione. ImageRenderer non disegna il vetro, quindi in quelle immagini manca.

## Licenza

Solo uso personale, non commerciale. Vedi [LICENSE](LICENSE). Il codice è leggibile, ma non è una licenza open source.
