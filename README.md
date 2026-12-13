# KoboDo

Un'app per la barra dei menu di macOS che ti aiuta a **imparare a staccarti dal telefono**, non a bloccarlo.
Idea guida: un oggetto che lavora per diventare inutile.

> Stato: **v0.1, prototipo**. Serve a validare il "rito" (inizio, sessione, fine) prima di costruire l'oggetto fisico.

## Come funziona

- **Inizio:** scegli solo la modalità (Breve 25 min, Medio 52, Lungo 90). Niente materie, niente attrito.
- **Durante:** nessun numero che scende. Un disco si riempie così lentamente che guardarlo non dà nulla. L'icona nella barra dei menu non cambia mentre lavori.
- **Chiusura anticipata:** solo con un gesto deliberato (tieni premuto 2 secondi). Nessuna punizione.
- **Fine:** silenziosa. Una sola domanda, fattuale: *hai toccato il telefono?* Sì o no.
- **Statistiche:** solo fuori dalle sessioni, solo cose realmente misurate (sessioni senza telefono, minuti di focus). Il giardino cresce e non scende mai.

I dati restano sul tuo Mac, in `~/Library/Application Support/KoboDo/sessions.json`.

## Compilare (senza Xcode)

Bastano i Command Line Tools (`xcode-select --install`).

```bash
./scripts/build-app.sh      # crea build/KoboDo.app
./scripts/make-dmg.sh       # crea build/KoboDo-0.1.0.dmg con schermata di trascinamento
open build/KoboDo.app
```

Nota: senza Xcode completo i macro di SwiftUI (`@State`, ecc.) non sono disponibili. Il codice usa `ObservableObject` e `@Published`.

## Rilasci

Crea un tag `vX.Y.Z` e GitHub Actions compila il DMG universale e lo allega alla release.

L'app è firmata ad-hoc, non notarizzata: al primo avvio fai clic destro, **Apri**.

## Licenza

MIT, vedi [LICENSE](LICENSE).
