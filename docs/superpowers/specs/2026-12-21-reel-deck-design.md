# Reel Deck: progetto

Data: 21 dicembre 2026. Stato: approvato da Costantino ("hai centrato il progetto. Inizia").

## Scopo

Un'app nativa per Mac che ha l'aspetto di un registratore a bobine, di una piastra a cassette e di un giradischi (i tre schermi di riferimento), con cui ascoltare la propria musica. È soprattutto un oggetto bello da guardare e da toccare mentre si ascolta, non un sostituto di Spotify.

## Obiettivi

- Finestra a misura fissa, fedele agli schermi di riferimento: metà superiore che cambia con il selettore BOBINE / CASSETTA / VINILE, plancia inferiore sempre uguale (VU sinistro e destro, display arancione con titolo che scorre, contatore a rulli, tasti REW / PLAY / STOP / F.FWD / SKIP con spie, deviatori, LOAD/EJECT, manopola del volume).
- Sorgenti: cartella di brani locali (i brani Suno scaricati in MP3/WAV), Spotify, Amazon Music, app Musica di Apple.
- Brani locali suonati dal deck con effetti veri: TAPE/WARM (saturazione e oscillazione del nastro), tipo di nastro NORMAL / CrO₂ / METAL (timbro), NR (riduzione fruscio), CRACKLE (crepitio del vinile), 33/45 giri (velocità e tono), MECH (rumori meccanici dei tasti), REW e F.FWD reali.
- Spotify e Musica: il deck comanda l'app e legge titolo, artista, durata e posizione.
- Amazon Music: il deck la comanda con i tasti multimediali di sistema.
- VU che si muovono sul suono reale per ogni sorgente (per i servizi in streaming, ascoltando l'uscita audio della loro app).
- Animazioni: nastro che passa da una bobina all'altra secondo il tempo trascorso, mozzi della cassetta che girano, piatto che gira e braccio che avanza verso il centro, contatore a rulli.
- Tasti multimediali della tastiera e Centro di controllo funzionano con i brani locali.

## Non obiettivi (prima versione)

- Effetti analogici applicati all'audio di Spotify o Amazon.
- Registrazione.
- Pubblicazione sul Mac App Store, firma e notarizzazione.

## Vincoli

- Spotify e Amazon Music non permettono di riprodurre i loro brani dentro un'altra app: si comandano le loro app.
- Suno non ha un accesso pubblico per altre app: si usano i file scaricati.
- Amazon Music non espone titolo e artista ad altre app (il servizio di sistema "in riproduzione" è chiuso alle app di terzi da macOS 15.4): il display mostra la sorgente, non il brano.
- Ascoltare l'audio di un'altra app richiede macOS 14.2 o successivi e il permesso "Registrazione audio di sistema".
- Comandare Spotify e Musica richiede il permesso "Automazione"; i tasti multimediali simulati per Amazon possono richiedere il permesso "Accessibilità".
- Lo sviluppo avviene su un server Linux senza Mac collegato: il codice non può essere compilato né provato qui.

## Approcci considerati

1. **App nativa Swift/SwiftUI (scelta).** Accesso diretto a Core Audio (ascolto di altre app, effetti in tempo reale con AVAudioEngine), AppleScript per Spotify e Musica, finestra leggera. Contro: va compilata su un Mac.
2. Electron (tecnologie web impacchettate). Si potrebbe impacchettare da qui, ma l'ascolto di altre app e il comando di Spotify richiederebbero comunque moduli nativi; app più pesante.
3. Pagina web. Esclusa dall'utente.

## Decisioni di costruzione (scelte di Claude)

- Pacchetto Swift con un solo eseguibile e uno script `build.sh` che compila e assembla `Reel Deck.app` con il suo Info.plist (testi dei permessi). Basta Xcode o i suoi strumenti a riga di comando; nessun progetto Xcode da mantenere.
- Grafica interamente disegnata in codice (forme SwiftUI e Canvas), senza immagini: metallo spazzolato, viti, bobine, cassetta, giradischi.
- Motore audio: AVAudioEngine con lettore, variatore di velocità (33/45 e oscillazione), equalizzatore (tipo di nastro, NR, calore), distorsione leggera (saturazione), generatori di rumore (fruscio, crepitio, rumori dei tasti) e misura dei livelli per i VU.
- Verifica: poiché qui non si compila, si propone un repository GitHub con compilazione automatica su macchina macOS, così gli errori di compilazione si vedono e si correggono da questa sessione.

## Lasciato al costruttore

Proporzioni esatte, colori e animazioni fini; scelta dei valori degli effetti; comportamento dei casi limite (cartella vuota, app non installata, permessi negati), con messaggi chiari sul display.
