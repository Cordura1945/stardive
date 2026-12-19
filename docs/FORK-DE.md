
# Stardive development – 0.3.0

Experimenteller Fork. Der Originalbranch und `vendor/iCTRL` bleiben unberührt.

## Start

1. IPA signieren (Feather/Siboot) und installieren. Die IPA aus Actions ist absichtlich unsigniert.
2. Den bereits funktionierenden iCTRL Runner starten; autorisiere ausschließlich deine eigene Pairing-Anfrage.
3. Settings → Action backend: **Local only**, **OpenRouter**, oder **Venice Direct**.
4. Apple Speech → Deutsch bzw. English wählen. Die Sprache ist manuell umschaltbar, nicht automatisch zweisprachig.
5. Für Venice Direct: Settings → API Keys → Venice → neuen Key speichern und testen. Venice model → Vision-Modell wählen. OpenRouter ist dafür nicht nötig. Kosten hängen vom Venice-Konto ab.
6. Talk drücken, App verlassen und sprechen. Alternativ einen Textbefehl senden (startet bei Bedarf eine Session ohne Spracherkennung; iOS benötigt weiterhin die Mikrofonerlaubnis für den Hintergrundbetrieb).
7. Bei Fehlern: Session stoppen, Settings → Diagnostics → Recent model errors.

## Lokal / ohne Action-Modell

„Öffne Einstellungen“, „Open Settings“, „Öffne Safari“, „Open Camera“, „Öffne Rechner“, „Scrolle nach unten“, „Geh zum Homebildschirm“, „Stopp“.
Weitere bekannte Apps sind in SystemApps.swift hinterlegt. Längere Aufträge gehen an das gewählte KI-Modell. Local only sendet keine Anfrage an ein Action-Modell; bei externer Spracherkennung können trotzdem Kosten entstehen. Siri/Apple Speech können je nach Gerät eine Netzwerkverbindung verwenden.

## Schnellmodus (0.3)

- Keine spekulativen Bildschirmabfragen während des Diktats: lokale Befehle warten nicht auf eine durch ein Sprachfragment ausgelöste Abfrage.
- „Suche nach dem Wetter in Berlin“, „Google Wetter Berlin“ und „Suche im Internet nach Wetter Berlin“ öffnen eine Google-Suche direkt im Standardbrowser über den Runner. Suchtext wird an Google gesendet, nicht an das Action-Modell. Allgemeine, nicht eindeutig als Websuche formulierte Suchen, mehrschrittige Aufträge oder Suchen in einer ausdrücklich genannten App bleiben beim Modell. Für beliebige Websuchen „Google …“ oder „Suche im Internet nach …“ sagen. Safari ist der Standardbrowser nur, wenn iOS so eingestellt ist.
- Settings → Diagnostics → Recent performance zeigt die letzten 60 Zeiten (Bildschirm, App-Start, Tipp-, Such- und Modellaktionen) ohne vertraulichen Text. Für Modell-Aufgaben werden auch Anzahl der Modellaufrufe und Gesamtdauer angezeigt.

Die App wartet auf das Satzende statt schon während des Sprechens KI-Anfragen zu starten. Unbekannte App-Namen werden nicht mehr mit einem beliebigen ersten Suchergebnis geöffnet. Bei unbekannten Apps den exakten Namen verwenden oder per Home-Screen navigieren.

## Build

GitHub Actions → Build Stardive IPA → neuester erfolgreicher Run → Artifacts → Stardive-unsigned. ZIP entpacken; Stardive.ipa signieren. SHA256SUMS liegt bei. Der Build erstellt nicht den Runner und benötigt keine API-Keys.

## Testplan

Automatisch: Swift-Pakettests und iOS-Simulator-App-Tests auf Xcode 27. Manuell auf dem iPhone: bestehende Runner-Verbindung, Deutsch/Englisch, lokale App-Starts, Scrollen, Texteingabe, Venice-Bilderkennung, OpenRouter, Countdown und Stop. Automatische Tests ersetzen nicht die Prüfung auf dem echten iPhone.

## Datenschutz

Schlüssel verbleiben im iOS Keychain. Provider erhalten bei KI-Aufgaben Anweisungen und Bildschirmdaten. Die Diagnostik hält bis zu 20 Modellfehler im Arbeitsspeicher; Fehlermeldungen können persönliche Daten enthalten und sollten nicht ungeprüft geteilt werden. Der Fork verändert weder die Autorisierung des Runners noch die Sicherheits-Countdowns.
