# KoboDo, brief di design (macOS)

Documento da portare in una sessione di Claude Design. Descrive il concetto e i vincoli, **non lo stile**: quello è da decidere.

## In una frase

Un'app per la barra dei menu di macOS che aiuta a **imparare a staccarsi dal telefono** durante lo studio. Non blocca nulla: allena. Idea guida: *un'app che lavora per diventare inutile.*

## Per chi e perché

Per chi fatica a concentrarsi, evita il compito (cambia scheda, prende il telefono) e procrastina anche l'inizio. Il telefono è sempre a portata di mano. Obiettivo misurabile: sedersi e iniziare in meno di 2 minuti, poi 25 minuti senza toccare il telefono.

## Forma

- App per la barra dei menu, popover che si apre dall'icona. Niente finestra fissa, niente icona nel Dock.
- SwiftUI/AppKit nativi. Il **Liquid Glass** si usa solo su pulsanti e controlli: è un dettaglio, non lo stile dell'app.
- Distribuita come DMG da GitHub, codice leggibile, solo uso personale e non commerciabile (vedi LICENSE).

## Principi (da rispettare)

1. **Poche decisioni.** All'inizio si sceglie solo la modalità (Breve 25, Medio 52, Lungo 90). Niente materie, niente testo libero.
2. **Durante la sessione, niente da guardare.** Nessun numero che scende, nessun conto alla rovescia. Il tempo si mostra in modo lento e "noioso": cambia più piano di quanto lo sguardo riesca a percepire. Guardarlo non deve dare nulla. L'icona nella barra dei menu non cambia mentre si lavora.
3. **Niente stimoli.** Niente movimento, lampeggi, notifiche, badge.
4. **Chiusura anticipata solo deliberata.** Gesto volontario (ora: tieni premuto 2 secondi). Nessuna punizione, nessun senso di colpa.
5. **Fine silenziosa.** Un invito, non un allarme. Suono morbido solo opzionale e spento di default.
6. **Onestà senza punizione.** A fine sessione una sola domanda binaria: "hai toccato il telefono? Sì / No". Chi ammette non viene penalizzato.
7. **Statistiche solo fuori dalle sessioni**, solo dati realmente misurati. Niente grafici complessi, niente radar, niente streak da difendere come numero.
8. **Giardino: rimandato.** Al suo posto, più statistiche e più precise (sempre solo dati misurati, solo fuori dalle sessioni).

## Schermate

| Schermata | Cosa deve fare | Note di design |
|---|---|---|
| Inizio | Scegliere la modalità e iniziare | Il gesto d'inizio è il momento chiave: va disegnato come un piccolo rito, non come un bottone qualunque. Possibile conferma "telefono lontano". |
| Sessione | Mostrare che si sta lavorando, senza dare nulla da guardare | Forma lenta e astratta. Il gesto di chiusura anticipata deve essere deliberato ma non punitivo. |
| Fine | Chiudere la sessione e porre la domanda sul telefono | Silenziosa. Due risposte, di pari dignità. |
| Giardino e statistiche | Mostrare i progressi | Solo fuori dalle sessioni. Sessioni senza telefono, minuti di focus, giardino. |
| Impostazioni | Suono, eventuale rilevamento distrazioni | Minimali. |

## Domande di design aperte

- Come si disegna il **rito d'inizio** nel software, ora che non c'è un oggetto fisico da girare o schiacciare?
- Quale forma lenta e "noiosa" per la sessione, senza ricadere in una pianta carina da guardare (esiste già Forest)?
- Come si rende il **giardino** significativo senza diventare uno stimolo da controllare?
- Dove sta il glass senza diventare lo stile dell'app?

## Da decidere con Lorenzo (funzioni)

- **Tempo di inizio:** misurare quanto passa tra l'apertura dell'app e "Inizia", come statistica sulla procrastinazione dell'inizio. *In attesa di risposta.*
- **Rilevamento distrazioni sul Mac (opzionale):** contare i cambi di app durante la sessione, solo se l'utente lo attiva, tutto in locale. Da disegnare come impostazione e come riga nelle statistiche.

## Stato attuale

Esiste un prototipo funzionante (timer, modalità, domanda finale, giardino, DMG) ma il suo aspetto è provvisorio e non vincolante.
