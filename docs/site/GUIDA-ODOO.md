# Il sito di KoboDo su Odoo

Tutto quello che serve per montare il sito con il Website Builder di Odoo (17 o 18), senza scrivere codice.

| File | Cosa contiene |
|---|---|
| `texts-en.md` | I testi in inglese, blocco per blocco |
| `testi-it.md` | Gli stessi testi in italiano |
| `images/` | Tutte le immagini, già leggere per il web |
| `anteprima.html` | Come dovrebbe venire la pagina. Aprila nel browser e tienila accanto mentre lavori |

Il sito è **una pagina sola**, in inglese, con la traduzione italiana. Si monta prima in inglese e poi si traduce.

---

## 1 · Impostazioni del sito

In **Sito web → Configurazione → Impostazioni**:

- **Lingue:** aggiungi inglese e italiano. Lingua predefinita: **inglese**.
- **Favicon:** carica `images/favicon.png`.
- **Nome del sito:** KoboDo.

---

## 2 · Tema: colori, font, pulsanti

Apri la home, premi **Modifica**, poi la scheda **Tema**.

**Colori.** Nella tavolozza (5 colori):

| Colore | Valore | Uso |
|---|---|---|
| 1 · Primario | `#5F6F52` | pulsanti, link |
| 2 · Secondario | `#8FA67E` | dettagli, icone |
| 3 · Chiaro | `#F6F3EC` | sfondo carta |
| 4 · Chiaro 2 | `#EAE6DC` | sfondo alternato |
| 5 · Scuro | `#24211D` | testo, sezioni scure |

Per le sezioni scure (copertina e chiusura) usa come sfondo `#1F2A22`, un verde molto scuro che si lega alle immagini.

**Font.**
- Titoli: **Newsreader** (Google Fonts), peso normale. È il più vicino al serif dell'app.
- Testo: **Inter**.

**Pulsanti.** Forma a pillola (bordo arrotondato al massimo), riempiti con il colore primario.

**Intestazione e piè di pagina.** Scegli un'intestazione semplice con logo a sinistra, menu al centro e un pulsante a destra. Piè di pagina minimo, su una riga.

---

## 3 · I blocchi, in ordine

Trascina i blocchi dalla scheda **Blocchi**. I nomi possono cambiare un po' tra le versioni di Odoo: scegli quello più simile.

| # | Blocco Odoo | Sfondo | Immagine |
|---|---|---|---|
| 1 | Intestazione (Tema → Intestazione) | chiaro | `app-icon.png` come logo |
| 2 | **Cover** o **Banner**, testo centrato | `#1F2A22` | `hero.jpg` sotto il testo, larghezza piena |
| 3 | **Colonne** (3 colonne, solo testo) | `#F6F3EC` | nessuna |
| 4 | **Testo - Immagine**, ripetuto 3 volte alternando i lati | `#F6F3EC` | `themes.jpg`, `indicators.jpg`, `ending.jpg` |
| 5 | **Passaggi** (o **Timeline**) con 4 passi, poi **Immagine** | `#EAE6DC` | `path.jpg` |
| 6 | **Immagine - Testo** | `#F6F3EC` | `stats-settings.jpg` |
| 7 | **Caratteristiche** (6 voci in griglia), poi **Immagine** | `#EAE6DC` | `menubar.png` |
| 8 | **Passaggi** (3 passi) con pulsante | `#F6F3EC` | nessuna |
| 9 | **FAQ** (o **Accordion**) | `#EAE6DC` | nessuna |
| 10 | **Call to action** centrato | `#1F2A22` | nessuna |
| 11 | Piè di pagina | chiaro | nessuna |

I testi di ogni blocco sono in `texts-en.md`, con gli stessi numeri.

**Immagini.** Le schermate hanno già l'ombra e lo sfondo, quindi in Odoo lasciale **senza bordo, senza ombra e senza ritaglio**. Solo `app-icon.png` va piccola, intorno ai 40 px nell'intestazione.

**Icone del blocco 7.** Odoo ha una libreria di icone: per esempio una goccia per Liquid Glass, una tavolozza per i temi, la luna per Concentrazione, la tastiera per la scorciatoia, una freccia circolare per le sessioni, il lucchetto per la privacy.

---

## 4 · Link e pulsanti

- **Tutti i pulsanti Scarica:** `https://github.com/tombino104/KoboDo/releases/latest`
  Apre la pagina dell'ultima versione, dove c'è il DMG. Quando esce una versione nuova il link resta giusto, non devi cambiarlo.
- **Menu:** collega le voci ai blocchi 4, 5 e 9. In Odoo, quando crei un link puoi scegliere una sezione della pagina: è un'ancora, e la pagina scorre fin lì.

---

## 5 · SEO e anteprima social

Nell'editor, menu **Sito → Ottimizza SEO**:

- Titolo e descrizione: dal blocco 0 di `texts-en.md`.
- Immagine social: `images/og.jpg`. È quella che compare quando condividi il link su WhatsApp, Telegram e altri.

---

## 6 · Tradurre in italiano

1. In alto a destra cambia la lingua in **Italiano**.
2. Premi **Traduci**.
3. Clicca ogni testo e sostituiscilo con quello di `testi-it.md`, blocco per blocco.
4. Per le immagini, sostituiscile con le versioni `.it` (per esempio `hero.it.jpg`). Se la tua versione di Odoo non permette immagini diverse per lingua, lascia quelle inglesi: si capiscono comunque.
5. Ripeti **Ottimizza SEO** in italiano, con titolo, descrizione e `og.it.jpg`.

---

## 7 · Prima di pubblicare

- Apri la pagina dal telefono: Odoo ha l'anteprima mobile nell'editor (icona del telefono). Le immagini larghe devono restare leggibili.
- Prova tutti i pulsanti Scarica.
- Controlla il link condiviso in una chat, per vedere l'anteprima social.
