
# Stardive development – 0.2.0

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

Die App wartet auf das Satzende statt schon während des Sprechens KI-Anfragen zu starten. Unbekannte App-Namen werden nicht mehr mit einem beliebigen ersten Suchergebnis geöffnet. Bei unbekannten Apps den exakten Namen verwenden oder per Home-Screen navigieren.

## Build

GitHub Actions → Build Stardive IPA → neuester erfolgreicher Run → Artifacts → Stardive-unsigned. ZIP entpacken; Stardive.ipa signieren. SHA256SUMS liegt bei. Der Build erstellt nicht den Runner und benötigt keine API-Keys.

## Testplan

Automatisch: Swift-Pakettests und iOS-Simulator-App-Tests auf Xcode 27. Manuell auf dem iPhone: bestehende Runner-Verbindung, Deutsch/Englisch, lokale App-Starts, Scrollen, Texteingabe, Venice-Bilderkennung, OpenRouter, Countdown und Stop. Automatische Tests ersetzen nicht die Prüfung auf dem echten iPhone.

## Datenschutz

Schlüssel verbleiben im iOS Keychain. Provider erhalten bei KI-Aufgaben Anweisungen und Bildschirmdaten. Die Diagnostik hält bis zu 20 Modellfehler im Arbeitsspeicher; Fehlermeldungen können persönliche Daten enthalten und sollten nicht ungeprüft geteilt werden. Der Fork verändert weder die Autorisierung des Runners noch die Sicherheits-Countdowns.
