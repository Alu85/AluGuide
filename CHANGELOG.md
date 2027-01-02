# Änderungen

## Unveröffentlicht
- Neu: Tooltip in der Tasche zeigt, wenn ein Gegenstand beim nächsten Händler automatisch verkauft wird – mit Grund (z. B. „für dich nicht benutzbar“, „alte Ausrüstung“)
- Behoben: Questreste löschen wurde vom Spiel blockiert („Interface-Aktion fehlgeschlagen“) – jetzt kommt der Gegenstand an den Mauszeiger und du bestätigst das Löschen selbst
- Neu: Auktionshaus-Scan zeigt den Fortschritt auf dem Knopf (Restzeit geschätzt aus dem letzten Scan, beim Einlesen in Prozent); ein zweiter Scan innerhalb von 15 Minuten wird mit Hinweis verhindert, statt eine Minute zu hängen
- Neu: Hat ein NPC nur eine Gesprächsoption (Händler, Bank, Lehrer, Flugmeister), öffnet sich das Fenster direkt – Umschalttaste = diesmal nicht
- Neu: geschätzte EP pro Stunde je Gebiet im Schritt-Guide (Questen + Reisezeit)
- Neu: deine echte EP-Rate (gemessen, Pausen zählen nicht) mit Anteil Gegner-EP und Zeit bis zum nächsten Level (`/ag ep`, zurücksetzen: `/ag ep reset`)

## 1.9.4
- Tooltip in der Tasche: Hinweis „Alt+Klick: beim nächsten Händler verkaufen“ (bei markierten: „Alt+Klick = aufheben“)

## 1.9.3
- Neu: ein Befehl für alles – `/ag` (Alu Guide): `/ag guide`, `/ag dungeon`, `/ag jetzt`, `/ag knopf`, `/ag fehler` …
  `/ag` allein zeigt alle Befehle. Die alten Befehle (`/sg`, `/dq`, `/dg`, `/alu` …) funktionieren weiter.

## 1.9.2
- Altes Dungeon-Fenster (Dungeonliste) entfernt
- Minikarten-Knopf: Linksklick öffnet den Schritt-Guide, Rechtsklick die Dungeon-Quests
- `/dg` öffnet jetzt die Dungeon-Quests

## 1.9.1
- Hinweis auf neue Versionen kommt höchstens einmal am Tag

## 1.9.0
- Neu: Hinweis auf neue Versionen – Alu-Guide-Nutzer in Gilde und Gruppe tauschen ihre Versionsnummer aus
  (das Addon selbst darf nicht ins Internet); wer WowUp nutzt, bekommt das Update dort direkt angezeigt

## 1.8.2
- Hilfe (`/alu`) und Beschreibung erklären das Markieren zum Verkaufen per Alt+Klick

## 1.8.1
- Fehler melden: Bericht und Hilfe zeigen die Meldeadresse github.com/Alu85/AluGuide/issues
- Vorlagen "Fehler melden" und "Verbesserungsvorschlag" auf GitHub

## 1.8.0
- Neu: Fehler melden (`/alu fehler`, Symbol im Schritt-Guide) und Befehlsübersicht (`/alu`)
- Neu: Gebietswahl rechnet die Reisezeit mit ein (EP pro Minute) und zeigt eine Alternative
- Neu: Titel zeigt „noch X Aufgaben“ für dein Level
- Neu: Erinnerung, wenn die Auktionshaus-Preise älter als 2 Tage sind (Schritt-Guide, Chat, Tooltip)
- Neu: Bankfach öffnet sich beim Bankier direkt
- Neu: Rezept-Schutz über alle eigenen Charaktere
- Questliste des Spiels per Symbol aus- und einblenden
- Quest-Gegenstände links neben dem Schritt-Guide
- Graue Quests werden nicht mehr automatisch angenommen; saisonale Quests sind ausgenommen
- Umbenannt von „DungeonGuide“ in „Alu Guide“ (Ordner `AluGuide`)
