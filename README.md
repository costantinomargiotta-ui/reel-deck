# Reel Deck

Un'app per Mac che suona la tua musica con l'aspetto di un registratore a bobine, di una piastra a cassette e di un giradischi. Il selettore in alto a destra (REEL · CASSETTE · VINYL) cambia faccia; la plancia sotto resta la stessa.

## Requisiti

- macOS 14 o successivo. I VU che seguono Spotify, Musica e Amazon Music richiedono macOS 14.2 o successivo.

## Come ottenere l'app

**Senza installare nulla:** nella pagina del repository su GitHub apri la scheda *Actions*, scegli l'ultima esecuzione riuscita di "Compila Reel Deck" e scarica l'archivio **Reel-Deck** in fondo alla pagina. Dentro c'è `Reel Deck.app`: trascinala nella cartella Applicazioni.

**Compilandola da te:** servono gli strumenti per sviluppatori di Apple (`xcode-select --install` nel Terminale, oppure Xcode). Poi, nella cartella del progetto:

```bash
./build.sh
```

L'app compare in `build/Reel Deck.app`.

### Primo avvio

L'app non è firmata con un certificato Apple, quindi al primo avvio macOS la blocca. Fai clic destro sull'app, scegli **Apri** e conferma. Se non basta: Impostazioni di Sistema → Privacy e sicurezza → **Apri comunque**.

## Come si usa

Premi **LOAD** (o **EJECT** sulla cassetta, oppure ⌘O) e scegli da dove arriva la musica.

| Sorgente | Cosa fa il deck | Effetti analogici |
|---|---|---|
| Cartella di brani | Suona MP3, M4A, AAC, WAV, AIFF, FLAC dalla cartella scelta (per esempio i brani scaricati da Suno) | Sì |
| Spotify | Comanda l'app Spotify aperta, mostra titolo e artista, regola il volume | No |
| Musica | Comanda l'app Musica di Apple aperta | No |
| Amazon Music | Comanda l'app Amazon Music aperta con i tasti multimediali | No |

Spotify e Amazon Music non permettono ad altre app di suonare i loro brani: il suono esce dalla loro app e il deck fa da plancia di comando. Alexa non suona musica sul Mac; il suo catalogo è quello di Amazon Music.

### Comandi

- **REW / F.FWD**: tieni premuto per riavvolgere o avanzare.
- **PLAY**: avvia o mette in pausa. **STOP**: ferma. **SKIP**: brano successivo.
- **TAPE**: saturazione e lieve oscillazione del nastro (bobine e cassetta).
- **WARM**: suono più caldo (giradischi).
- **MECH**: rumori meccanici dei tasti.
- **NORMAL / CrO₂ / METAL**: timbro del nastro della cassetta.
- **NR**: riduce il fruscio della cassetta.
- **33 / 45**: velocità del giradischi; a 45 giri un brano a 33 suona più veloce e più acuto, come su un piatto vero.
- **CRACKLE**: crepitio del vinile. **CUE**: alza e abbassa il braccio (pausa e ripresa).
- **VOLUME**: trascina la manopola in su o in giù.
- **Schermo pieno**: l'app si apre a schermo pieno. Con ⌃⌘F esci e rientri; in finestra puoi ridimensionarla liberamente.
- Tastiera: spazio = play/pausa, ⌘→ = brano successivo, ⌘1 / ⌘2 / ⌘3 = bobine / cassetta / giradischi. I tasti multimediali funzionano con i brani locali.

### Permessi che macOS ti chiederà

- **Automazione** (Spotify, Musica): per comandare l'app e leggerne il titolo.
- **Registrazione audio di sistema** (Spotify, Musica, Amazon Music): solo per far muovere gli aghi dei VU. Il deck non registra nulla.
- **Accessibilità** (Amazon Music): per inviare i tasti multimediali.

Se un permesso viene negato, il display mostra `PERMESSO NEGATO`. Si può concedere più tardi da Impostazioni di Sistema → Privacy e sicurezza.

## Struttura del progetto

- `Sources/DeckCore`: calcoli puri (tempi, bobine, braccio, aghi, effetti), con prove automatiche.
- `Sources/ReelDeck`: l'app (grafica, motore audio, comandi verso le altre app).
- `run-tests-linux.sh`: esegue le prove di DeckCore anche senza Mac, con Docker.
