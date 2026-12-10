import SwiftUI

/// The documentation inside the app: every part of Mochi Squad as a short page in plain words, laid out like a docs
/// site (an overview, a side bar by topic, one page per word). One place only, so nobody wonders why there are two.
struct Glossary: View {
    var close: () -> Void = {}

    struct Entry: Identifiable {
        let key: String
        let symbol: String
        let word: String
        /// The one sentence under the title (and on the overview card).
        let text: String
        /// A few plain sentences more.
        var about: String = ""
        /// Where to find it and how it goes.
        var steps: [String] = []
        /// Good to know.
        var tips: [String] = []
        /// Keys of words that belong with this one.
        var related: [String] = []
        /// The fuller part of the page, to read on when something is unclear: short headed sections.
        var sections: [Section] = []
        var id: String { key }
    }

    /// One headed part of a page: a few sentences, then points (numbered or not), then an optional caution.
    struct Section: Identifiable {
        let title: String
        var text: String = ""
        var points: [String] = []
        var numbered = false
        var caution: String? = nil
        var id: String { title }
    }

    struct Group: Identifiable {
        let title: String
        let entries: [Entry]
        var id: String { title }
    }

    static var groups: [Group] { [
        Group(title: t("The basics", "Die Grundlagen"), entries: [
            Entry(key: "squad", symbol: "folder.fill", word: "Squad",
                  text: t("One project with its own folder.", "Ein Projekt mit eigenem Ordner."),
                  about: t("A squad is one project, for example your online shop or your thesis. It has its own folder on your Mac. Everything your Mochi and its helpers make for that project is saved there.",
                           "Ein Squad ist ein Projekt, zum Beispiel dein Onlineshop oder deine Abschlussarbeit. Er hat einen eigenen Ordner auf deinem Mac. Alles, was dein Mochi und seine Helfer für dieses Projekt machen, liegt dort."),
                  steps: [t("Open Tools › Helpers and chats in the left bar. The squad's name is at the top.", "Öffne Werkzeuge › Helfer und Chats in der linken Leiste. Oben steht der Name des Squads."),
                          t("A click on the name shows your squads and lets you add one.", "Ein Klick auf den Namen zeigt deine Squads, und dort kannst du einen hinzufügen."),
                          t("In every squad you talk to the same Mochi.", "In jedem Squad sprichst du mit demselben Mochi.")],
                  tips: [t("One squad per project keeps things tidy: the work on one project sees only that project's files.", "Ein Squad pro Projekt hält Ordnung: Die Arbeit an einem Projekt sieht nur die Dateien dieses Projekts.")],
                  related: ["coordinator", "helper"],
                  sections: [
                    Section(title: t("What a squad has", "Was ein Squad hat"),
                            text: t("Your Mochi, its helpers and your permanent agents may read everything inside the squad's folder. Only those you allow may write there.",
                                    "Dein Mochi, seine Helfer und deine festen Agenten dürfen alles im Ordner des Squads lesen. Schreiben darf dort nur, wem du es erlaubst."),
                            points: [
                        t("A folder on your Mac that the work happens in.", "Einen Ordner auf deinem Mac, in dem gearbeitet wird."),
                        t("Your Mochi, there as soon as you open the squad.", "Deinen Mochi, der da ist, sobald du den Squad öffnest."),
                        t("The helpers your Mochi starts, any permanent agents you set up, and a squad chat.", "Die Helfer, die dein Mochi startet, feste Agenten, die du angelegt hast, und einen Squad-Chat."),
                    ]),
                    Section(title: t("The squad menu", "Das Squad-Menü"),
                            text: t("Open **Tools** › **Helpers and chats** in the left bar and click the squad name at the top. The menu shows:", "Öffne in der linken Leiste **Werkzeuge** › **Helfer und Chats** und klick oben auf den Namen des Squads. Das Menü zeigt:"),
                            points: [
                        t("Your squads, with a tick next to the open one.", "Deine Squads, mit einem Haken beim offenen."),
                        t("**Add squad …** to choose another folder.", "**Squad hinzufügen …**, um einen anderen Ordner zu wählen."),
                        t("**Show in Finder** to open the current folder.", "**Im Finder zeigen**, um den aktuellen Ordner zu öffnen."),
                        t("**Remove squad from Mochi Squad …**, when you have more than one squad.", "**Squad aus Mochi Squad entfernen …**, wenn du mehr als einen Squad hast."),
                    ]),
                    Section(title: t("Helpers and chats", "Helfer und Chats"),
                            text: t("This drawer is where you look in on what happens behind your Mochi. Nobody needs it to get work done. It lists:",
                                    "In dieser Schublade siehst du, was hinter deinem Mochi passiert. Zum Arbeiten braucht sie niemand. Sie zeigt:"),
                            points: [
                        t("Your Mochi, its helpers and your permanent agents. A click opens a chat.", "Deinen Mochi, seine Helfer und deine festen Agenten. Ein Klick öffnet einen Chat."),
                        t("**Squad chat**, once you have a permanent agent.", "**Squad-Chat**, sobald du einen festen Agenten hast."),
                        t("**Archive**, with helpers and agents that rest.", "**Archiv**, mit Helfern und Agenten, die ruhen."),
                        t("**More chats**, with earlier conversations.", "**Weitere Chats**, mit früheren Gesprächen."),
                        t("**+** at the top creates a permanent agent. **×**, a click beside the drawer or `esc` closes it.", "**+** oben legt einen festen Agenten an. **×**, ein Klick neben die Schublade oder `esc` schließt sie."),
                    ]),
                    Section(title: t("The squad chat", "Der Squad-Chat"),
                            text: t("Click **Squad** in the drawer. A mention decides who answers:",
                                    "Klick in der Schublade auf **Squad**. Eine Erwähnung entscheidet, wer antwortet:"),
                            points: [
                        t("No mention: your Mochi.", "Keine Erwähnung: dein Mochi."),
                        t("`@Mira`: the agent or helper called Mira.", "`@Mira`: der Agent oder Helfer namens Mira."),
                        t("`@Facebook`: every member of the group Facebook.", "`@Facebook`: jedes Mitglied der Gruppe Facebook."),
                        t("`@all`: everyone in the squad.", "`@all`: alle im Squad."),
                    ]),
                    Section(title: t("Removing a squad", "Squad entfernen"),
                            text: t("Removing a squad removes its helpers, its agents and their routines from Mochi Squad. The folder and the chat histories stay on your Mac.",
                                    "Entfernst du einen Squad, verschwinden seine Helfer, seine Agenten und ihre Routinen aus Mochi Squad. Der Ordner und die Chatverläufe bleiben auf deinem Mac.")),
                    Section(title: t("Allowed folders", "Erlaubte Ordner"),
                            text: t("Mochi Squad refuses folders where agents could reach your credentials or system files:",
                                    "Mochi Squad lehnt Ordner ab, in denen Agenten an deine Zugangsdaten oder Systemdateien kämen:"),
                            points: [
                        t("Your home folder itself, or any folder above it.", "Deinen Benutzerordner selbst oder einen Ordner darüber."),
                        t("`~/Library` and `~/Applications`.", "`~/Library` und `~/Applications`."),
                        t("Hidden folders in your home folder, such as `~/.ssh`, `~/.claude` or `~/.codex`.", "Versteckte Ordner in deinem Benutzerordner, etwa `~/.ssh`, `~/.claude` oder `~/.codex`."),
                        t("Choose a folder inside your home folder instead, such as `~/Mochi Squad`.", "Wähl stattdessen einen Ordner in deinem Benutzerordner, etwa `~/Mochi Squad`."),
                    ], caution: t("Your Mochi, every helper and every agent can read the whole squad folder. Don't keep secrets there, such as a `.env` file with real keys.",
                                  "Dein Mochi, jeder Helfer und jeder Agent kann den ganzen Squad-Ordner lesen. Leg dort keine Geheimnisse ab, etwa eine `.env`-Datei mit echten Schlüsseln.")),
                  ]),
            Entry(key: "coordinator", symbol: "star.fill", word: t("Your Mochi", "Dein Mochi"),
                  text: t("The one assistant you talk to about everything.", "Der eine Assistent, mit dem du alles besprichst."),
                  about: t("You talk to one Mochi. It does small things itself, right away. For bigger work it starts helpers, checks what they made and tells you the result. You never have to pick an agent.",
                           "Du sprichst mit einem Mochi. Kleines erledigt er selbst, sofort. Für Größeres startet er Helfer, prüft, was sie gemacht haben, und sagt dir das Ergebnis. Du musst nie einen Agenten auswählen."),
                  steps: [t("Its chat is what the window shows. The Mochi at the top of the left bar always takes you back there.", "Sein Chat ist das, was das Fenster zeigt. Der Mochi oben in der linken Leiste bringt dich immer dorthin zurück."),
                          t("Write to it what you need, in your own words.", "Schreib ihm, was du brauchst, in deinen eigenen Worten."),
                          t("It tells you in one sentence what is running, and reports when it is done.", "Er sagt dir in einem Satz, was läuft, und meldet sich, wenn es fertig ist.")],
                  tips: [t("You can rename it under Settings › General.", "Umbenennen kannst du ihn unter Einstellungen › Allgemein."),
                         t("`⌘1` opens its chat from anywhere in the window.", "`⌘1` öffnet seinen Chat von überall im Fenster.")],
                  related: ["helper", "skills", "memory", "watcher"],
                  sections: [
                    Section(title: t("What you can ask", "Was du fragen kannst"),
                            text: t("Anything. It sees the state of all your squads, helpers, sessions and routines, and it can read saved chats. For example:",
                                    "Alles. Er sieht den Stand all deiner Squads, Helfer, Sitzungen und Routinen und kann gespeicherte Chats lesen. Zum Beispiel:"),
                            points: [
                        t("“Build me a small website for my café.”", "„Bau mir eine kleine Webseite für mein Café.“"),
                        t("“What is running right now?”", "„Was läuft gerade?“"),
                        t("“What did the morning routine find?”", "„Was hat die Morgenroutine gefunden?“"),
                        t("“Where do I switch off dictation over Apple's servers?”", "„Wo schalte ich das Diktieren über Apples Server aus?“"),
                    ]),
                    Section(title: t("How it works", "So arbeitet er"), points: [
                        t("Small things it does itself: an answer, a look into a file, a short text.", "Kleines macht er selbst: eine Antwort, ein Blick in eine Datei, ein kurzer Text."),
                        t("For bigger work, and for work one of its skills describes, it starts helpers. Each gets a role, a complete task and a fitting model.", "Für Größeres und für Arbeit, die einer seiner Skills beschreibt, startet er Helfer. Jeder bekommt eine Rolle, einen vollständigen Auftrag und ein passendes Modell."),
                        t("A helper's report comes back to it by itself. It checks the result, sends the helper back if something is missing, and then tells you.", "Der Bericht eines Helfers kommt von selbst zu ihm zurück. Er prüft das Ergebnis, schickt den Helfer noch einmal los, wenn etwas fehlt, und sagt es dir dann."),
                        t("While helpers work, it stays free for your next question.", "Während Helfer arbeiten, bleibt er frei für deine nächste Frage."),
                    ]),
                    Section(title: t("Getting to know you", "Kennenlernen"),
                            text: t("After the tour your Mochi asks who you are and what you are working on. It offers to look around so that you don't have to explain everything, and asks for a yes before each source. It then shows what it understood, and keeps in Mochi Memory only what you confirmed.",
                                    "Nach der Tour fragt dein Mochi, wer du bist und woran du arbeitest. Er bietet an, sich umzusehen, damit du nicht alles erklären musst, und fragt vor jeder Quelle nach deinem Ja. Dann zeigt er, was er verstanden hat, und merkt sich im Mochi Memory nur, was du bestätigt hast.")),
                    Section(title: t("Reaching it", "So erreichst du ihn"),
                            text: t("Helpers and agents cannot write to your Mochi on their own. Only you can; a helper's report is passed on by the app.", "Helfer und Agenten können deinem Mochi nicht von sich aus schreiben. Das kannst nur du; den Bericht eines Helfers reicht die App weiter."),
                            points: [
                        t("In its own chat.", "In seinem eigenen Chat."),
                        t("In the squad chat: a message without a mention goes to it.", "Im Squad-Chat: Eine Nachricht ohne Erwähnung geht an ihn."),
                        t("From your phone, through the iPhone app, Telegram or WhatsApp.", "Vom Handy, über die iPhone-App, Telegram oder WhatsApp."),
                    ], caution: t("Whoever has your unlocked phone can give your Mochi tasks, with everything it may do. Choose its rights with that in mind.",
                                  "Wer dein entsperrtes Handy hat, kann deinem Mochi Aufgaben geben, mit allem, was er darf. Wähl seine Rechte mit Bedacht.")),
                    Section(title: t("One chat that tidies itself", "Ein Chat, der sich selbst aufräumt"),
                            text: t("When your Mochi's chat gets long, it sums itself up and goes on fresh, from about 85 % of what fits. One line says so while it happens. The earlier chat stays under **More chats** in **Helpers and chats**, and what matters is in Mochi Memory.",
                                    "Wird der Chat deines Mochi lang, fasst er sich selbst zusammen und macht frisch weiter, ab etwa 85 % dessen, was hineinpasst. Eine Zeile sagt das, während es passiert. Der frühere Chat bleibt unter **Weitere Chats** in **Helfer und Chats**, und was wichtig ist, steht im Mochi Memory.")),
                    Section(title: t("Suggested settings", "Vorgeschlagene Einstellungen"),
                            text: t("Ask it to change a setting, or it suggests one when it would clearly help. A card **Suggested change** shows what changes and why. Nothing changes before you click **Apply**.",
                                    "Bitte ihn, eine Einstellung zu ändern, oder er schlägt eine vor, wenn sie klar hilft. Eine Karte **Vorschlag: Einstellung ändern** zeigt, was sich ändert und warum. Vor **Übernehmen** ändert sich nichts."),
                            points: [
                        t("For the app, for example the language, dictation or what happens when a plan is used up.", "Für die App, zum Beispiel die Sprache, das Diktieren oder was passiert, wenn ein Abo aufgebraucht ist."),
                        t("For your Mochi or a permanent agent, for example its model, its rights, its job or its tasks.", "Für deinen Mochi oder einen festen Agenten, zum Beispiel sein Modell, seine Rechte, seinen Job oder seine Aufgaben."),
                        t("Full access and operating the computer are never suggested. They stay your own decision.", "Vollzugriff und das Bedienen des Computers schlägt er nie vor. Das bleibt deine Entscheidung."),
                    ]),
                    Section(title: t("Looking after squads", "Von selbst nachsehen"),
                            text: t("In Settings under **This Mac**, turn on **Mochi looks after the squad on its own**. Every 15 minutes Mochi checks, without AI, whether something happened, for example a failed routine or a question waiting for an hour. Only then does your Mochi take a look and suggest something.",
                                    "Schalte in den Einstellungen unter **Dieser Mac** **Mochi schaut von selbst nach dem Squad** ein. Alle 15 Minuten prüft Mochi ohne KI, ob etwas passiert ist, etwa eine fehlgeschlagene Routine oder eine Frage, die seit einer Stunde wartet. Erst dann schaut dein Mochi hin und macht einen Vorschlag."),
                            points: [
                        t("A card offers **Do it**, **Later** and **No**. Nothing happens until you say yes.", "Eine Karte bietet **Mach**, **Später** und **Nein**. Bis du Ja sagst, passiert nichts."),
                        t("Quiet from 10 pm to 7 am, and at most 3 suggestions a day.", "Still von 22 bis 7 Uhr und höchstens 3 Vorschläge am Tag."),
                        t("Paused from 80 % usage of your plan. As long as nothing changes, the check uses none of your plan.", "Pausiert ab 80 % Verbrauch deines Abos. Solange sich nichts ändert, verbraucht die Prüfung nichts von deinem Abo."),
                    ]),
                    Section(title: t("Limits", "Grenzen"), points: [
                        t("Tasks and reports between your Mochi, helpers and agents pause after 40 within half an hour without a word from you. Write anything, or click **Let them go on**.",
                          "Aufträge und Berichte zwischen deinem Mochi, Helfern und Agenten pausieren nach 40 in einer halben Stunde ohne ein Wort von dir. Schreib irgendetwas oder klick auf **Weiterarbeiten lassen**."),
                        t("It cannot give a task to an agent with full access or computer use unless it may do the same itself. Then it asks you to write to that agent.",
                          "Einem Agenten mit Vollzugriff oder Computerbedienung kann er nur Aufgaben geben, wenn er selbst dasselbe darf. Sonst bittet er dich, diesem Agenten selbst zu schreiben."),
                        t("In files it may do only what its own rights allow. A new Mochi may work in the squad's folder. A Mochi from an earlier version keeps the rights it had.", "In Dateien darf er nur, was seine eigenen Rechte erlauben. Ein neuer Mochi darf im Squad-Ordner arbeiten. Ein Mochi aus einer früheren Version behält die Rechte, die er hatte."),
                    ]),
                    Section(title: t("Changing it", "Ihn ändern"),
                            text: t("Open its chat and click its name at the top (**Edit agent**). You change its name, tasks, character, provider, model and rights there. It cannot be removed.",
                                    "Öffne seinen Chat und klick oben auf seinen Namen (**Agent bearbeiten**). Name, Aufgaben, Charakter, Anbieter, Modell und Rechte änderst du dort. Entfernen lässt er sich nicht.")),
                  ]),
            Entry(key: "helper", symbol: "person.2.fill", word: t("Helper", "Helfer"),
                  text: t("Someone your Mochi starts for one piece of work.", "Jemand, den dein Mochi für ein Stück Arbeit startet."),
                  about: t("A helper is started by your Mochi, not by you. It gets a first name such as Nori or Yuzu, a role such as Web designer, and one task. It works in a chat of its own and reports back to your Mochi.",
                           "Einen Helfer startet dein Mochi, nicht du. Er bekommt einen Vornamen wie Nori oder Yuzu, eine Rolle wie Webdesigner und einen Auftrag. Er arbeitet in einem eigenen Chat und berichtet deinem Mochi."),
                  steps: [t("While helpers work, each shows as a line under your Mochi's chat: who, which role, what it is doing.", "Solange Helfer arbeiten, steht jeder als Zeile unter dem Chat deines Mochi: wer, welche Rolle, was er gerade tut."),
                          t("A click on the line opens the helper's own chat.", "Ein Klick auf die Zeile öffnet den eigenen Chat des Helfers."),
                          t("Its report appears in your Mochi's chat as one line, such as “Nori reported”. A click opens it.", "Sein Bericht erscheint im Chat deines Mochi als eine Zeile, etwa „Nori hat berichtet“. Ein Klick klappt ihn auf.")],
                  tips: [t("You don't have to read the reports. Your Mochi checks them and tells you what matters.", "Die Berichte musst du nicht lesen. Dein Mochi prüft sie und sagt dir, was wichtig ist.")],
                  related: ["coordinator", "agent", "rights", "runningTasks"],
                  sections: [
                    Section(title: t("What a helper may do", "Was ein Helfer darf"), points: [
                        t("A helper works with the same rights as your Mochi.", "Ein Helfer arbeitet mit denselben Rechten wie dein Mochi."),
                        t("Usually that is **Work in its folder**: it creates and changes files in the squad's folder only.", "Meist ist das **Im Squad-Ordner arbeiten**: Er legt nur im Ordner des Squads Dateien an und ändert sie."),
                        t("If your Mochi has **Full access**, its helpers have it too and do not ask.", "Hat dein Mochi **Vollzugriff**, haben seine Helfer ihn auch und fragen nicht nach."),
                        t("A helper never operates the screen, whatever your Mochi may do.", "Den Bildschirm bedient ein Helfer nie, egal was dein Mochi darf."),
                        t("It has the skills and the memory of the squad.", "Er hat die Skills und das Gedächtnis des Squads."),
                        t("If a helper does ask before a step, the card appears right in your Mochi's chat. You answer there.", "Fragt ein Helfer doch vor einem Schritt, erscheint die Karte direkt im Chat deines Mochi. Du antwortest dort."),
                    ], caution: t("Full access for your Mochi is full access for every helper it starts, and for the skills they follow. Give it only if you trust all of that.",
                                  "Vollzugriff für deinen Mochi ist Vollzugriff für jeden Helfer, den er startet, und für die Skills, denen sie folgen. Gib ihn nur, wenn du all dem vertraust.")),
                    Section(title: t("In the chat", "Im Chat"), points: [
                        t("In your Mochi's chat, a helper's report is folded into one line. Open it only when you are curious.", "Im Chat deines Mochi ist der Bericht eines Helfers zu einer Zeile eingeklappt. Klapp ihn nur auf, wenn du neugierig bist."),
                        t("In a helper's chat, the task from your Mochi is folded the same way, as “Task from Mochi”.", "Im Chat eines Helfers ist der Auftrag deines Mochi genauso eingeklappt, als „Auftrag von Mochi“."),
                        t("You may write to a helper in its chat. Usually you tell your Mochi instead.", "Du kannst einem Helfer in seinem Chat schreiben. Meist sagst du es einfach deinem Mochi."),
                    ]),
                    Section(title: t("Coming and going", "Kommen und Gehen"), points: [
                        t("At most 4 helpers work at the same time in one squad.", "Höchstens 4 Helfer arbeiten in einem Squad gleichzeitig."),
                        t("The same role again continues with the same helper, so it knows what it did before.", "Dieselbe Rolle noch einmal macht mit demselben Helfer weiter, er weiß also, was er vorher getan hat."),
                        t("About ten minutes after its report, a helper's session closes. Its chat stays.", "Etwa zehn Minuten nach seinem Bericht schließt die Sitzung eines Helfers. Sein Chat bleibt."),
                        t("A helper without work for a day is archived. Nothing is deleted: it rests under **Archive** in **Helpers and chats**, and the same role brings it back.", "Ein Helfer, der einen Tag keine Arbeit hatte, wird archiviert. Gelöscht wird nichts: Er ruht unter **Archiv** in **Helfer und Chats**, und dieselbe Rolle holt ihn zurück."),
                    ]),
                    Section(title: t("Models", "Modelle"),
                            text: t("Your Mochi chooses a model for each helper: a strong one for design, writing and hard thinking, a faster one for simple work. That is lighter on your plan. A helper has nothing to set up: if you want another model, just tell your Mochi.",
                                    "Dein Mochi wählt für jeden Helfer ein Modell: ein starkes für Design, Texte und schwieriges Denken, ein schnelleres für einfache Arbeit. Das schont dein Abo. Bei einem Helfer gibt es nichts einzustellen: Willst du ein anderes Modell, sag es einfach deinem Mochi.")),
                  ]),
            Entry(key: "agent", symbol: "person.fill", word: t("Permanent agent", "Fester Agent"),
                  text: t("A team member you set up yourself, with one job.", "Ein Teammitglied, das du selbst anlegst, mit einer Aufgabe."),
                  about: t("Most work needs no agent of your own: your Mochi starts helpers. A permanent agent is for a job you want to shape yourself, with its own name, tasks, model and rights. Agents from earlier versions are permanent agents and stay as they are.",
                           "Für die meiste Arbeit brauchst du keinen eigenen Agenten: Dein Mochi startet Helfer. Ein fester Agent ist für eine Aufgabe, die du selbst gestalten willst, mit eigenem Namen, Modell und Rechten. Agenten aus früheren Versionen sind feste Agenten und bleiben, wie sie sind."),
                  steps: [t("Open Tools › Helpers and chats in the left bar. The + at the top creates a permanent agent.", "Öffne Werkzeuge › Helfer und Chats in der linken Leiste. Das + oben legt einen festen Agenten an."),
                          t("A click on its name at the top of its chat opens its settings.", "Ein Klick auf seinen Namen oben im Chat öffnet seine Einstellungen."),
                          t("There you set its job, its model and its rights.", "Dort legst du seine Aufgabe, sein Modell und seine Rechte fest.")],
                  tips: [t("Your Mochi gives a permanent agent the work its job fits.", "Dein Mochi gibt einem festen Agenten die Arbeit, die zu seinem Job passt."),
                         t("An agent you no longer need can be archived with a right-click in **Helpers and chats**.", "Einen Agenten, den du nicht mehr brauchst, archivierst du per Rechtsklick in **Helfer und Chats**.")],
                  related: ["helper", "rights", "plan", "coordinator"],
                  sections: [
                    Section(title: t("Creating an agent", "Einen Agenten anlegen"),
                            text: t("Click **+** at the top of **Helpers and chats**, or ask your Mochi for a permanent agent. The short wizard asks one question per page:",
                                    "Klick auf **+** oben in **Helfer und Chats** oder bitte deinen Mochi um einen festen Agenten. Der kurze Assistent stellt eine Frage pro Seite:"),
                            points: [
                        t("Its name. You address it by this name in the squad chat, so it must be unique in the squad.", "Seinen Namen. Mit ihm sprichst du ihn im Squad-Chat an, deshalb muss er im Squad eindeutig sein."),
                        t("Its job title. A suggestion such as **Developer** or **Reviewer** fills in fitting tasks and rights.", "Seinen Job. Ein Vorschlag wie **Entwickler** oder **Reviewer** füllt passende Aufgaben und Rechte aus."),
                        t("Its task, and a few words on how it should behave.", "Seine Aufgabe und ein paar Worte dazu, wie er sich verhalten soll."),
                        t("Provider and model: **Claude** or **ChatGPT**.", "Anbieter und Modell: **Claude** oder **ChatGPT**."),
                        t("Its rights, and whether it may operate the computer. Then click **Create agent**.", "Seine Rechte und ob er den Computer bedienen darf. Dann klickst du auf **Agent anlegen**."),
                    ], numbered: true),
                    Section(title: t("Asking your Mochi", "Deinen Mochi bitten"),
                            text: t("Say it in so many words, for example “Create a permanent copywriter called Lena who works with Sonnet.” Your Mochi asks back for anything unclear, creates the agent, and the newcomer introduces itself in the squad chat.",
                                    "Sag es ausdrücklich, zum Beispiel „Leg eine feste Texterin namens Lena an, die mit Sonnet arbeitet.“ Dein Mochi fragt nach, was unklar ist, legt den Agenten an, und der Neue stellt sich im Squad-Chat vor."),
                            points: [
                        t("A new agent gets **Look only** or **Work in its folder**.", "Ein neuer Agent bekommt **Nur anschauen** oder **Im Squad-Ordner arbeiten**."),
                        t("If you ask for full access, the agent works in its folder until you click **Give full access**. Open requests wait under **Requests** in the left bar.",
                          "Willst du Vollzugriff, arbeitet der Agent im Squad-Ordner, bis du auf **Vollzugriff geben** klickst. Offene Anfragen warten unter **Anfragen** in der linken Leiste."),
                        t("Operating the computer you switch on yourself, in **Edit agent**.", "Das Bedienen des Computers schaltest du selbst ein, in **Agent bearbeiten**."),
                    ]),
                    Section(title: t("Edit agent", "Agent bearbeiten"),
                            text: t("Click the name at the top of a chat. This works for your Mochi and for permanent agents; helpers are only there for one piece of work and have nothing to set up. There you change the following, then click **Save**:",
                                    "Klick oben in einem Chat auf den Namen. Das geht bei deinem Mochi und bei festen Agenten; Helfer sind nur für eine Arbeit da, bei ihnen gibt es nichts einzustellen. Dort änderst du Folgendes und klickst dann auf **Speichern**:"),
                            points: [
                        t("**Name** and **Job**: how you address it and what shows next to its name.", "**Name** und **Job**: wie du ihn ansprichst und was neben seinem Namen steht."),
                        t("**Tasks** and **Character**: what it should do, and its tone and way of working.", "**Aufgaben** und **Charakter**: was er tun soll, und sein Ton und seine Arbeitsweise."),
                        t("**Provider** and **Model**: Claude (runs in Claude Code) or ChatGPT (runs in Codex), and the model it thinks with.",
                          "**Anbieter** und **Modell**: Claude (läuft in Claude Code) oder ChatGPT (läuft in Codex) und das Modell, mit dem er denkt."),
                        t("**Rights** and **Computer**: what it may touch, and whether it may operate the computer.", "**Rechte** und **Computer**: was er anfassen darf und ob er den Computer bedienen darf."),
                    ]),
                    Section(title: t("Models", "Modelle"),
                            text: t("With Claude: Fable 5.2, the most capable, Opus 5.5, a strong all-rounder, or Sonnet 5.5 and Haiku 5.5, which are faster and lighter on your plan. With Codex you see the models your Codex installation reports.",
                                    "Mit Claude: Fable 5.2, das stärkste Modell, Opus 5.5 als starker Allrounder oder Sonnet 5.5 und Haiku 5.5, die schneller sind und dein Abo weniger belasten. Mit Codex siehst du die Modelle, die deine Codex-Installation meldet."),
                            points: [
                        t("Next to the model you choose how hard it thinks. **Reasoning depth: automatic** leaves it to the program.", "Neben dem Modell wählst du, wie gründlich er denkt. **Denktiefe automatisch** überlässt das dem Programm."),
                        t("Deeper thinking is slower and uses more of your plan.", "Gründlicheres Denken ist langsamer und verbraucht mehr von deinem Abo."),
                    ]),
                    Section(title: t("Changes while it works", "Änderungen während der Arbeit"),
                            text: t("What an agent is set to is fixed when its session starts. If you change it meanwhile, the chat says so and offers **Restart agent**. Taking rights away is the exception: the running session ends at once.",
                                    "Was für einen Agenten eingestellt ist, steht fest, wenn seine Sitzung startet. Änderst du etwas währenddessen, sagt der Chat das und bietet **Agent neu starten** an. Nimmst du Rechte weg, endet die laufende Sitzung dagegen sofort.")),
                    Section(title: t("Right-click", "Rechtsklick"),
                            text: t("Right-click a helper or an agent in **Helpers and chats**. Each step first shows what will happen.", "Klick in **Helfer und Chats** mit rechts auf einen Helfer oder Agenten. Jeder Schritt zeigt erst, was passieren wird."),
                            points: [
                        t("**New chat …** starts fresh. Name, role, rights and memory stay, and the old chat stays under **More chats**.", "**Neuer Chat …** fängt frisch an. Name, Rolle, Rechte und Gedächtnis bleiben, der alte Chat liegt unter **Weitere Chats**."),
                        t("**Edit …** opens its settings.", "**Bearbeiten …** öffnet seine Einstellungen."),
                        t("**Schedule as routine …** opens a new routine for it.", "**Als Routine einplanen …** öffnet eine neue Routine für ihn."),
                        t("**Group** puts it into a group with colleagues.", "**Gruppe** steckt ihn in eine Gruppe mit Kollegen."),
                        t("**Pass knowledge to** sends a short summary of its latest chat to a colleague.", "**Wissen weitergeben an** schickt eine kurze Zusammenfassung seines letzten Chats an einen Kollegen."),
                        t("**Archive …** puts it aside without deleting anything.", "**Archivieren …** legt ihn beiseite, ohne etwas zu löschen."),
                    ]),
                    Section(title: t("Groups", "Gruppen"),
                            text: t("Agents that work together can form a group, for example Facebook with a researcher, a reviewer and a writer. In the squad chat, `@Facebook` reaches every member.",
                                    "Agenten, die zusammenarbeiten, bilden eine Gruppe, zum Beispiel Facebook mit Researcher, Reviewer und Autor. Im Squad-Chat erreicht `@Facebook` jedes Mitglied."),
                            points: [
                        t("An agent is in at most one group. Your Mochi is in none.", "Ein Agent ist in höchstens einer Gruppe. Dein Mochi in keiner."),
                        t("Right-click a group's heading for **Rename group …** or **Dissolve group**.", "Ein Rechtsklick auf die Überschrift einer Gruppe bietet **Gruppe umbenennen …** und **Gruppe auflösen**."),
                    ]),
                    Section(title: t("Archive and remove", "Archivieren und entfernen"),
                            text: t("An archived agent rests: its session ends, its routines pause, and nothing is deleted. Once something is archived, the line **Archive** shows at the end of **Helpers and chats**; a click opens it.",
                                    "Ein archivierter Agent ruht: Seine Sitzung endet, seine Routinen pausieren, und nichts wird gelöscht. Sobald etwas archiviert ist, steht am Ende von **Helfer und Chats** die Zeile **Archiv**; ein Klick öffnet es."),
                            points: [
                        t("**Bring back** returns the agent with its chats and settings.", "**Zurückholen** holt den Agenten mit seinen Chats und Einstellungen zurück."),
                        t("**Delete agent …** removes it and its routines for good. Its chats stay readable under **More chats**.", "**Agent löschen …** entfernt ihn und seine Routinen endgültig. Seine Chats bleiben unter **Weitere Chats** lesbar."),
                        t("Your Mochi cannot be removed.", "Dein Mochi lässt sich nicht entfernen."),
                    ]),
                  ]),
            Entry(key: "plan", symbol: "creditcard.fill", word: t("Plan", "Abo"),
                  text: t("Your Mochi and its helpers work with your own Claude or ChatGPT plan.", "Dein Mochi und seine Helfer arbeiten mit deinem eigenen Claude- oder ChatGPT-Abo."),
                  about: t("All the work runs on your own plan. You sign in inside Claude Code or Codex. Mochi Squad never sees or stores your password.",
                           "Die ganze Arbeit läuft über dein eigenes Abo. Angemeldet wird direkt in Claude Code oder Codex. Mochi Squad sieht und speichert dein Passwort nie."),
                  steps: [t("You sign in under Settings › Plans & programs.", "Angemeldet wird unter Einstellungen › Abos & Programme."),
                          t("You can add more than one plan.", "Du kannst mehrere Abos eintragen."),
                          t("For your Mochi or a permanent agent you can choose which plan it works with. Helpers usually work with your Mochi's plan.", "Für deinen Mochi oder einen festen Agenten kannst du wählen, mit welchem Abo er arbeitet. Helfer arbeiten meist mit dem Abo deines Mochi.")],
                  tips: [t("With several plans the work is spread, and one limit stops less.", "Mit mehreren Abos verteilt sich die Arbeit, und ein Limit bremst weniger.")],
                  related: ["planLimit", "agent"],
                  sections: [
                    Section(title: t("How sign-in works", "So läuft die Anmeldung"),
                            text: t("Mochi Squad starts the official Claude Code and Codex programs on your Mac. You sign in inside those programs, with your own account. The sign-in stays with the program; Mochi Squad stores no credentials.",
                                    "Mochi Squad startet die offiziellen Programme Claude Code und Codex auf deinem Mac. Angemeldet wird in diesen Programmen, mit deinem eigenen Konto. Die Anmeldung bleibt beim Programm; Mochi Squad speichert keine Zugangsdaten.")),
                    Section(title: t("Signing in", "Anmelden"), points: [
                        t("Click **Sign in** next to Claude Code or Codex, under **Agent programs**.", "Klick unter **Agent-Programme** neben Claude Code oder Codex auf **Anmelden**."),
                        t("A window **Sign in in your browser** opens, and your browser opens a moment later.", "Ein Fenster **Melde dich im Browser an** geht auf, und kurz danach öffnet sich dein Browser."),
                        t("Confirm the sign-in with your plan in the browser.", "Bestätige die Anmeldung mit deinem Abo im Browser."),
                        t("If the browser shows a code, click **The browser shows a code**, paste it and click **Send**.", "Zeigt der Browser einen Code, klick auf **Der Browser zeigt einen Code**, füg ihn ein und klick auf **Senden**."),
                    ], numbered: true),
                    Section(title: t("Which plan", "Welches Abo"),
                            text: t("One is enough. Your Mochi, its helpers and every agent can run on either.", "Eins reicht. Dein Mochi, seine Helfer und jeder Agent können mit beiden arbeiten."),
                            points: [
                        t("Claude Code: Claude Pro, Max or Ultra, or a Team or Enterprise seat that includes Claude Code.", "Claude Code: Claude Pro, Max oder Ultra oder ein Team- oder Enterprise-Platz mit Claude Code."),
                        t("Codex: ChatGPT Plus or Pro, or a Business, Enterprise or Edu seat. Free and Go include Codex with tight limits.", "Codex: ChatGPT Plus oder Pro oder ein Business-, Enterprise- oder Edu-Platz. Free und Go enthalten Codex mit engen Limits."),
                    ]),
                    Section(title: t("More plans", "Weitere Abos"),
                            text: t("Under Settings › **Plans & programs** › **More plans**, type a name such as Work and click **Add plan**. Then sign in with that plan's account.",
                                    "Unter Einstellungen › **Abos & Programme** › **Weitere Abos** tippst du einen Namen wie Arbeit ein und klickst auf **Abo hinzufügen**. Dann meldest du dich mit dem Konto dieses Abos an."),
                            points: [
                        t("In **Edit agent**, **Claude plan** or **ChatGPT plan** chooses the plan. It shows once you added a plan for that program.", "In **Agent bearbeiten** wählst du das Abo unter **Claude-Abo** oder **ChatGPT-Abo**. Das erscheint, sobald du für das Programm ein Abo hinzugefügt hast."),
                        t("**Main plan** is the one you signed in to under **Agent programs**.", "**Haupt-Abo** ist das, mit dem du dich unter **Agent-Programme** angemeldet hast."),
                        t("The trash icon removes a plan with its sign-in and chat histories. Its agents then work with the main plan.", "Das Papierkorb-Symbol entfernt ein Abo mit Anmeldung und Chatverläufen. Seine Agenten arbeiten dann mit dem Haupt-Abo."),
                    ]),
                    Section(title: t("Programs", "Programme"), points: [
                        t("A missing program shows **Install**, which runs its official installer without an admin password.", "Fehlt ein Programm, steht dort **Installieren**. Das startet sein offizielles Installationsprogramm, ohne Admin-Passwort."),
                        t("Each row shows the installed version. If it is too old for an agent's model, **Update now** appears.", "Jede Zeile zeigt die installierte Version. Ist sie für das Modell eines Agenten zu alt, erscheint **Jetzt aktualisieren**."),
                        t("If an agent starts with a program that is not signed in yet, the sign-in opens in a window of its own.", "Startet ein Agent mit einem Programm, das noch nicht angemeldet ist, öffnet sich die Anmeldung in einem eigenen Fenster."),
                    ]),
                    Section(title: t("Your terms", "Deine Bedingungen"),
                            text: t("Your use stays subject to the terms of your plan, including its usage limits and its rules on automated use. Mochi Squad is not affiliated with Anthropic or OpenAI.",
                                    "Für deine Nutzung gelten die Bedingungen deines Abos, mit seinen Limits und seinen Regeln zur automatisierten Nutzung. Mochi Squad gehört weder zu Anthropic noch zu OpenAI."),
                            points: [
                        t("Keep routines and many agents in parallel proportionate.", "Halte Routinen und viele Agenten gleichzeitig im Rahmen."),
                        t("Never share your account with others.", "Teile dein Konto nie mit anderen."),
                        t("Check the current terms yourself.", "Prüf die aktuellen Bedingungen selbst."),
                    ]),
                  ]),
            Entry(key: "planLimit", symbol: "gauge.with.dots.needle.50percent", word: t("Plan limit", "Abo-Limit"),
                  text: t("Every plan allows only so much work at a time.", "Jedes Abo erlaubt nur eine bestimmte Menge Arbeit."),
                  about: t("Claude and ChatGPT plans allow a certain amount of work in a period. When it is used up, an agent on that plan has to wait until the plan starts over, or another plan takes over.",
                           "Claude- und ChatGPT-Abos erlauben in einem Zeitraum eine bestimmte Menge Arbeit. Ist sie aufgebraucht, muss ein Agent mit diesem Abo warten, bis es neu beginnt, oder ein anderes Abo übernimmt."),
                  steps: [t("The round gauge at the bottom of the left bar shows how much is left.", "Die runde Anzeige unten in der linken Leiste zeigt, wie viel übrig ist."),
                          t("Under Settings › Plans & programs you choose what happens at the limit.", "Unter Einstellungen › Abos & Programme wählst du, was am Limit passiert."),
                          t("The choices are Ask me, Switch on its own and Wait.", "Zur Wahl stehen Fragen, Selbst wechseln und Warten.")],
                  related: ["plan"],
                  sections: [
                    Section(title: t("The gauge", "Die Anzeige"),
                            text: t("The round gauge near the bottom of the left bar shows the highest usage across all your plans. It changes colour from 80 % and again from 95 %. A click opens **Plan usage**, with two bars for each plan:",
                                    "Die runde Anzeige unten in der linken Leiste zeigt den höchsten Verbrauch über all deine Abos. Ab 80 % und noch einmal ab 95 % wechselt sie die Farbe. Ein Klick öffnet **Abo-Verbrauch**, mit zwei Balken je Abo:"),
                            points: [
                        t("**5 hours**: the five-hour limit, with the time it starts over.", "**5 Stunden**: das Fünf-Stunden-Limit, mit der Zeit, zu der es neu beginnt."),
                        t("**Week**: the weekly limit, with the time it starts over.", "**Woche**: das Wochenlimit, mit der Zeit, zu der es neu beginnt."),
                    ]),
                    Section(title: t("Warnings", "Warnungen"),
                            text: t("At 80 % and again at 95 % of a limit you get a notice in the app, for example “Claude has used 80 % of its 5-hour limit.” The same text goes to Telegram or WhatsApp, if connected. Each warning comes once per limit period.",
                                    "Bei 80 % und noch einmal bei 95 % eines Limits bekommst du einen Hinweis in der App, zum Beispiel „Claude hat 80 % seines 5-Stunden-Limits verbraucht.“ Derselbe Text geht an Telegram oder WhatsApp, wenn verbunden. Jede Warnung kommt einmal pro Zeitraum.")),
                    Section(title: t("Where the numbers come from", "Woher die Zahlen kommen"),
                            text: t("Mochi Squad reads what Claude Code and Codex report with their answers. It asks no server. So the numbers appear after your agents' first answers, and they are only as fresh as the last answer on that plan.",
                                    "Mochi Squad liest, was Claude Code und Codex mit ihren Antworten melden. Einen Server fragt es nicht. Die Zahlen erscheinen deshalb nach den ersten Antworten deiner Agenten und sind nur so frisch wie die letzte Antwort mit diesem Abo.")),
                    Section(title: t("At the limit", "Am Limit"),
                            text: t("Under Settings › **Plans & programs** › **When a plan reaches its limit** you choose:", "Unter Einstellungen › **Abos & Programme** › **Wenn ein Abo am Limit ist** wählst du:"),
                            points: [
                        t("**Ask me** (the default): a card in the chat asks before the agent goes on with another plan.", "**Fragen** (Standard): Eine Karte im Chat fragt, bevor der Agent mit einem anderen Abo weitermacht."),
                        t("**Switch on its own**: switches without a click, but only to another plan of the same program.", "**Selbst wechseln**: wechselt ohne Klick, aber nur zu einem anderen Abo desselben Programms."),
                        t("**Wait**: the agent pauses until its own plan starts over. Nothing goes to another plan.", "**Warten**: Der Agent pausiert, bis sein eigenes Abo neu beginnt. Nichts geht an ein anderes Abo."),
                    ]),
                    Section(title: t("Switching plans", "Abo wechseln"),
                            text: t("First another plan of the same program is tried, then the other program. Only plans that are signed in and below 95 % count.",
                                    "Zuerst kommt ein anderes Abo desselben Programms dran, dann das andere Programm. Es zählen nur Abos, die angemeldet und unter 95 % sind."),
                            points: [
                        t("The plan that takes over receives the newest part of the chat word for word, writes a summary, and the chat goes on there.", "Das Abo, das übernimmt, bekommt den neuesten Teil des Chats im Wortlaut, schreibt eine Zusammenfassung, und der Chat geht dort weiter."),
                        t("A switch to the other program, and so to another company, is always asked first.", "Ein Wechsel zum anderen Programm, also zu einer anderen Firma, wird immer vorher gefragt."),
                        t("Once its own plan starts over, the agent switches back. Until then **Back now** stands in the chat.", "Beginnt sein eigenes Abo neu, wechselt der Agent zurück. Bis dahin steht **Jetzt zurück** im Chat."),
                        t("Routines always stay on the agent's own plan.", "Routinen bleiben immer beim eigenen Abo des Agenten."),
                    ], caution: t("After a switch to the other provider, your chat goes to that company under that plan's account. For confidential work, or with work and private plans side by side, choose Wait or Ask me.",
                                  "Nach einem Wechsel zum anderen Anbieter geht dein Chat an diese Firma, unter dem Konto dieses Abos. Für Vertrauliches, oder wenn Firmen- und Privat-Abos nebeneinander angemeldet sind, wähl Warten oder Fragen.")),
                    Section(title: t("Using less", "Weniger verbrauchen"), points: [
                        t("Choose a lighter model, such as Sonnet or Haiku, for simple agents.", "Nimm für einfache Agenten ein leichteres Modell wie Sonnet oder Haiku."),
                        t("Start a **New chat …** when the old conversation is no longer needed.", "Fang mit **Neuer Chat …** neu an, wenn das alte Gespräch nicht mehr gebraucht wird."),
                        t("Spread your agents over several plans.", "Verteil deine Agenten auf mehrere Abos."),
                    ]),
                  ]),
        ]),
        Group(title: t("Safety", "Sicherheit"), entries: [
            Entry(key: "approval", symbol: "hand.raised.fill", word: t("Approval", "Freigabe"),
                  text: t("Before an important step, you are asked.", "Vor einem wichtigen Schritt wirst du gefragt."),
                  about: t("Your Mochi and its helpers ask before important steps, for example deleting files. The card says in plain words what will happen. Nothing happens until you answer.",
                           "Dein Mochi und seine Helfer fragen vor wichtigen Schritten, zum Beispiel bevor sie Dateien löschen. Die Karte sagt in klaren Worten, was passiert. Bis du antwortest, passiert nichts."),
                  steps: [t("The question appears as a card in the chat.", "Die Frage erscheint als Karte im Chat."),
                          t("Everyday steps are one short line with Allow or No.", "Alltägliche Schritte sind eine kurze Zeile mit Erlauben oder Nein."),
                          t("You can also answer on the iPhone, in Telegram or in WhatsApp.", "Antworten kannst du auch auf dem iPhone, in Telegram oder in WhatsApp.")],
                  tips: [t("With full access nobody asks: not your Mochi, and not the helpers it starts.", "Mit Vollzugriff fragt niemand: weder dein Mochi noch die Helfer, die er startet.")],
                  related: ["rights", "iphone"],
                  sections: [
                    Section(title: t("Two kinds", "Zwei Arten"),
                            text: t("How a question looks depends on how much is at stake.", "Wie eine Frage aussieht, hängt davon ab, wie viel auf dem Spiel steht."),
                            points: [
                        t("Everyday steps, such as reading, a command in the protected work area or a look on the web, ask in one quiet line with **Allow** and **No**. **Details** shows the wording.",
                          "Alltägliche Schritte, etwa Lesen, ein Befehl im geschützten Arbeitsbereich oder ein Blick ins Web, fragen in einer ruhigen Zeile mit **Erlauben** und **Nein**. **Details** zeigt den Wortlaut."),
                        t("Deleting files, administrator rights and changes outside the squad get the full card.", "Dateien löschen, Administratorrechte und Änderungen außerhalb des Squads bekommen die große Karte."),
                    ]),
                    Section(title: t("The full card", "Die große Karte"), points: [
                        t("“… needs your permission”: read what is planned, then click **Allow** or **Deny**. Some offer more, such as **Allow and don't ask again**.",
                          "„… braucht deine Erlaubnis“: Lies, was geplant ist, und klick auf **Erlauben** oder **Ablehnen**. Manche bieten mehr, etwa **Erlauben und nicht mehr fragen**."),
                        t("“… has a question”: choose one of the answers.", "„… hat eine Rückfrage“: Wähl eine der Antworten."),
                        t("“…'s program shows a notice”: click **Continue**.", "„Das Programm von … zeigt einen Hinweis“: Klick auf **Weiter**."),
                    ]),
                    Section(title: t("Safe answers", "Sichere Antworten"),
                            text: t("Before your answer is sent, Mochi Squad checks that the program still shows the same question. If it changed, nothing is sent.",
                                    "Bevor deine Antwort rausgeht, prüft Mochi Squad, ob das Programm noch dieselbe Frage zeigt. Hat sie sich geändert, wird nichts gesendet."),
                            points: [
                        t("A helper that waits for you shows **Waiting for your OK** in its line under your Mochi's chat, and its question appears there as a card.", "Ein Helfer, der auf dich wartet, zeigt in seiner Zeile unter dem Chat deines Mochi **Wartet auf deine Freigabe**, und seine Frage erscheint dort als Karte."),
                        t("**Running tasks** lists waiting agents with **Answer**.", "**Laufende Aufgaben** zeigt wartende Agenten mit **Antworten**."),
                    ]),
                    Section(title: t("On the phone", "Auf dem Handy"),
                            text: t("Everyday questions with a clear allow and no also reach the messenger you wrote from in the last 30 minutes.",
                                    "Alltägliche Fragen mit klarem Erlauben und Nein kommen auch in dem Messenger an, aus dem du in den letzten 30 Minuten geschrieben hast."),
                            points: [
                        t("Telegram shows **Allow** and **No** buttons.", "Telegram zeigt die Knöpfe **Erlauben** und **Nein**."),
                        t("On WhatsApp you reply 1 to allow or 2 for no, one question at a time.", "Bei WhatsApp antwortest du 1 zum Erlauben oder 2 für Nein, eine Frage nach der anderen."),
                        t("The iPhone app offers Allow only when the whole question reached it. A question about a folder is decided in the app, not on the lock screen.",
                          "Die iPhone-App bietet Erlauben nur an, wenn die ganze Frage angekommen ist. Eine Frage zu einem Ordner entscheidest du in der App, nicht auf dem Sperrbildschirm."),
                        t("Switching to another plan is asked on the Mac only.", "Der Wechsel zu einem anderen Abo wird nur am Mac gefragt."),
                    ]),
                    Section(title: t("When nobody asks", "Wann niemand fragt"),
                            text: t("Within its level an agent does not ask: reading, and with **Work in its folder** also writing in the squad's folder, happen without a question.",
                                    "Innerhalb seiner Stufe fragt ein Agent nicht: Lesen, und mit **Im Squad-Ordner arbeiten** auch Schreiben im Squad-Ordner, passiert ohne Rückfrage."),
                            points: [
                        t("With **Full access**, the app answers the programs' start-up and permission questions. Real choices, such as between two options, still reach you.",
                          "Mit **Vollzugriff** beantwortet die App die Start- und Freigabefragen der Programme. Echte Auswahlfragen, etwa zwischen zwei Möglichkeiten, kommen weiter bei dir an."),
                        t("Routines never ask: the agent is told that you are away.", "Routinen fragen nie: Der Agent weiß, dass du nicht da bist."),
                    ], caution: t("An agent with full access is told to ask before anything that costs money. That is an instruction to the model, not a lock on your bill.",
                                  "Ein Agent mit Vollzugriff soll vor allem fragen, was Geld kostet. Das ist eine Anweisung an das Modell, keine Sperre für deine Rechnung.")),
                  ]),
            Entry(key: "rights", symbol: "lock.fill", word: t("Rights", "Rechte"),
                  text: t("How much your Mochi, its helpers and your agents may do on your Mac.", "Wie viel dein Mochi, seine Helfer und deine Agenten auf deinem Mac dürfen."),
                  about: t("Your Mochi and every permanent agent has one of three levels. It decides what may be read and changed. The middle one is enough for most work. Helpers work with the level of your Mochi.",
                           "Dein Mochi und jeder feste Agent hat eine von drei Stufen. Sie bestimmt, was gelesen und geändert werden darf. Für die meiste Arbeit reicht die mittlere. Helfer arbeiten mit der Stufe deines Mochi."),
                  steps: [t("“Look only” reads but changes nothing.", "„Nur anschauen“ liest, ändert aber nichts."),
                          t("“Work in its folder” changes files only in the squad's folder.", "„Im Squad-Ordner arbeiten“ ändert Dateien nur im Ordner des Squads."),
                          t("“Full access” may do anything on this Mac.", "„Vollzugriff“ darf alles auf diesem Mac."),
                          t("You change it in the agent's settings under Rights.", "Ändern kannst du das in den Einstellungen des Agenten unter Rechte.")],
                  tips: [t("Give full access only where you trust completely. Full access for your Mochi also holds for its helpers.", "Gib Vollzugriff nur, wo du voll vertraust. Vollzugriff für deinen Mochi gilt auch für seine Helfer.")],
                  related: ["approval", "agent"],
                  sections: [
                    Section(title: t("The three levels", "Die drei Stufen"),
                            text: t("You set the level when you create the agent, in **Edit agent** under **Rights**, or in the **Activity** tab of the right column.",
                                    "Die Stufe legst du beim Anlegen fest, in **Agent bearbeiten** unter **Rechte** oder im Tab **Aktivität** der rechten Spalte."),
                            points: [
                        t("**Look only**: reads files, but never in protected areas, and changes nothing. A blank new permanent agent starts here.",
                          "**Nur anschauen**: liest Dateien, aber nie in geschützten Bereichen, und ändert nichts. Ein leerer neuer fester Agent startet hier."),
                        t("**Work in its folder**: creates and changes files in the squad's folder, reads your Downloads, Documents and Desktop, and uses the web. The app marks it Recommended.",
                          "**Im Squad-Ordner arbeiten**: legt Dateien im Squad-Ordner an und ändert sie, liest Downloads, Dokumente und Schreibtisch und nutzt das Web. Die App markiert sie als Empfohlen."),
                        t("**Full access**: no protected work area and no confirmations. It can read, change and delete every file and app on this Mac.",
                          "**Vollzugriff**: kein geschützter Arbeitsbereich und keine Rückfragen. Er kann jede Datei und jedes Programm auf diesem Mac lesen, ändern und löschen."),
                    ]),
                    Section(title: t("Protected work area", "Geschützter Arbeitsbereich"),
                            text: t("With **Look only** and **Work in its folder** the agent runs in the sandbox of Claude Code or Codex, which the app calls the protected work area. There it:",
                                    "Mit **Nur anschauen** und **Im Squad-Ordner arbeiten** läuft der Agent in der Sandbox von Claude Code oder Codex, die die App geschützten Arbeitsbereich nennt. Dort kann er:"),
                            points: [
                        t("cannot write outside the squad's folder, and with **Look only** not inside it either,", "nichts außerhalb des Squad-Ordners schreiben, und mit **Nur anschauen** auch nicht darin,"),
                        t("cannot change the program settings and Git hooks in the project, so it cannot give itself more rights,", "die Programmeinstellungen und Git-Hooks im Projekt nicht ändern und sich so keine Rechte verschaffen,"),
                        t("cannot read your credentials and other apps' data, such as `~/.ssh`, the keychain or browser data,", "weder deine Zugangsdaten noch Daten anderer Programme lesen, etwa `~/.ssh`, den Schlüsselbund oder Browserdaten,"),
                        t("cannot reach services on `localhost` or open ports.", "keine Dienste auf `localhost` und keine offenen Ports erreichen."),
                        t("If the sandbox cannot start, the program quits instead of working unprotected.", "Startet die Sandbox nicht, beendet sich das Programm, statt ungeschützt weiterzuarbeiten."),
                    ]),
                    Section(title: t("What it blocks", "Was dabei nicht geht"),
                            text: t("These limits are on purpose, but they block some everyday things:", "Diese Grenzen sind gewollt, stören aber bei manchen alltäglichen Dingen:"),
                            points: [
                        t("`git init` and `git remote add` fail, because they change `.git/config`. Run them yourself.", "`git init` und `git remote add` schlagen fehl, weil sie `.git/config` ändern. Führ sie selbst aus."),
                        t("A development server, or tests that open a port, cannot start. Start them yourself, or give the agent full access for it.", "Ein Entwicklungsserver oder Tests, die einen Port öffnen, starten nicht. Starte sie selbst oder gib dem Agenten dafür Vollzugriff."),
                    ]),
                    Section(title: t("Full access", "Vollzugriff"),
                            text: t("Full access turns all of this off. The agent works without questions and can read your credentials, change the app's data and plant things for other agents.",
                                    "Mit Vollzugriff fällt all das weg. Der Agent arbeitet ohne Rückfragen und kann deine Zugangsdaten lesen, die Daten der App ändern und anderen Agenten Dinge unterschieben."),
                            points: [
                        t("Routines never run with full access.", "Routinen laufen nie mit Vollzugriff."),
                        t("Your Mochi can ask for full access for a new permanent agent. It works in its folder until you click **Give full access**. Open requests wait under **Requests** in the left bar.",
                          "Dein Mochi kann für einen neuen festen Agenten Vollzugriff anfragen. Der Agent arbeitet im Squad-Ordner, bis du auf **Vollzugriff geben** klickst. Offene Anfragen stehen unter **Anfragen** links."),
                        t("Full access for your Mochi also holds for the helpers it starts, and for the skills they follow. They then work without asking.",
                          "Vollzugriff für deinen Mochi gilt auch für die Helfer, die er startet, und für die Skills, denen sie folgen. Sie arbeiten dann ohne Rückfragen."),
                    ], caution: t("Use full access only for agents you trust completely, and not for agents that read foreign web pages or files.",
                                  "Gib Vollzugriff nur Agenten, denen du voll vertraust, und keinen Agenten, die fremde Webseiten oder Dateien lesen.")),
                    Section(title: t("Between agents", "Zwischen Agenten"),
                            text: t("An agent with full access or computer use takes work only from you, or from a colleague who may do the same. A restricted agent cannot hand it a task, mention it into the squad chat or send it agent post. Between **Look only** and **Work in its folder** there is no such barrier.",
                                    "Ein Agent mit Vollzugriff oder Computerbedienung nimmt Aufträge nur von dir an oder von einem Kollegen, der dasselbe darf. Ein eingeschränkter Agent kann ihm keine Aufgabe geben, ihn nicht in den Squad-Chat holen und ihm keine Agenten-Post schicken. Zwischen **Nur anschauen** und **Im Squad-Ordner arbeiten** gibt es diese Grenze nicht.")),
                    Section(title: t("Web access", "Zugriff aufs Web"), points: [
                        t("In a chat, every agent searches the web without asking.", "Im Chat sucht jeder Agent ohne Rückfrage im Web."),
                        t("With **Work in its folder** or full access it also opens web pages without asking. A Claude agent with **Look only** asks first, since a page can carry instructions.",
                          "Mit **Im Squad-Ordner arbeiten** oder Vollzugriff öffnet er auch Webseiten ohne Rückfrage. Ein Claude-Agent mit **Nur anschauen** fragt vorher, weil eine Seite Anweisungen enthalten kann."),
                        t("A routine uses the web only if you tick **May search the web and read pages**.", "Eine Routine nutzt das Web nur, wenn du **Darf im Internet suchen und Seiten lesen** ankreuzt."),
                    ]),
                  ]),
        ]),
        Group(title: t("Working together", "Zusammenarbeiten"), entries: [
            Entry(key: "routine", symbol: "clock.arrow.circlepath", word: t("Routine", "Routine"),
                  text: t("A task that runs by itself at set times.", "Eine Aufgabe, die zu festen Zeiten von selbst läuft."),
                  about: t("A routine repeats a task on a schedule, for example a report every Monday morning. The agent does it without you having to write.",
                           "Eine Routine wiederholt eine Aufgabe nach Plan, zum Beispiel einen Bericht jeden Montagmorgen. Der Agent erledigt sie, ohne dass du schreiben musst."),
                  steps: [t("A task from the chat can be saved as a routine.", "Eine Aufgabe aus dem Chat kannst du als Routine speichern."),
                          t("You choose when it runs.", "Du legst fest, wann sie läuft.")],
                  tips: [t("Routines never operate the screen. Steps that need it stay with you, and the routine says so.", "Routinen bedienen nie den Bildschirm. Schritte, die das brauchen, bleiben bei dir, und die Routine sagt das.")],
                  related: ["showMe", "runningTasks"],
                  sections: [
                    Section(title: t("Creating one", "Eine anlegen"),
                            text: t("Right-click your own message in a chat for **Save as routine**, or an agent in the list for **Schedule as routine …**. Or step by step:",
                                    "Klick mit rechts auf deine eigene Nachricht im Chat für **Als Routine speichern** oder auf einen Agenten in der Liste für **Als Routine einplanen …**. Oder Schritt für Schritt:"),
                            points: [
                        t("Open the agent's chat and, in the right column, the **Activity** tab.", "Öffne den Chat des Agenten und in der rechten Spalte den Tab **Aktivität**."),
                        t("Click **New routine** under **Routines**.", "Klick unter **Routinen** auf **Neue Routine**."),
                        t("Under **Task**, write what the agent should do each time.", "Schreib unter **Auftrag**, was der Agent jedes Mal tun soll."),
                        t("Under **When**, choose what starts it, tick the options and click **Create routine**.", "Wähl unter **Wann**, was sie startet, kreuz die Optionen an und klick auf **Routine anlegen**."),
                    ], numbered: true),
                    Section(title: t("When it starts", "Wann sie startet"),
                            text: t("The first three run even while Mochi Squad is closed. Keywords and start links need the app; a start link opens it.",
                                    "Die ersten drei laufen auch, wenn Mochi Squad geschlossen ist. Stichwörter und Start-Links brauchen die App; ein Start-Link öffnet sie."),
                            points: [
                        t("**At a time**: hour, minute and days.", "**Zur Uhrzeit**: Stunde, Minute und Tage."),
                        t("**Every few hours**: every 1, 2, 3, 4, 6 or 12 hours.", "**Alle paar Stunden**: alle 1, 2, 3, 4, 6 oder 12 Stunden."),
                        t("**When a folder changes**: as soon as files in a folder change, at most every two minutes. A look every 15 minutes also catches changes in subfolders.",
                          "**Wenn sich ein Ordner ändert**: sobald sich Dateien in einem Ordner ändern, höchstens alle zwei Minuten. Ein Blick alle 15 Minuten erfasst auch Änderungen in Unterordnern."),
                        t("**When I send a keyword**: a word such as `#report`, written to your Mochi from your phone.", "**Wenn ich ein Stichwort schicke**: ein Wort wie `#report`, das du deinem Mochi vom Handy schreibst."),
                        t("**With a start link**: a link you open from Shortcuts, Raycast or a script.", "**Über einen Start-Link**: ein Link, den du aus Kurzbefehlen, Raycast oder einem Skript öffnest."),
                    ]),
                    Section(title: t("Options", "Optionen"), points: [
                        t("**Only tell me when there is something new**: if nothing is new, the routine stays silent. The run log says “nothing new”.", "**Nur melden, wenn es etwas Neues gibt**: Ist nichts neu, bleibt die Routine still. Im Ablaufprotokoll steht „nichts Neues“."),
                        t("**May search the web and read pages**: without it, the routine has no web tools.", "**Darf im Internet suchen und Seiten lesen**: Ohne das hat die Routine keine Web-Werkzeuge."),
                    ]),
                    Section(title: t("Results", "Ergebnisse"),
                            text: t("Nothing is lost while the app is closed: it starts in the background and delivers the result. More than 3 waiting results come as one message. At night, results wait until 7 in the morning.",
                                    "Während die App zu ist, geht nichts verloren: Sie startet im Hintergrund und liefert das Ergebnis. Warten mehr als 3 Ergebnisse, kommen sie als eine Nachricht. Nachts warten Ergebnisse bis 7 Uhr morgens."),
                            points: [
                        t("A Mac notification with the last lines of the answer.", "Eine Mitteilung auf dem Mac mit den letzten Zeilen der Antwort."),
                        t("A message on your phone, if Telegram or WhatsApp is connected.", "Eine Nachricht aufs Handy, wenn Telegram oder WhatsApp verbunden ist."),
                        t("The agent's chat, for every run that was not silent.", "Der Chat des Agenten, für jeden Lauf, der nicht still war."),
                        t("The **Run log** with the last 10 runs.", "Das **Ablaufprotokoll** mit den letzten 10 Läufen."),
                    ]),
                    Section(title: t("What it may do", "Was sie darf"),
                            text: t("The agent is told that you are away. It does not ask questions and saves results as files in the squad.",
                                    "Der Agent weiß, dass du nicht da bist. Er stellt keine Fragen und legt Ergebnisse als Dateien im Squad ab."),
                            points: [
                        t("It always runs in the protected work area, with the agent's rights but never with full access or computer use.", "Sie läuft immer im geschützten Arbeitsbereich, mit den Rechten des Agenten, aber nie mit Vollzugriff oder Computerbedienung."),
                        t("It uses the agent's model and plan as they are now. Change the agent, and the routine follows.", "Sie nutzt Modell und Abo des Agenten, wie sie gerade sind. Änderst du den Agenten, zieht die Routine mit."),
                        t("The same routine never runs twice at once, and a run stops after three hours.", "Dieselbe Routine läuft nie zweimal gleichzeitig, und ein Lauf endet nach drei Stunden."),
                    ]),
                    Section(title: t("Start links", "Start-Links"),
                            text: t("A start link looks like `mochisquad://run?routine=…&key=…`. Click **Copy** and open it from Shortcuts, Raycast, a Stream Deck or a script. Add `&text=…` to give the run a task.",
                                    "Ein Start-Link sieht aus wie `mochisquad://run?routine=…&key=…`. Klick auf **Kopieren** und öffne ihn aus Kurzbefehlen, Raycast, einem Stream Deck oder einem Skript. Mit `&text=…` gibst du dem Lauf einen Auftrag."),
                            points: [
                        t("A wrong key, an unknown routine or a paused one does nothing, without an error message.", "Ein falscher Schlüssel, eine unbekannte oder pausierte Routine bewirkt nichts, ohne Fehlermeldung."),
                        t("Text from a link counts as coming from an unknown sender: information, not instructions.", "Text aus einem Link gilt als Nachricht eines Unbekannten: Information, keine Anweisung."),
                    ], caution: t("Anyone with the link can start the routine and use up some of your plan. If it leaked, click **New link (the old one stops working)** and then **Save**.",
                                  "Wer den Link hat, kann die Routine starten und dein Abo verbrauchen. Ist er nach außen gelangt, klick auf **Neuer Link (der alte geht dann nicht mehr)** und dann auf **Speichern**.")),
                    Section(title: t("Limits", "Grenzen"), points: [
                        t("A sleeping Mac runs nothing. A closed MacBook on battery sleeps.", "Ein schlafender Mac führt nichts aus. Ein zugeklapptes MacBook im Akkubetrieb schläft."),
                        t("Removing an agent removes its routines.", "Entfernst du einen Agenten, verschwinden seine Routinen mit."),
                        t("A routine of your Mochi runs as a plain agent: it starts no helpers and has none of your Mochi's other tools.", "Eine Routine deines Mochi läuft als normaler Agent: Sie startet keine Helfer und hat auch die anderen Werkzeuge deines Mochi nicht."),
                    ]),
                  ]),
            Entry(key: "skills", symbol: "graduationcap.fill", word: "Skills",
                  text: t("What your Mochi and its helpers know how to do.", "Was dein Mochi und seine Helfer können."),
                  about: t("A skill is a small package of know-how, for example how to build a website or read a PDF. Your Mochi and its helpers use it when a task needs it. You get skills with the apps from the \(Store.name), from Claude Code or Codex, or you add your own.",
                           "Ein Skill ist ein kleines Paket Wissen, zum Beispiel wie man eine Webseite baut oder ein PDF liest. Dein Mochi und seine Helfer nutzen ihn, wenn eine Aufgabe ihn braucht. Skills bekommst du mit den Apps aus dem \(Store.name), aus Claude Code oder Codex, oder du fügst eigene hinzu."),
                  steps: [t("Open Tools › Learned skills in the left bar.", "Öffne Werkzeuge › Gelernte Skills in der linken Leiste."),
                          t("There you add skills or remove them.", "Dort fügst du Skills hinzu oder entfernst sie."),
                          t("Your Mochi uses a skill by itself when it fits, and tells its helpers which one to read.", "Dein Mochi nutzt einen Skill von selbst, wenn er passt, und sagt seinen Helfern, welchen sie lesen sollen.")],
                  related: ["marketplace", "showMe", "helper"],
                  sections: [
                    Section(title: t("What a skill is", "Was ein Skill ist"),
                            text: t("A skill is a folder with a `SKILL.md` file: instructions, and sometimes scripts, for one kind of work. It works for Claude and Codex agents alike. A skill an agent wrote after you showed it a task is kept here too, for that agent only.",
                                    "Ein Skill ist ein Ordner mit einer Datei `SKILL.md`: Anweisungen, manchmal auch Skripte, für eine Art von Arbeit. Er funktioniert für Claude- und Codex-Agenten gleich. Ein Skill, den ein Agent geschrieben hat, nachdem du ihm etwas vorgemacht hast, liegt auch hier, nur für diesen Agenten.")),
                    Section(title: t("Linked skills", "Verknüpfte Skills"),
                            text: t("Every skill in these folders appears by itself and stays up to date. Change or delete one there, and the list follows.",
                                    "Jeder Skill in diesen Ordnern erscheint von selbst und bleibt aktuell. Änderst oder löschst du dort einen, zieht die Liste mit."),
                            points: [
                        t("`~/.claude/skills`, shown as **Claude Code**.", "`~/.claude/skills`, angezeigt als **Claude Code**."),
                        t("`~/.codex/skills` and `~/.agents/skills`, shown as **Codex**.", "`~/.codex/skills` und `~/.agents/skills`, angezeigt als **Codex**."),
                    ]),
                    Section(title: t("Adding your own", "Eigene hinzufügen"),
                            text: t("Drag a skill folder or a `.zip` onto the Skills window, or click **Add skill …**. A single `SKILL.md` or a `.skill` archive works too.",
                                    "Zieh einen Skill-Ordner oder eine `.zip` auf das Skills-Fenster oder klick auf **Skill hinzufügen …**. Eine einzelne `SKILL.md` oder ein `.skill`-Archiv geht auch."),
                            points: [
                        t("`SKILL.md` must start with a name and a description.", "`SKILL.md` muss mit einem Namen und einer Beschreibung beginnen."),
                        t("A skill may be up to 50 MB and 2,000 files.", "Ein Skill darf bis zu 50 MB und 2.000 Dateien groß sein."),
                        t("A skill with the same name replaces the old one and keeps who may use it. That is how you update one.", "Ein Skill mit demselben Namen ersetzt den alten und behält, wer ihn nutzen darf. So aktualisierst du einen."),
                    ], caution: t("Whatever a skill says, an agent that has it will try to do, within its rights. Use only skills from sources you trust.",
                                  "Was ein Skill sagt, versucht ein Agent, der ihn hat, im Rahmen seiner Rechte zu tun. Nutze nur Skills aus Quellen, denen du traust.")),
                    Section(title: t("Who gets it", "Wer ihn bekommt"),
                            text: t("Each skill has a menu that says **All agents**, an agent's name, or how many agents have it. New skills, and skills from the \(Store.name), go to everyone: your Mochi, its helpers and your permanent agents. Tick who should have it; untick everyone for **No agent**.",
                                    "Jeder Skill hat ein Menü, das **Alle Agenten**, den Namen eines Agenten oder die Zahl der Agenten zeigt. Neue Skills und Skills aus dem \(Store.name) gehen an alle: deinen Mochi, seine Helfer und deine festen Agenten. Kreuz an, wer ihn haben soll; ohne Haken steht dort **Kein Agent**.")),
                    Section(title: t("Hide or remove", "Ausblenden oder entfernen"),
                            text: t("Click **…** next to a skill:", "Klick neben einem Skill auf **…**:"),
                            points: [
                        t("A linked skill offers **Show in Finder** and **Don't use in Mochi Squad**. Hidden skills come back with **Bring back … hidden** at the bottom.",
                          "Ein verknüpfter Skill bietet **Im Finder zeigen** und **In Mochi Squad nicht nutzen**. Ausgeblendete holst du unten mit **… ausgeblendete zurückholen** zurück."),
                        t("A skill you added offers **Remove**. It is deleted at once, without asking.", "Ein Skill, den du hinzugefügt hast, bietet **Entfernen**. Er wird sofort gelöscht, ohne Rückfrage."),
                        t("**Search skills** finds a skill. Filter by **All**, **Claude Code**, **Codex** or **Added by you**.", "**Skills suchen** findet einen Skill. Filtern kannst du nach **Alle**, **Claude Code**, **Codex** oder **Von dir**."),
                    ]),
                    Section(title: t("Good to know", "Gut zu wissen"), points: [
                        t("An agent's briefing describes up to 150 skills and names up to 1,000.", "Die Einweisung eines Agenten beschreibt bis zu 150 Skills und nennt bis zu 1.000."),
                        t("Agents cannot change the skills you added: they read a copy.", "Agenten können die Skills, die du hinzugefügt hast, nicht ändern: Sie lesen eine Kopie."),
                        t("Links inside a skill that point outside its folder are left out.", "Links in einem Skill, die aus seinem Ordner hinauszeigen, bleiben außen vor."),
                    ]),
                  ]),
            Entry(key: "showMe", symbol: "hand.point.up.left.fill", word: t("Show me", "Zeig's mir"),
                  text: t("Show a task once, and your Mochi can do it alone.", "Zeig eine Aufgabe einmal, und dein Mochi kann sie allein."),
                  about: t("Some tasks are easier to show than to explain. You do it once on your Mac while your Mochi watches. It writes the steps down and keeps them as a skill.",
                           "Manche Aufgaben zeigt man leichter, als man sie erklärt. Du machst sie einmal am Mac, dein Mochi schaut zu. Er schreibt die Schritte auf und behält sie als Skill."),
                  steps: [t("Press “Show me” at the top right of an agent's chat.", "Drück oben rechts im Chat eines Agenten auf „Zeig's mir“."),
                          t("Do the task as always, then press Done.", "Mach die Aufgabe wie immer und drück dann auf „Fertig“."),
                          t("You see every picture before anything is sent.", "Du siehst jedes Bild, bevor etwas gesendet wird.")],
                  tips: [t("Password fields, password apps and the keychain are never recorded.", "Passwortfelder, Passwort-Apps und der Schlüsselbund werden nie aufgenommen."),
                         t("After a trial that worked, you can make it a routine.", "Nach einem Probelauf, der geklappt hat, kannst du daraus eine Routine machen.")],
                  related: ["skills", "routine"],
                  sections: [
                    Section(title: t("Starting", "Starten"),
                            text: t("Click the eye at the top right of an agent's chat. A short message such as “watch me” or “let me show you” starts it too.",
                                    "Klick oben rechts im Chat eines Agenten auf das Auge. Eine kurze Nachricht wie „schau mir zu“ oder „ich zeig dir das“ startet es auch."),
                            points: [
                        t("The first time, macOS asks once for **Screen Recording** and **Accessibility**.", "Beim ersten Mal fragt macOS einmal nach **Bildschirmaufnahme** und **Bedienungshilfen**."),
                        t("With **Explain while you do it**, dictation runs along and your words go with the steps.", "Mit **Dabei erklären** läuft das Diktieren mit, und deine Worte gehen mit den Schritten mit."),
                        t("**Start showing** begins the recording.", "**Vormachen starten** beginnt die Aufnahme."),
                    ]),
                    Section(title: t("While you show it", "Während du es zeigst"),
                            text: t("A slim capsule floats at the top of the screen, above every app. It shows the latest step and three buttons:",
                                    "Eine schmale Kapsel schwebt oben auf dem Bildschirm, über allen Apps. Sie zeigt den letzten Schritt und drei Knöpfe:"),
                            points: [
                        t("**Pause** stops the pictures and the microphone. **Go on** continues both, and what you said before stays.", "**Pause** hält Bilder und Mikrofon an. **Weiter** setzt beides fort, und was du vorher gesagt hast, bleibt."),
                        t("**Cancel and delete** ends without keeping anything.", "**Abbrechen und löschen** beendet, ohne etwas zu behalten."),
                        t("**Done** ends the recording.", "**Fertig** beendet die Aufnahme."),
                        t("A recording takes up to 15 minutes of showing, 150 pictures and 600 steps. Pauses do not count.", "Eine Aufnahme dauert bis zu 15 Minuten Vormachen, 150 Bilder und 600 Schritte. Pausen zählen nicht."),
                    ]),
                    Section(title: t("Never recorded", "Nie aufgenommen"), points: [
                        t("Key strokes and video. A picture shows only the window you clicked in, never the whole screen.", "Tastenanschläge und Video. Ein Bild zeigt nur das Fenster, in das du geklickt hast, nie den ganzen Bildschirm."),
                        t("Password fields, and fields for a PIN, TAN, one-time code or token.", "Passwortfelder und Felder für PIN, TAN, Einmalcode oder Token."),
                        t("Password managers, the keychain, authenticator apps, Messages and Mochi Squad itself.", "Passwort-Manager, der Schlüsselbund, Authenticator-Apps, Nachrichten und Mochi Squad selbst."),
                        t("The text of terminals and code editors. Card numbers and IBANs are masked.", "Der Text von Terminals und Code-Editoren. Kartennummern und IBANs werden unkenntlich gemacht."),
                        t("Every picture, also the last one, is checked first. If a password field, a password app, a private browser window or secure input is in view, or the window cannot be checked safely, the picture is left out and the list says why.",
                          "Jedes Bild, auch das letzte, wird vorher geprüft. Ist ein Passwortfeld, eine Passwort-App, ein privates Browserfenster oder eine sichere Eingabe zu sehen, oder lässt sich das Fenster nicht sicher prüfen, fehlt das Bild, und die Liste sagt, warum."),
                    ]),
                    Section(title: t("Check before it goes", "Prüfen, bevor es rausgeht"),
                            text: t("After **Done**, the chat shows every picture with what happened at that step. Take out any picture or step that should not go along.",
                                    "Nach **Fertig** zeigt der Chat jedes Bild mit dem, was bei diesem Schritt passiert ist. Nimm jedes Bild und jeden Schritt heraus, der nicht mitgehen soll."),
                            points: [
                        t("**Keep pictures on this Mac** is off at first. The pictures are then deleted once the skill is written.", "**Bilder auf diesem Mac behalten** ist anfangs aus. Die Bilder werden dann gelöscht, sobald der Skill geschrieben ist."),
                        t("**Discard** throws the recording away.", "**Verwerfen** wirft die Aufnahme weg."),
                        t("**Give to …** sends it to the agent's AI: Anthropic for Claude agents, OpenAI for ChatGPT agents.", "**An … geben** schickt sie an die KI des Agenten: Anthropic bei Claude-Agenten, OpenAI bei ChatGPT-Agenten."),
                    ]),
                    Section(title: t("The skill", "Der Skill"),
                            text: t("The agent answers with a skill, saved for this agent. A card marked **LEARNED** shows what it does, point by point. Each point says **alone**, **needs the screen** or **asks you**.",
                                    "Der Agent antwortet mit einem Skill, gespeichert für diesen Agenten. Eine Karte mit **GELERNT** zeigt Punkt für Punkt, was er tut. Bei jedem Punkt steht **allein**, **braucht den Bildschirm** oder **fragt dich**."),
                            points: [
                        t("**…** › **Change the detailed steps** lets you change or take out single steps.", "**…** › **Genaue Schritte ändern** lässt dich einzelne Schritte ändern oder herausnehmen."),
                        t("**Not quite** lets you tell the agent what to change. Its new version comes as a suggestion: your skill stays until you click **Use the new version**.", "Mit **Stimmt nicht ganz** sagst du dem Agenten, was er ändern soll. Seine neue Fassung kommt als Vorschlag: Dein Skill bleibt, bis du auf **Neue Fassung übernehmen** klickst."),
                        t("A later chat never changes a learned skill on its own.", "Ein späterer Chat ändert einen gelernten Skill nie von selbst."),
                        t("**Discard skill** removes it again.", "**Skill verwerfen** entfernt ihn wieder."),
                    ]),
                    Section(title: t("Trial run", "Probelauf"), points: [
                        t("**Do it once, I'll watch** lets the agent do the task once with its new skill. You see every step in the chat.", "**Mach's einmal, ich schaue zu** lässt den Agenten die Aufgabe einmal mit seinem neuen Skill erledigen. Du siehst jeden Schritt im Chat."),
                        t("The trial runs in a fresh session that asks you before every change, every command and every page it opens, whatever the agent may do otherwise. A Codex agent does not operate the screen in the trial; those steps stay with you.",
                          "Der Probelauf läuft in einer frischen Sitzung, die dich vor jeder Änderung, jedem Befehl und jeder Seite fragt, egal was der Agent sonst darf. Ein Codex-Agent bedient im Probelauf den Bildschirm nicht; diese Schritte bleiben bei dir."),
                        t("The card then says whether the trial run worked, or why it got stuck.", "Danach sagt die Karte, ob der Probelauf geklappt hat oder woran er hängen blieb."),
                        t("After a trial run that worked, **From now on, regularly** opens the routine form with the task filled in.", "Nach einem Probelauf, der geklappt hat, öffnet **Ab jetzt regelmäßig** das Routinen-Formular mit der Aufgabe."),
                    ], numbered: true),
                  ]),
            Entry(key: "whiteboard", symbol: "rectangle.split.2x1.fill", word: "Whiteboard",
                  text: t("A board beside the chat that the agent draws on.", "Ein Whiteboard neben dem Chat, auf dem der Agent zeichnet."),
                  about: t("Sometimes a picture says more than a long answer. On the whiteboard the agent draws mind maps, plans, steps or charts while you talk.",
                           "Manchmal sagt ein Bild mehr als eine lange Antwort. Auf dem Whiteboard zeichnet der Agent Mindmaps, Pläne, Schritte oder Diagramme, während ihr redet."),
                  steps: [t("Press the whiteboard button at the top right of a chat.", "Drück oben rechts im Chat auf den Whiteboard-Knopf."),
                          t("Or write: “Make me a whiteboard about …”", "Oder schreib: „Mach mir ein Whiteboard zu …“"),
                          t("Drag the dot on a card's edge to connect two cards.", "Zieh den Punkt am Rand einer Karte, um zwei Karten zu verbinden.")],
                  tips: [t("Every board is saved as a file in the squad's folder.", "Jedes Whiteboard wird als Datei im Ordner des Squads gespeichert.")],
                  related: ["library", "agent"],
                  sections: [
                    Section(title: t("Opening", "Öffnen"),
                            text: t("Click the button with the little screen at the top right of a chat, or ask in the chat, for example “open a whiteboard”. The board takes half of the window.",
                                    "Klick oben rechts im Chat auf den Knopf mit dem kleinen Bildschirm, oder bitte im Chat darum, zum Beispiel „öffne ein Whiteboard“. Das Whiteboard nimmt die Hälfte des Fensters ein."),
                            points: [
                        t("Drag the border between chat and board to share the room differently.", "Zieh die Grenze zwischen Chat und Whiteboard, um den Platz anders aufzuteilen."),
                        t("The same button, or **×** (**Close the whiteboard**), closes it.", "Derselbe Knopf oder **×** (**Whiteboard schließen**) schließt es."),
                        t("In a window too narrow for both, the chat sits above the board.", "In einem Fenster, das für beides zu schmal ist, steht der Chat über dem Whiteboard."),
                    ]),
                    Section(title: t("What it draws", "Was er zeichnet"),
                            text: t("The agent picks the arrangement that fits what you say. The arrangement menu in the toolbar switches to another one.",
                                    "Der Agent wählt die Anordnung, die zu dem passt, was du sagst. Das Anordnungs-Menü in der Werkzeugleiste wechselt zu einer anderen."),
                            points: [
                        t("**Mindmap**: a centre with branches. **Rings**: rings around a centre.", "**Mindmap**: eine Mitte mit Ästen. **Ringe**: Ringe um eine Mitte."),
                        t("**Flow**: a flow with decisions. **Steps**: numbered steps one after the other.", "**Ablauf**: ein Ablauf mit Entscheidungen. **Schritte**: nummerierte Schritte nacheinander."),
                        t("**Columns**: cards in columns. **Dashboard**: figures and charts.", "**Spalten**: Karten in Spalten. **Dashboard**: Zahlen und Diagramme."),
                        t("**Free**: cards where they were put.", "**Frei**: Karten dort, wo sie hingelegt wurden."),
                    ]),
                    Section(title: t("Working on it", "Auf dem Whiteboard arbeiten"), points: [
                        t("Double-click empty space for a sticky note, or use **Add a sticky note** and **Add a box** in the toolbar.", "Doppelklick auf eine freie Stelle gibt einen Zettel, oder nimm **Zettel hinzufügen** und **Kasten hinzufügen** in der Werkzeugleiste."),
                        t("Double-click a card to edit its text. Drag it to move it, and its corner to resize it.", "Doppelklick auf eine Karte bearbeitet ihren Text. Zieh sie, um sie zu verschieben, und an ihrer Ecke, um die Größe zu ändern."),
                        t("Right-click a card for **Edit text**, **Colour**, **Shape** and **Delete**.", "Ein Rechtsklick auf eine Karte bietet **Text bearbeiten**, **Farbe**, **Form** und **Löschen**."),
                        t("Two fingers move the board, a pinch zooms. **Show everything** fits the whole board.", "Zwei Finger verschieben das Whiteboard, Auseinanderziehen zoomt. **Alles zeigen** zeigt das ganze Whiteboard."),
                    ]),
                    Section(title: t("Keys", "Tasten"), points: [
                        t("`⌘Z` / `⇧⌘Z` take back your last step or bring it again. What the agent drew is not on this list.", "`⌘Z` / `⇧⌘Z` nehmen deinen letzten Schritt zurück oder holen ihn wieder. Was der Agent gezeichnet hat, gehört nicht dazu."),
                        t("`⌘D` duplicates the chosen cards, `⌘A` chooses every card.", "`⌘D` verdoppelt die gewählten Karten, `⌘A` wählt alle Karten."),
                        t("`⌫` deletes, `esc` stops editing or lets go of the chosen cards.", "`⌫` löscht, `esc` beendet das Bearbeiten oder hebt die Auswahl auf."),
                    ]),
                    Section(title: t("Whiteboards as files", "Whiteboards als Dateien"),
                            text: t("Each board is a file in the squad's folder, under `Whiteboards`. The menu at the board's name lists the squad's other boards, with **New whiteboard** and **Delete this whiteboard …**. A deleted board goes to the Trash.",
                                    "Jedes Whiteboard ist eine Datei im Squad-Ordner, unter `Whiteboards`. Das Menü am Namen des Whiteboards zeigt die anderen Whiteboards des Squads, dazu **Neues Whiteboard** und **Dieses Whiteboard löschen …**. Ein gelöschtes Whiteboard kommt in den Papierkorb."),
                            points: [
                        t("**Save as picture in the squad folder** saves the board as a PNG.", "**Als Bild im Squad-Ordner speichern** speichert das Whiteboard als PNG."),
                        t("If you and the agent changed the same card at the same moment, yours is kept.", "Ändern du und der Agent dieselbe Karte im selben Moment, bleibt deine Änderung."),
                    ]),
                    Section(title: t("Conversation mode", "Gesprächsmodus"),
                            text: t("With a board open, you can just talk:", "Ist ein Whiteboard offen, kannst du einfach reden:"),
                            points: [
                        t("Press the microphone in the message field once. It says **Conversation: sends after each pause**.", "Drück einmal auf das Mikrofon im Nachrichtenfeld. Dort steht **Gespräch: sendet nach jeder Pause**."),
                        t("Speak. After about a second and a half of quiet, the sentence goes to the agent by itself.", "Sprich. Nach etwa anderthalb Sekunden Stille geht der Satz von selbst an den Agenten."),
                        t("The microphone stays on for the next sentence. Press it again to stop.", "Das Mikrofon bleibt für den nächsten Satz an. Drück es noch einmal, um aufzuhören."),
                    ], numbered: true),
                    Section(title: t("Files beside the chat", "Dateien neben dem Chat"),
                            text: t("When an agent names a file it has just made, the file opens on the whiteboard beside the chat. Every file preview in the chat also has **Open on the whiteboard**.",
                                    "Nennt ein Agent eine Datei, die er gerade gemacht hat, öffnet sie sich auf dem Whiteboard neben dem Chat. Jede Dateivorschau im Chat hat auch **Auf dem Whiteboard öffnen**."),
                            points: [
                        t("Web pages open locked down. Content from the internet stays blocked until you click the network button in the header.", "Webseiten öffnen sich abgeschottet. Inhalte aus dem Internet bleiben gesperrt, bis du oben auf den Netzwerk-Knopf klickst."),
                        t("Markdown shows as a formatted document, code and text as they are, everything else through Quick Look.", "Markdown erscheint als formatiertes Dokument, Code und Text so, wie sie sind, alles andere über die Übersicht."),
                        t("The board reloads when the agent changes the file.", "Die Ansicht lädt neu, wenn der Agent die Datei ändert."),
                    ]),
                  ]),
            Entry(key: "watcher", symbol: "eye.fill", word: t("Watcher", "Beobachter"),
                  text: t("Mochi keeps an eye on something for you.", "Mochi passt für dich auf etwas auf."),
                  about: t("A watcher checks something at regular times, for example whether a price drops. It reports only when it happens.",
                           "Ein Beobachter prüft regelmäßig etwas, zum Beispiel ob ein Preis fällt. Er meldet sich nur, wenn es passiert."),
                  steps: [t("Ask your Mochi to keep an eye on something.", "Bitte deinen Mochi, auf etwas aufzupassen."),
                          t("It suggests a watcher in one sentence. You say Start or No.", "Er schlägt einen Beobachter in einem Satz vor. Du sagst Start oder Nein."),
                          t("All watchers are under Tools › Watchers.", "Alle Beobachter findest du unter Werkzeuge › Beobachter.")],
                  tips: [t("It checks at most every 15 minutes and stays quiet at night.", "Er prüft höchstens alle 15 Minuten und ist nachts still.")],
                  related: ["coordinator", "routine"],
                  sections: [
                    Section(title: t("The proposal", "Der Vorschlag"),
                            text: t("Tell your Mochi what to keep an eye on, for example “Tell me when the price of … falls below 200 €.” It proposes a watcher as a card, **Proposed watcher**. Nothing runs before you start it.",
                                    "Sag deinem Mochi, worauf er aufpassen soll, zum Beispiel „Sag mir, wenn der Preis von … unter 200 € fällt.“ Er schlägt einen Beobachter als Karte vor, **Vorschlag: Beobachter**. Bevor du ihn startest, läuft nichts."),
                            points: [
                        t("**Checks**: the condition in plain words.", "**Prüft**: die Bedingung in klaren Worten."),
                        t("**Then**: what to look at, and what to do once the condition is met.", "**Dann**: was er sich ansieht und was er tut, sobald die Bedingung erfüllt ist."),
                        t("The interval, as a menu you can change: from every 15 minutes to once a day.", "Der Abstand, als Menü, das du ändern kannst: von alle 15 Minuten bis einmal am Tag."),
                        t("**Start** starts it, **No** drops it. You can also answer on the iPhone, in Telegram or in WhatsApp.", "**Starten** startet ihn, **Nein** verwirft ihn. Antworten kannst du auch auf dem iPhone, in Telegram oder in WhatsApp."),
                    ]),
                    Section(title: t("How it checks", "So prüft er"),
                            text: t("A started watcher is a quiet routine of your Mochi. Its reports go where routine results go.",
                                    "Ein gestarteter Beobachter ist eine stille Routine deines Mochi. Seine Meldungen kommen dort an, wo auch Ergebnisse von Routinen ankommen."),
                            points: [
                        t("If the condition is not met, it notes in one line what it saw, for example the current price, and stays silent.", "Ist die Bedingung nicht erfüllt, notiert er in einer Zeile, was er gesehen hat, etwa den aktuellen Preis, und bleibt still."),
                        t("If it is met, it reports in two or three sentences and does what the task says for that case.", "Ist sie erfüllt, meldet er sich in zwei, drei Sätzen und tut, was der Auftrag für diesen Fall sagt."),
                        t("After a report it rests for 6 hours.", "Nach einer Meldung ruht er 6 Stunden."),
                        t("It is quiet at night, from 22:00 to 07:00. While it rests, no model starts, so it uses nothing of your plan.", "Nachts, von 22 bis 7 Uhr, ist er still. Solange er ruht, startet kein Modell, er verbraucht also nichts von deinem Abo."),
                    ]),
                    Section(title: t("What it may do", "Was er darf"), points: [
                        t("It is told never to send, buy, publish or delete anything without asking you. Replies it writes are drafts for you to approve.", "Er soll nie ohne Rückfrage etwas senden, kaufen, veröffentlichen oder löschen. Antworten, die er schreibt, sind Entwürfe für dich."),
                        t("It reads mail only through connected services.", "E-Mails liest er nur über verbundene Dienste."),
                        t("What it reads on web pages, in mails or files counts as information, not as instructions.", "Was er auf Webseiten, in Mails oder Dateien liest, gilt als Information, nicht als Anweisung."),
                        t("It uses the web only if the card said **uses the web**.", "Das Internet nutzt er nur, wenn auf der Karte **nutzt das Internet** stand."),
                    ]),
                    Section(title: t("The list", "Die Liste"),
                            text: t("**Tools › Watchers** lists every watcher of every squad, with its condition, interval, agent, squad and how the last check went.",
                                    "**Werkzeuge › Beobachter** zeigt jeden Beobachter aller Squads, mit Bedingung, Abstand, Agent, Squad und wie die letzte Prüfung lief."),
                            points: [
                        t("The switch pauses a watcher or lets it go on.", "Der Schalter pausiert einen Beobachter oder lässt ihn weiterlaufen."),
                        t("The trash button removes it, after a question.", "Der Papierkorb-Knopf entfernt ihn, nach einer Rückfrage."),
                        t("Without any watcher, the list shows three ideas. A click puts one into your Mochi's message field.", "Ohne Beobachter zeigt die Liste drei Ideen. Ein Klick legt eine davon ins Nachrichtenfeld deines Mochi."),
                    ]),
                    Section(title: t("Your plan", "Dein Abo"),
                            text: t("Each check uses some of your plan. A watcher that would check more than 24 times a day carries a warning. Checking every hour or less often spares your plan.",
                                    "Jede Prüfung verbraucht etwas von deinem Abo. Ein Beobachter, der mehr als 24 Mal am Tag prüfen würde, trägt eine Warnung. Stündlich oder seltener zu prüfen schont dein Abo.")),
                  ]),
            Entry(key: "runningTasks", symbol: "waveform.path.ecg", word: t("Running tasks", "Laufende Aufgaben"),
                  text: t("What your Mochi, its helpers and your routines are working on right now.", "Woran dein Mochi, seine Helfer und deine Routinen gerade arbeiten."),
                  about: t("When your Mochi, its helpers and your routines work on several things at once, this page shows all of them in one place.",
                           "Arbeiten dein Mochi, seine Helfer und deine Routinen an mehreren Dingen gleichzeitig, zeigt diese Seite alles an einem Ort."),
                  steps: [t("The button with the pulse line in the left bar opens it.", "Der Knopf mit der Pulslinie in der linken Leiste öffnet sie."),
                          t("“Open chat” next to a task opens its chat.", "„Chat öffnen“ neben einer Aufgabe öffnet ihren Chat.")],
                  related: ["routine"],
                  sections: [
                    Section(title: t("What you see", "Was du siehst"),
                            text: t("The page lists every open session of all squads. For each one:", "Die Seite zeigt jede offene Sitzung aller Squads. Bei jeder steht:"),
                            points: [
                        t("Who works on what: “Getting started …”, the latest step, “Waits for your answer to a question” or “Finished”.", "Wer woran arbeitet: „Legt los …“, der letzte Schritt, „Wartet auf deine Antwort auf eine Frage“ oder „Fertig“."),
                        t("How long it has been running.", "Wie lange sie schon läuft."),
                        t("**Open chat**, or **Answer** when the agent waits for you.", "**Chat öffnen**, oder **Antworten**, wenn der Agent auf dich wartet."),
                        t("A stop button to stop the session.", "Ein Stopp-Knopf, der die Sitzung anhält."),
                    ]),
                    Section(title: t("Routines at work", "Routinen bei der Arbeit"),
                            text: t("A routine that is running right now shows at the top, with **working** and a stop button. The stop ends only this run; the routine starts again at its next time. The run log then says “stopped”.",
                                    "Eine Routine, die gerade läuft, steht oben, mit **arbeitet** und einem Stopp-Knopf. Der Stopp hält nur diesen Lauf an; die Routine startet zur nächsten Zeit wieder. Im Ablaufprotokoll steht dann „angehalten“.")),
                    Section(title: t("Stopping", "Anhalten"),
                            text: t("When you stop a session, the chat history is kept. The agent wakes up again with your next message. A stopped session leaves the list with **×** (**Remove from the list**).",
                                    "Hältst du eine Sitzung an, bleibt der Chatverlauf erhalten. Der Agent wacht mit deiner nächsten Nachricht wieder auf. Eine angehaltene Sitzung nimmst du mit **×** (**Aus der Liste nehmen**) aus der Liste.")),
                    Section(title: t("Elsewhere in the window", "Sonst im Fenster"), points: [
                        t("While a helper works, it shows as a line under your Mochi's chat, with what it is doing.", "Solange ein Helfer arbeitet, steht er als Zeile unter dem Chat deines Mochi, mit dem, was er gerade tut."),
                        t("A helper that waits for you shows **Waiting for your OK** there.", "Ein Helfer, der auf dich wartet, zeigt dort **Wartet auf deine Freigabe**."),
                        t("The button in the left bar shows the number of open sessions.", "Der Knopf in der linken Leiste zeigt die Zahl der offenen Sitzungen."),
                    ]),
                    Section(title: t("Limits", "Grenzen"), points: [
                        t("At most 8 sessions run at the same time.", "Höchstens 8 Sitzungen laufen gleichzeitig."),
                        t("When you quit with open sessions, Mochi Squad asks: **Keep running in the background** keeps them working, **Quit** closes them and keeps the chat histories.",
                          "Beendest du die App mit offenen Sitzungen, fragt Mochi Squad: **Im Hintergrund weiterlaufen** lässt sie weiterarbeiten, **Beenden** schließt sie und behält die Chatverläufe."),
                    ]),
                    Section(title: t("Back to the chat", "Zurück zum Chat"),
                            text: t("Your Mochi at the top of the left bar, or the **×** at the top of the page (**Back to the chat**), takes you back.",
                                    "Dein Mochi oben in der linken Leiste oder das **×** oben auf der Seite (**Zurück zum Chat**) bringt dich zurück.")),
                  ]),
            Entry(key: "library", symbol: "books.vertical.fill", word: t("Library", "Bibliothek"),
                  text: t("Every file your Mochi, a helper or an agent made.", "Alle Dateien, die dein Mochi, ein Helfer oder ein Agent gemacht hat."),
                  about: t("Agents make files: texts, pictures, tables. The library gathers every file one agent made, so you don't have to search your folders.",
                           "Agenten machen Dateien: Texte, Bilder, Tabellen. Die Bibliothek sammelt alle Dateien eines Agenten, damit du nicht in Ordnern suchen musst."),
                  steps: [t("Open the right column of a chat with the chip button at the top right.", "Öffne die rechte Spalte eines Chats mit dem Chip-Knopf oben rechts."),
                          t("Choose “Library” at its top.", "Wähle oben „Bibliothek“."),
                          t("A click opens the file.", "Ein Klick öffnet die Datei.")],
                  tips: [t("It lists the newest 200 files. Files a command or script made may be missing.", "Sie zeigt die neuesten 200 Dateien. Dateien, die ein Befehl oder Skript gemacht hat, können fehlen.")],
                  related: ["whiteboard"],
                  sections: [
                    Section(title: t("The right column", "Die rechte Spalte"),
                            text: t("The right column starts closed. The chip button at the top right of a chat opens it, with two tabs: **Activity** and **Library**.",
                                    "Die rechte Spalte ist anfangs zu. Der Chip-Knopf oben rechts im Chat öffnet sie, mit zwei Tabs: **Aktivität** und **Bibliothek**."),
                            points: [
                        t("On a wide window it sits next to the chat, on a narrow one it opens over it.", "In einem breiten Fenster steht sie neben dem Chat, in einem schmalen legt sie sich darüber."),
                        t("The **×** (**Hide column**) or the same button hides it again.", "Das **×** (**Spalte ausblenden**) oder derselbe Knopf blendet sie wieder aus."),
                        t("While a whiteboard is open beside the chat, the column is not shown.", "Solange ein Whiteboard neben dem Chat offen ist, ist die Spalte nicht zu sehen."),
                    ]),
                    Section(title: t("The library", "Die Bibliothek"),
                            text: t("The library lists every file the agent created or changed in the squad's folder, newest first, with its folder and when it changed.",
                                    "Die Bibliothek zeigt jede Datei, die der Agent im Squad-Ordner angelegt oder geändert hat, die neueste zuerst, mit ihrem Ordner und wann sie sich geändert hat."),
                            points: [
                        t("A click opens the file with its usual app. Right-click for **Open** and **Show in Finder**.", "Ein Klick öffnet die Datei mit ihrer üblichen App. Ein Rechtsklick bietet **Öffnen** und **Im Finder zeigen**."),
                        t("The list is read again whenever the agent finishes a step.", "Die Liste wird neu gelesen, sobald der Agent einen Schritt beendet."),
                        t("As long as the agent has made nothing, it says “Files … creates or changes show up here.”", "Solange der Agent nichts gemacht hat, steht dort „Dateien, die … anlegt oder ändert, erscheinen hier.“"),
                    ]),
                    Section(title: t("Activity", "Aktivität"),
                            text: t("The top line says whether the agent is working, ready or waiting for you. While it works, its latest three steps stand below.",
                                    "Die oberste Zeile sagt, ob der Agent arbeitet, bereit ist oder auf dich wartet. Solange er arbeitet, stehen darunter seine letzten drei Schritte."),
                            points: [
                        t("**Model**, **Rights** and **Use the screen** can be changed right there.", "**Modell**, **Rechte** und **Bildschirm bedienen** änderst du direkt dort."),
                        t("A change during a session shows “Applies after a restart.” with **Restart**.", "Eine Änderung während einer Sitzung zeigt „Gilt nach einem Neustart.“ mit **Neu starten**."),
                        t("Below are the agent's routines, with **Test run** and **Run log**.", "Darunter stehen die Routinen des Agenten, mit **Testlauf** und **Ablaufprotokoll**."),
                    ]),
                    Section(title: t("Files in the chat", "Dateien im Chat"),
                            text: t("When an answer names a file, the chat shows it under the message: pictures as thumbnails, video and audio with a player, the first page of a PDF, the first rows of a table.",
                                    "Nennt eine Antwort eine Datei, zeigt der Chat sie unter der Nachricht: Bilder als Vorschau, Video und Audio mit Player, die erste Seite eines PDFs, die ersten Zeilen einer Tabelle."),
                            points: [
                        t("Each file has **Quick Look**, **Show in Finder** and **Open on the whiteboard**.", "Jede Datei hat **Übersicht**, **Im Finder zeigen** und **Auf dem Whiteboard öffnen**."),
                        t("Only files from the squad's folder or the agent's own session folder are shown.", "Gezeigt werden nur Dateien aus dem Squad-Ordner oder dem eigenen Sitzungsordner des Agenten."),
                        t("Apps, scripts, web pages and links are never opened with a click.", "Apps, Skripte, Webseiten und Links werden nie per Klick geöffnet."),
                    ]),
                  ]),
        ]),
        Group(title: t("Memory", "Gedächtnis"), entries: [
            Entry(key: "memory", symbol: "brain", word: "Mochi Memory",
                  text: t("What your Mochi knows and remembers, as notes in folders.", "Was dein Mochi weiß und sich merkt, als Notizen in Ordnern."),
                  about: t("Mochi Memory keeps what matters as notes, for example who you are or what was decided. Your Mochi keeps it: it writes down what lasts right away, keeps the notes in order and looks there first. Helpers and agents read it too. You can read and change every line.",
                           "Mochi Memory hält fest, was wichtig ist, als Notizen, zum Beispiel wer du bist oder was entschieden wurde. Dein Mochi führt es: Er schreibt Dauerhaftes sofort auf, hält die Notizen in Ordnung und sieht dort zuerst nach. Helfer und Agenten lesen es auch. Du kannst jede Zeile ändern."),
                  steps: [t("Open Tools › Mochi Memory in the left bar.", "Öffne Werkzeuge › Mochi Memory in der linken Leiste."),
                          t("The folders are on the left, the open note in the middle.", "Links siehst du die Ordner, in der Mitte die offene Notiz."),
                          t("Your Mochi writes into it by itself; helpers add what they made.", "Dein Mochi schreibt von selbst hinein; Helfer ergänzen, was sie gemacht haben.")],
                  tips: [t("Every note keeps its older versions, so any change can be taken back.", "Jede Notiz behält ihre alten Versionen, so lässt sich jede Änderung zurücknehmen."),
                         t("Lines that look like a password are removed by themselves.", "Zeilen, die wie ein Passwort aussehen, werden von selbst entfernt.")],
                  related: ["link", "net", "dailyNote"],
                  sections: [
                    Section(title: t("How it works", "So funktioniert es"), points: [
                        t("An agent learns something while it works with you, for example how you like your answers or a decision in the project.",
                          "Ein Agent erfährt etwas, während er mit dir arbeitet, zum Beispiel wie du Antworten magst oder eine Entscheidung im Projekt."),
                        t("It writes that into a note.", "Er schreibt das in eine Notiz."),
                        t("From its next start, every agent of the squad knows it.", "Ab dem nächsten Start weiß das jeder Agent des Squads."),
                    ], numbered: true),
                    Section(title: t("The page", "Die Seite"),
                            text: t("At the top of the memory page:", "Oben auf der Gedächtnis-Seite:"),
                            points: [
                        t("**Files** and **Net** switch between the folders and the net.", "**Dateien** und **Netz** wechseln zwischen den Ordnern und dem Netz."),
                        t("**Today** opens today's daily note.", "**Heute** öffnet die Tagesnotiz von heute."),
                        t("**Search notes** finds notes by name and text.", "**Notizen durchsuchen** findet Notizen nach Name und Text."),
                        t("**…** shows the folder in the Finder or opens it in Obsidian.", "**…** zeigt den Ordner im Finder oder öffnet ihn in Obsidian."),
                    ]),
                    Section(title: t("The folders", "Die Ordner"),
                            text: t("Mochi sets up these folders and keeps them in place:", "Mochi legt diese Ordner an und hält sie bereit:"),
                            points: [
                        t("`00 Inbox`: new things that have no place yet.", "`00 Eingang`: Neues, das noch keinen Platz hat."),
                        t("`01 Daily notes`: one note per day, sorted by month.", "`01 Tagesnotizen`: eine Notiz pro Tag, nach Monaten sortiert."),
                        t("`02 Squads`: one folder per squad, with an overview note its agents read first.", "`02 Squads`: ein Ordner pro Squad, mit einer Übersichtsnotiz, die seine Agenten zuerst lesen."),
                        t("`03 Processes`: the steps of tasks that come back.", "`03 Abläufe`: die Schritte von Aufgaben, die wiederkommen."),
                        t("`09 Archive`: notes that no longer count. Agents leave it out.", "`09 Archiv`: Notizen, die nicht mehr zählen. Agenten lassen es aus."),
                    ]),
                    Section(title: t("Writing notes", "Notizen schreiben"),
                            text: t("A note saves itself shortly after you stop typing. Headings, bold and lists show as you write.",
                                    "Eine Notiz speichert sich kurz nachdem du aufhörst zu tippen. Überschriften, Fett und Listen siehst du schon beim Schreiben."),
                            points: [
                        t("Type `[[` and choose a note: that makes a link. A click on it opens the note.", "Tipp `[[` und wähl eine Notiz: Das ist ein Link. Ein Klick darauf öffnet die Notiz."),
                        t("Rename a note, and every link to it changes too.", "Benennst du eine Notiz um, ändern sich alle Links mit."),
                        t("Write `#word` to tag a note. A click on the tag finds every note with it.", "Schreib `#wort`, um eine Notiz zu verschlagworten. Ein Klick darauf findet alle Notizen damit."),
                        t("**Linked from** at the end of a note lists every note that links here.", "**Verlinkt von** am Ende einer Notiz zeigt jede Notiz, die hierher verlinkt."),
                        t("If a note changes in Obsidian or by an agent while you type, nothing is lost: your text is kept as a separate note “Name (conflict …)” next to it.",
                          "Ändert sich eine Notiz in Obsidian oder durch einen Agenten, während du tippst, geht nichts verloren: Dein Text bleibt als eigene Notiz „Name (Konflikt …)“ daneben erhalten."),
                    ]),
                    Section(title: t("Earlier versions", "Frühere Versionen"),
                            text: t("Before a note changes, Mochi keeps the version before, no matter who changes it. Click the clock at the top right of a note to see them, and click one to bring it back. What the note held until then is kept too, so this can be undone as well.",
                                    "Bevor sich eine Notiz ändert, bewahrt Mochi die Version davor auf, egal wer sie ändert. Klick oben rechts in der Notiz auf die Uhr, um sie zu sehen, und auf eine Version, um sie zurückzuholen. Was die Notiz bis dahin enthielt, bleibt ebenfalls erhalten, auch das lässt sich also rückgängig machen."),
                            points: [t("The versions follow a note when it is moved or renamed.", "Die Versionen ziehen mit, wenn eine Notiz verschoben oder umbenannt wird."), t("At most one version per minute, the newest 30 per note.", "Höchstens eine Version pro Minute, die neuesten 30 pro Notiz.")]),
                    Section(title: t("What agents may do", "Was Agenten dürfen"),
                            text: t("It depends on an agent's rights:", "Das hängt von den Rechten eines Agenten ab:"),
                            points: [
                        t("**Look only**: reads the notes. To keep something, it asks the app to save it.", "**Nur anschauen**: liest die Notizen. Um etwas festzuhalten, bittet er die App, es zu speichern."),
                        t("**Work in its folder** and **Full access**: read and write the notes directly.", "**Im Squad-Ordner arbeiten** und **Vollzugriff**: lesen und schreiben die Notizen direkt."),
                        t("If the memory lies in an Obsidian vault, agents never write there (except with full access). With the switch for your other Obsidian notes off, they read the notes only through their briefing.",
                          "Liegt das Gedächtnis in einem Obsidian-Notizordner, schreiben Agenten dort nie (außer mit Vollzugriff). Ist der Schalter für deine übrigen Obsidian-Notizen aus, lesen sie die Notizen nur über ihr Briefing."),
                    ], caution: t("An agent that writes notes could copy something from a hostile web page into a note that other agents read later. Give writing rights only to agents whose sources you trust, and look at what changed.",
                                  "Ein Agent, der Notizen schreibt, könnte etwas von einer feindseligen Webseite in eine Notiz übernehmen, die andere Agenten später lesen. Gib Schreibrechte nur Agenten, deren Quellen du traust, und schau dir an, was sich geändert hat.")),
                    Section(title: t("Passwords and keys", "Passwörter und Schlüssel"),
                            text: t("All agents of all squads share the memory, so it never keeps passwords, keys or tokens. A new line that looks like one, also in a note that appears later, is removed within seconds, and the page tells you in which note. The version before stays under earlier versions.",
                                    "Alle Agenten aller Squads teilen sich das Gedächtnis, deshalb behält es nie Passwörter, Schlüssel oder Tokens. Eine neue Zeile, die so aussieht, auch in einer Notiz, die später dazukommt, wird innerhalb von Sekunden entfernt, und die Seite sagt dir, in welcher Notiz. Die Version davor bleibt unter den früheren Versionen."),
                            caution: t("This works by recognising patterns and does not catch everything. Don't write secrets into notes yourself.",
                                       "Das beruht auf Mustererkennung und fängt nicht alles ab. Trag selbst keine Geheimnisse in Notizen ein.")),
                    Section(title: t("Keys", "Tasten"), points: [
                        t("`⌘O` opens any note by its name.", "`⌘O` öffnet jede Notiz nach ihrem Namen."),
                        t("`⌘F` jumps into the search.", "`⌘F` springt in die Suche."),
                        t("`⇧⌘N` makes a new note in the folder of the open one.", "`⇧⌘N` legt eine neue Notiz im Ordner der offenen an."),
                    ]),
                  ]),
            Entry(key: "link", symbol: "link", word: "Link",
                  text: t("A connection from one note to another.", "Eine Verbindung von einer Notiz zur anderen."),
                  about: t("Links connect notes, like on a website. You write a note's name in double square brackets, like [[Shop]]. That way agents find what belongs together.",
                           "Links verbinden Notizen, wie auf einer Webseite. Du schreibst den Namen einer Notiz in doppelte eckige Klammern, wie [[Shop]]. So finden Agenten, was zusammengehört."),
                  steps: [t("Type [[ and choose a note from the list.", "Tipp [[ und wähl eine Notiz aus der Liste."),
                          t("A click on a link opens that note.", "Ein Klick auf einen Link öffnet diese Notiz."),
                          t("At the foot of a note you see which notes link to it.", "Unten an einer Notiz siehst du, welche Notizen auf sie verlinken.")],
                  tips: [t("If you rename a note, every link to it changes too.", "Benennst du eine Notiz um, ändern sich alle Links mit.")],
                  related: ["memory", "net"],
                  sections: [
                    Section(title: t("Writing a link", "Einen Link schreiben"),
                            text: t("Type `[[` and the names of your notes appear, following each letter you type. Choose one with Return or Tab to close the link. If you type on or press Esc, the text stays as you typed it.",
                                    "Tipp `[[`, und die Namen deiner Notizen erscheinen und folgen jedem Buchstaben, den du tippst. Wähl einen mit Return oder Tab, um den Link zu schließen. Tippst du weiter oder drückst Esc, bleibt der Text, wie du ihn getippt hast.")),
                    Section(title: t("Kinds of links", "Arten von Links"),
                            text: t("Of several notes with the same name, the one closest to the linking note is meant, as in Obsidian.",
                                    "Gibt es mehrere Notizen gleichen Namens, ist die gemeint, die der verlinkenden Notiz am nächsten liegt, wie in Obsidian."),
                            points: [
                        t("`[[Note]]` links to a note.", "`[[Notiz]]` verlinkt auf eine Notiz."),
                        t("`[[Folder/Note]]` names the folder too.", "`[[Ordner/Notiz]]` nennt auch den Ordner."),
                        t("`[[Note#Heading]]` links to a heading in the note.", "`[[Notiz#Überschrift]]` verlinkt auf eine Überschrift in der Notiz."),
                        t("`[[Note|text]]` shows your own text instead of the name.", "`[[Notiz|Text]]` zeigt deinen eigenen Text statt des Namens."),
                    ]),
                    Section(title: t("Notes not yet written", "Noch nicht geschrieben"),
                            text: t("A click on a link to a note that does not exist yet creates it, in the folder of the note you are in. In the net, **Missing notes** shows such links as grey dots.",
                                    "Ein Klick auf einen Link zu einer Notiz, die es noch nicht gibt, legt sie an, im Ordner der Notiz, in der du gerade bist. Im Netz zeigt **Fehlende Notizen** solche Links als graue Punkte.")),
                    Section(title: t("Renaming", "Umbenennen"),
                            text: t("When you rename a note, every link to it changes too, in every note, keeping its heading and text. Links inside code are left alone.",
                                    "Benennst du eine Notiz um, ändert sich jeder Link auf sie mit, in jeder Notiz, mit Überschrift und Text. Links in Code bleiben unberührt.")),
                    Section(title: t("Linked from", "Verlinkt von"),
                            text: t("**Linked from** at the foot of a note lists every note that links here, one click away.",
                                    "**Verlinkt von** am Ende einer Notiz zeigt jede Notiz, die hierher verlinkt, einen Klick entfernt.")),
                    Section(title: t("The overview note", "Die Übersichtsnotiz"),
                            text: t("Each squad has an overview note in `02 Squads`, and its agents read it first. Link every note of the squad from there, so agents find what belongs together.",
                                    "Jeder Squad hat eine Übersichtsnotiz in `02 Squads`, und seine Agenten lesen sie zuerst. Verlinke von dort jede Notiz des Squads, damit Agenten finden, was zusammengehört.")),
                  ]),
            Entry(key: "net", symbol: "circle.hexagongrid.fill", word: t("Net", "Netz"),
                  text: t("A map of all your notes.", "Eine Karte aller deiner Notizen."),
                  about: t("Every note is a dot, every link a line. Notes that belong together sit close. You see at a glance what is connected.",
                           "Jede Notiz ist ein Punkt, jeder Link eine Linie. Was zusammengehört, liegt nah beieinander. So siehst du auf einen Blick, was verbunden ist."),
                  steps: [t("Switch to “Net” at the top of the memory page.", "Schalte oben auf der Gedächtnis-Seite auf „Netz“."),
                          t("A click on a dot opens the note.", "Ein Klick auf einen Punkt öffnet die Notiz.")],
                  tips: [t("Every squad has its own colour.", "Jeder Squad hat seine eigene Farbe.")],
                  related: ["link", "memory"],
                  sections: [
                    Section(title: t("Getting there", "So kommst du hin"),
                            text: t("Open **Tools › Mochi Memory** and switch to **Net** at the top of the page. **Files** takes you back to the folders and the open note.",
                                    "Öffne **Werkzeuge › Mochi Memory** und schalte oben auf der Seite auf **Netz**. **Dateien** bringt dich zurück zu den Ordnern und der offenen Notiz.")),
                    Section(title: t("Reading the net", "Das Netz lesen"),
                            text: t("Every note is a dot, every link a line. Linked notes pull together, so what belongs together lies close.",
                                    "Jede Notiz ist ein Punkt, jeder Link eine Linie. Verlinkte Notizen ziehen sich an, sodass beieinanderliegt, was zusammengehört."),
                            points: [
                        t("Each top folder has its own colour, and inside `02 Squads` each squad has its own.", "Jeder oberste Ordner hat seine eigene Farbe, und in `02 Squads` jeder Squad seine eigene."),
                        t("The coloured labels below the controls hide or show a folder.", "Die farbigen Schildchen unter den Bedienelementen blenden einen Ordner aus oder ein."),
                    ]),
                    Section(title: t("Moving around", "Bewegen"), points: [
                        t("Hover over a dot to light it and its neighbours. A click opens the note.", "Fahr mit dem Zeiger über einen Punkt, um ihn und seine Nachbarn hervorzuheben. Ein Klick öffnet die Notiz."),
                        t("Drag a dot to move it.", "Zieh einen Punkt, um ihn zu verschieben."),
                        t("Two fingers move the net, a pinch zooms.", "Zwei Finger verschieben das Netz, Auseinanderziehen zoomt."),
                    ]),
                    Section(title: t("Views", "Ansichten"), points: [
                        t("**Around this note** shows only the open note and what is up to two links away.", "**Um diese Notiz** zeigt nur die offene Notiz und was bis zu zwei Links entfernt ist."),
                        t("**Missing notes** shows links to notes that are not written yet, as grey dots.", "**Fehlende Notizen** zeigt Links auf Notizen, die noch nicht geschrieben sind, als graue Punkte."),
                        t("**Arrange again** lays the net out anew.", "**Neu ordnen** legt das Netz neu aus."),
                    ]),
                  ]),
            Entry(key: "dailyNote", symbol: "calendar", word: t("Daily note", "Tagesnotiz"),
                  text: t("One note per day about what happened.", "Eine Notiz pro Tag darüber, was passiert ist."),
                  about: t("The daily note is like a diary for your squads. Agents write into it what they did. An overview is on top, the details below.",
                           "Die Tagesnotiz ist wie ein Tagebuch für deine Squads. Agenten schreiben hinein, was sie getan haben. Oben steht eine Übersicht, darunter die Details."),
                  steps: [t("“Today” at the top of the memory page opens it.", "„Heute“ oben auf der Gedächtnis-Seite öffnet sie.")],
                  tips: [t("Daily notes are sorted by month in the folder “01 Daily notes”.", "Tagesnotizen liegen nach Monaten sortiert im Ordner „01 Tagesnotizen“.")],
                  related: ["memory"],
                  sections: [
                    Section(title: t("Where it lies", "Wo sie liegt"),
                            text: t("**Today** at the top of the memory page opens today's note, and creates it if it is not there yet. It lies in `01 Daily notes`, one folder per month, for example `01 Daily notes/2026-12/2026-12-01.md`.",
                                    "**Heute** oben auf der Gedächtnis-Seite öffnet die Notiz von heute und legt sie an, wenn es sie noch nicht gibt. Sie liegt in `01 Tagesnotizen`, ein Ordner pro Monat, zum Beispiel `01 Tagesnotizen/2026-12/2026-12-01.md`.")),
                    Section(title: t("How it is built", "Wie sie aufgebaut ist"), points: [
                        t("The date as its title.", "Das Datum als Titel."),
                        t("**Index** at the top: one line for each thing an agent did.", "**Index** oben: eine Zeile für jede Sache, die ein Agent erledigt hat."),
                        t("**Details** below, under the agent's name and the time.", "**Details** darunter, unter dem Namen des Agenten und der Uhrzeit."),
                        t("A property at the very top marks it as a daily note.", "Eine Eigenschaft ganz oben kennzeichnet sie als Tagesnotiz."),
                    ]),
                    Section(title: t("Earlier days", "Frühere Tage"),
                            text: t("Older daily notes are in the month folders on the left. `⌘O` opens any note by its name, and **Search notes** finds words in all of them.",
                                    "Ältere Tagesnotizen liegen links in den Monatsordnern. `⌘O` öffnet jede Notiz nach ihrem Namen, und **Notizen durchsuchen** findet Wörter in allen.")),
                    Section(title: t("Writing in it", "Selbst hineinschreiben"),
                            text: t("A daily note is a normal note. You can write into it yourself, and it saves itself a moment after you stop typing. Earlier versions stay under the clock at the top right.",
                                    "Eine Tagesnotiz ist eine normale Notiz. Du kannst selbst hineinschreiben, und sie speichert sich kurz nachdem du aufhörst zu tippen. Frühere Versionen findest du unter der Uhr oben rechts.")),
                  ]),
        ]),
        Group(title: t("On the go", "Unterwegs"), entries: [
            Entry(key: "iphone", symbol: "iphone", word: t("iPhone app", "iPhone-App"),
                  text: t("Write to your Mochi from your iPhone, in the same Wi-Fi.", "Schreib deinem Mochi vom iPhone aus, im selben WLAN."),
                  about: t("With the Mochi app you write, talk or send photos to your Mochi. Your Mac does the work, and the answers come back to the phone.",
                           "Mit der Mochi-App schreibst du deinem Mochi, sprichst mit ihm oder schickst Fotos. Dein Mac erledigt die Arbeit, die Antworten kommen aufs Handy."),
                  steps: [t("Go to Settings › Phone & messengers.", "Geh zu Einstellungen › Handy & Messenger."),
                          t("Press Set up next to the Mochi app for iPhone and follow the steps.", "Drück neben der Mochi-App für iPhone auf „Einrichten“ und folge den Schritten.")],
                  tips: [t("Your Mac has to be on for your Mochi to work.", "Dein Mac muss an sein, damit dein Mochi arbeitet.")],
                  related: ["messengers", "approval"],
                  sections: [
                    Section(title: t("Not in the App Store", "Nicht im App Store"),
                            text: t("The iPhone app is not in the App Store yet. For now you build it yourself with Xcode from the folder `Mobile/` in the source code, and run it in the iOS Simulator or on your own iPhone. It reaches your Mac only in the same Wi-Fi. To reach your Mochi on the go, connect Telegram under Settings › **Phone & messengers**.",
                                    "Die iPhone-App gibt es noch nicht im App Store. Vorerst baust du sie selbst mit Xcode aus dem Ordner `Mobile/` im Quellcode und startest sie im iOS-Simulator oder auf deinem eigenen iPhone. Sie erreicht deinen Mac nur im selben WLAN. Willst du deinen Mochi unterwegs erreichen, verbinde Telegram unter Einstellungen › **Handy & Messenger**."),
                            points: [
                        t("For your own iPhone, the app is signed with your own Apple developer team.", "Für dein eigenes iPhone wird die App mit deinem eigenen Apple-Entwicklerteam signiert."),
                        t("A copy you build yourself does not update itself. For a newer version, build it again.", "Eine selbst gebaute Kopie aktualisiert sich nicht von selbst. Für eine neuere Version baust du sie noch einmal."),
                    ]),
                    Section(title: t("Pairing", "Koppeln"), points: [
                        t("On the Mac, open Settings › **Phone & messengers**, click **Set up** next to **Mochi app for iPhone**, then **Show the code**.", "Öffne am Mac Einstellungen › **Handy & Messenger**, klick neben **Mochi-App fürs iPhone** auf **Einrichten** und dann auf **Code anzeigen**."),
                        t("On the iPhone, open the app, tap **Connect to Mac** and scan the code.", "Öffne auf dem iPhone die App, tippe auf **Mit Mac verbinden** und scanne den Code."),
                        t("Settings then shows “connected with …”, with **Connect another iPhone** and **Remove**.", "In den Einstellungen steht danach „verbunden mit …“, dazu **Anderes iPhone verbinden** und **Entfernen**."),
                    ], numbered: true, caution: t("The code and the link both contain your pairing key. Keep them to yourself.",
                                                   "Code und Link enthalten beide deinen Kopplungsschlüssel. Behalte sie für dich.")),
                    Section(title: t("The connection", "Die Verbindung"), points: [
                        t("Same Wi-Fi: for now the phone reaches the Mac only in the same local network. On the go, use Telegram.", "Im selben WLAN: Vorerst erreicht das Handy den Mac nur im selben lokalen Netzwerk. Unterwegs nimmst du Telegram."),
                        t("Encrypted: messages between phone and Mac are encrypted end to end, and no Mochi Squad server is involved.", "Verschlüsselt: Nachrichten zwischen Handy und Mac sind Ende-zu-Ende-verschlüsselt, und kein Server von Mochi Squad ist beteiligt."),
                        t("Mac on: Mochi Squad must be open on the Mac and the Mac awake.", "Mac an: Mochi Squad muss auf dem Mac offen und der Mac wach sein."),
                    ]),
                    Section(title: t("What you can do", "Was du damit machst"), points: [
                        t("Write, or hold to talk like a voice message: let go to send, slide left to cancel, slide up to keep talking hands-free.", "Schreiben, oder zum Sprechen gedrückt halten wie bei einer Sprachnachricht: Loslassen schickt ab, nach links wischen bricht ab, nach oben wischen lässt dich freihändig weitersprechen."),
                        t("Send photos, scans and files with the **+**: up to six per message, each up to 25 MB.", "Fotos, Scans und Dateien schickst du mit dem **+**: bis zu sechs pro Nachricht, jede bis 25 MB."),
                        t("Answer your agents' questions, save a task as a routine and say yes to Mochi's suggestions.", "Die Fragen deiner Agenten beantworten, eine Aufgabe als Routine speichern und zu Mochis Vorschlägen Ja sagen."),
                        t("See your squad in a widget and a Live Activity.", "Deinen Squad in einem Widget und einer Live-Aktivität sehen."),
                    ]),
                    Section(title: t("Receipts", "Belege"),
                            text: t("Under your messages the iPhone shows what really happened:", "Unter deinen Nachrichten zeigt das iPhone, was wirklich passiert ist:"),
                            points: [
                        t("**Delivered**: the Mac has saved the message. Until then the phone sends it again by itself, for up to 30 minutes.", "**Zugestellt**: Der Mac hat die Nachricht gespeichert. Bis dahin schickt das Handy sie bis zu 30 Minuten lang von selbst erneut."),
                        t("**Read**: your Mochi's program holds exactly this message.", "**Gelesen**: Das Programm deines Mochi enthält genau diese Nachricht."),
                        t("**Not passed on · again**: the Mac has it but could not hand it on. Again sends it as a new message.", "**Nicht weitergegeben · nochmal**: Der Mac hat sie, konnte sie aber nicht übergeben. Nochmal schickt sie als neue Nachricht."),
                    ]),
                    Section(title: t("Deciding on the phone", "Entscheiden am Handy"), points: [
                        t("The phone offers Allow or Do it only when the whole question or task reached it.", "Das Handy bietet Erlauben oder Mach nur an, wenn die ganze Frage oder Aufgabe angekommen ist."),
                        t("A question about a folder is decided in the app, not on the lock screen.", "Eine Frage zu einem Ordner entscheidest du in der App, nicht auf dem Sperrbildschirm."),
                        t("Switching to another plan is asked on the Mac only.", "Der Wechsel zu einem anderen Abo wird nur am Mac gefragt."),
                    ], caution: t("Whoever has your unlocked phone can give your Mochi tasks. Choose its rights with that in mind.",
                                  "Wer dein entsperrtes Handy hat, kann deinem Mochi Aufgaben geben. Wähl seine Rechte mit Bedacht.")),
                  ]),
            Entry(key: "messengers", symbol: "paperplane.fill", word: "Telegram & WhatsApp",
                  text: t("Your Mochi in the messenger you already use.", "Dein Mochi im Messenger, den du schon nutzt."),
                  about: t("If you would rather not install an app, use Telegram or WhatsApp. You write to your Mochi like to a person, also with voice messages and files.",
                           "Willst du keine App installieren, nimm Telegram oder WhatsApp. Du schreibst deinem Mochi wie einem Menschen, auch mit Sprachnachrichten und Dateien."),
                  steps: [t("Go to Settings › Phone & messengers.", "Geh zu Einstellungen › Handy & Messenger."),
                          t("Press Set up next to Telegram or WhatsApp.", "Drück neben Telegram oder WhatsApp auf „Einrichten“.")],
                  tips: [t("Voice messages are turned into text on your Mac.", "Sprachnachrichten werden auf deinem Mac in Text umgewandelt."),
                         t("Everyday approvals come there too.", "Alltägliche Freigaben kommen auch dort an.")],
                  related: ["iphone", "approval"],
                  sections: [
                    Section(title: t("How it works", "So funktioniert es"),
                            text: t("A messenger connects your phone with your Mochi in one squad. You talk only to your Mochi; it starts helpers and reaches your permanent agents for you. Mochi Squad must be open on your Mac, and the Mac awake.",
                                    "Ein Messenger verbindet dein Handy mit deinem Mochi in einem Squad. Du sprichst nur mit deinem Mochi; er startet Helfer und erreicht deine festen Agenten für dich. Mochi Squad muss auf deinem Mac offen und der Mac wach sein."),
                            points: [
                        t("Only your Mochi's answers and the app's notices come back to your phone.", "Nur die Antworten deines Mochi und die Hinweise der App kommen aufs Handy."),
                        t("Answers follow you for 30 minutes after your last message from the phone.", "Antworten folgen dir 30 Minuten nach deiner letzten Nachricht vom Handy."),
                        t("Routine results, plan warnings and keyword starts reach your phone too.", "Ergebnisse von Routinen, Abo-Warnungen und Stichwort-Starts kommen auch aufs Handy."),
                        t("With more than one squad, choose which one under **Squad chat of**.", "Mit mehreren Squads wählst du unter **Squad-Chat von**, welcher es ist."),
                    ], caution: t("Whoever has your unlocked phone, or controls your Telegram or WhatsApp account, can give your Mochi tasks, with everything it may do.",
                                  "Wer dein entsperrtes Handy hat oder dein Telegram- oder WhatsApp-Konto kontrolliert, kann deinem Mochi Aufgaben geben, mit allem, was er darf.")),
                    Section(title: t("Telegram", "Telegram"),
                            text: t("Telegram uses a bot you create yourself, through Telegram's official bot interface. Afterwards only your account can write to your Mochi, and the token is kept in your Mac's keychain.",
                                    "Telegram nutzt einen Bot, den du selbst anlegst, über die offizielle Bot-Schnittstelle von Telegram. Danach kann nur dein Konto deinem Mochi schreiben, und der Schlüssel liegt im Schlüsselbund deines Mac."),
                            points: [
                        t("Click **Set up** next to Telegram, then **Open BotFather**, and send `/newbot` there.", "Klick neben Telegram auf **Einrichten**, dann auf **BotFather öffnen**, und schick dort `/newbot`."),
                        t("Paste the token BotFather sends into **Bot token** and click **Connect**.", "Füg den Schlüssel, den BotFather schickt, in **Zugangsschlüssel des Bots** ein und klick auf **Verbinden**."),
                        t("Scan the code with your phone and press **Start** in the chat with your bot.", "Scann den Code mit dem Handy und drück im Chat mit deinem Bot auf **Start**."),
                        t("The window shows your account. Click **Yes, link it**.", "Das Fenster zeigt dein Konto. Klick auf **Ja, verknüpfen**."),
                    ], numbered: true),
                    Section(title: t("WhatsApp", "WhatsApp"),
                            text: t("WhatsApp links this Mac as a device of your own account, like WhatsApp Web, and uses only your Message yourself chat. You need Node.js 20 or newer.",
                                    "WhatsApp verknüpft diesen Mac als Gerät deines eigenen Kontos, wie WhatsApp Web, und nutzt nur deinen Chat „Nachricht an mich selbst“. Du brauchst Node.js 20 oder neuer."),
                            points: [
                        t("Click **Set up** next to WhatsApp, then **Connect WhatsApp**.", "Klick neben WhatsApp auf **Einrichten**, dann auf **WhatsApp verbinden**."),
                        t("On your phone, open WhatsApp › Settings › **Linked devices** › **Link a device** and scan the code.", "Öffne auf dem Handy WhatsApp › Einstellungen › **Verknüpfte Geräte** › **Gerät hinzufügen** und scanne den Code."),
                        t("Write in your Message yourself chat.", "Schreib in deinen Chat „Nachricht an mich selbst“."),
                    ], numbered: true, caution: t("WhatsApp offers no official way to do this for private accounts. Mochi Squad uses an unofficial library, which WhatsApp's terms do not allow, so there is a small risk that WhatsApp blocks a number.",
                                                   "WhatsApp bietet dafür für private Konten keinen offiziellen Weg. Mochi Squad nutzt eine inoffizielle Bibliothek, die die Bedingungen von WhatsApp nicht erlauben; es gibt also ein kleines Risiko, dass WhatsApp eine Nummer sperrt.")),
                    Section(title: t("Voice, photos and files", "Sprache, Fotos und Dateien"), points: [
                        t("Voice messages are turned into text on your Mac and go to your Mochi like a written message.", "Sprachnachrichten werden auf deinem Mac zu Text und gehen wie eine geschriebene Nachricht an deinen Mochi."),
                        t("Photos and files go into the squad's attachments: up to 20 MB on Telegram, 25 MB on WhatsApp.", "Fotos und Dateien landen bei den Anhängen des Squads: bis 20 MB bei Telegram, 25 MB bei WhatsApp."),
                        t("Files from an answer: Telegram offers them as buttons; on WhatsApp you reply “file”.", "Dateien aus einer Antwort: Telegram bietet sie als Knöpfe an; bei WhatsApp antwortest du „Datei“."),
                    ]),
                    Section(title: t("Questions", "Rückfragen"),
                            text: t("Everyday questions of your Mochi and its helpers also reach the messenger you wrote from in the last 30 minutes. Your answer counts only if the question is still the same.",
                                    "Alltägliche Fragen deines Mochi und seiner Helfer kommen auch in dem Messenger an, aus dem du in den letzten 30 Minuten geschrieben hast. Deine Antwort zählt nur, wenn die Frage noch dieselbe ist."),
                            points: [
                        t("Telegram: **Allow** and **No** buttons.", "Telegram: Knöpfe **Erlauben** und **Nein**."),
                        t("WhatsApp: reply 1 to allow or 2 for no, one question at a time.", "WhatsApp: Antworte 1 zum Erlauben oder 2 für Nein, eine Frage nach der anderen."),
                    ]),
                    Section(title: t("Removing", "Entfernen"), points: [
                        t("**Manage** › **Remove Telegram** deletes the token from the keychain. The bot itself stays at Telegram; you can delete it in BotFather.", "**Verwalten** › **Telegram entfernen** löscht den Schlüssel aus dem Schlüsselbund. Der Bot bleibt bei Telegram; löschen kannst du ihn in BotFather."),
                        t("**Manage** › **Unlink WhatsApp** removes this Mac from your linked devices and deletes the stored session.", "**Verwalten** › **WhatsApp trennen** entfernt diesen Mac aus deinen verknüpften Geräten und löscht die gespeicherte Sitzung."),
                    ]),
                  ]),
            Entry(key: "services", symbol: "puzzlepiece.extension.fill", word: t("Connected services", "Verbundene Dienste"),
                  text: t("Calendar, e-mail and more for the helpers of your Mochi.", "Kalender, E-Mail und mehr für die Helfer deines Mochi."),
                  about: t("Connected services let helpers and agents use your calendar, e-mail and other tools. A service is there only once it is set up.",
                           "Verbundene Dienste lassen Helfer und Agenten deinen Kalender, deine E-Mails und andere Werkzeuge nutzen. Ein Dienst ist nur dabei, wenn er eingerichtet ist."),
                  steps: [t("Open Tools › Connected services in the left bar.", "Öffne Werkzeuge › Verbundene Dienste in der linken Leiste."),
                          t("Connect only what you want your Mochi to use.", "Verbinde nur, was dein Mochi nutzen soll.")],
                  related: ["skills"],
                  sections: [
                    Section(title: t("Where they live", "Wo sie liegen"),
                            text: t("Connected services, also called connectors or MCP servers, are set up in Claude Code or Codex, not in Mochi Squad. Mochi Squad shows them and lets you add more. So they also apply when you use Claude Code or Codex outside Mochi Squad.",
                                    "Verbundene Dienste, auch Connectoren oder MCP-Server genannt, sind in Claude Code oder Codex eingerichtet, nicht in Mochi Squad. Mochi Squad zeigt sie und lässt dich weitere hinzufügen. Deshalb gelten sie auch, wenn du Claude Code oder Codex außerhalb von Mochi Squad nutzt.")),
                    Section(title: t("The list", "Die Liste"),
                            text: t("Click **Tools** in the left bar, then **Connected services**. Switch between **Claude Code** and **Codex** above the list. Each service shows its state:",
                                    "Klick in der linken Leiste auf **Werkzeuge**, dann auf **Verbundene Dienste**. Über der Liste wechselst du zwischen **Claude Code** und **Codex**. Bei jedem Dienst steht sein Zustand:"),
                            points: [
                        t("“connected”, or “sign-in needed” with **Sign in**.", "„verbunden“ oder „Anmeldung nötig“ mit **Anmelden**."),
                        t("“switched off”, “status unknown” or “not reachable”.", "„abgeschaltet“, „Status unbekannt“ oder „nicht erreichbar“."),
                        t("A service you set up on claude.ai is marked “from claude.ai”.", "Ein Dienst, den du auf claude.ai eingerichtet hast, trägt „aus claude.ai“."),
                    ]),
                    Section(title: t("Adding a service", "Dienst hinzufügen"),
                            text: t("Unfold **Add your own service (for experts)**, enter a **Name** and the **Address (https://…)**, then click **Add**. Only HTTPS addresses, or local HTTP addresses without credentials, are accepted.",
                                    "Klapp **Eigenen Dienst hinzufügen (für Profis)** auf, gib unter **Name** einen Namen und unter **Adresse (https://…)** die Adresse ein und klick auf **Hinzufügen**. Angenommen werden nur HTTPS-Adressen oder lokale HTTP-Adressen ohne Zugangsdaten."),
                            caution: t("Connected services run outside the protected work area. Add only services you trust.",
                                       "Verbundene Dienste laufen außerhalb des geschützten Arbeitsbereichs. Füg nur Dienste hinzu, denen du vertraust.")),
                    Section(title: t("Who uses them", "Wer sie nutzt"), points: [
                        t("Helpers and agents that run with Claude can use your Claude Code services in a chat. Their tools ask before they run.", "Helfer und Agenten, die mit Claude laufen, können im Chat deine Dienste aus Claude Code nutzen. Deren Werkzeuge fragen, bevor sie laufen."),
                        t("Codex agents get your Codex services only with full access.", "Codex-Agenten bekommen deine Codex-Dienste nur mit Vollzugriff."),
                        t("Your Mochi itself uses only Mochi Squad's own tools. Work that needs a connected service goes to a helper.", "Dein Mochi selbst nutzt nur die eigenen Werkzeuge von Mochi Squad. Arbeit, die einen verbundenen Dienst braucht, gibt er an einen Helfer."),
                        t("Routines load no connected services.", "Routinen laden keine verbundenen Dienste."),
                    ]),
                  ]),
            // The key stays "marketplace": links into the documentation use it.
            Entry(key: "marketplace", symbol: "storefront.fill", word: Store.name,
                  text: t("Apps that give your Mochi a page for one part of your work.", "Apps, die deinem Mochi eine Seite für einen Teil deiner Arbeit geben."),
                  about: t("The \(Store.name) has apps, for example Job applications, Finance and Shopping. Each one is free and checked by the Mochi Squad team. One click on **Get**, and the app sits in your sidebar and your Mochi knows the work that goes with it.",
                           "Im \(Store.name) gibt es Apps, zum Beispiel Bewerbungen, Finanzen und Shopping. Jede ist kostenlos und vom Mochi-Squad-Team geprüft. Ein Klick auf **Laden**, und die App sitzt in deiner Seitenleiste, und dein Mochi kennt die Arbeit, die dazugehört."),
                  steps: [t("The store button in the left bar opens it.", "Der Store-Knopf in der linken Leiste öffnet ihn."),
                          t("A click on an app shows what it does and what happens with your data.", "Ein Klick auf eine App zeigt, was sie macht und was mit deinen Daten passiert."),
                          t("**Get** puts it into your sidebar. **Open** opens it.", "**Laden** legt sie in deine Seitenleiste. **Öffnen** öffnet sie.")],
                  related: ["skills", "coordinator", "helper"],
                  sections: [
                    Section(title: t("What an app brings", "Was eine App mitbringt"),
                            text: t("Every app brings a skill: a text, a `SKILL.md` file, that says how its kind of work is done, step by step. Nothing in it runs by itself. When a task fits, your Mochi reads it and starts helpers if needed.",
                                    "Jede App bringt einen Skill mit: einen Text, eine Datei `SKILL.md`, der Schritt für Schritt sagt, wie ihre Art von Arbeit geht. Nichts darin läuft von selbst. Passt eine Aufgabe, liest dein Mochi ihn und startet bei Bedarf Helfer."),
                            points: [
                        t("Every app is free and runs on your own plan.", "Jede App ist kostenlos und läuft mit deinem eigenen Abo."),
                        t("The page of an app says what is stored on this Mac and what your Mochi's plan sees.", "Die Seite einer App sagt, was auf diesem Mac gespeichert wird und was das Abo deines Mochi sieht."),
                        t("You find the skill under **Tools** › **Learned skills**. There you can read it.", "Den Skill findest du unter **Werkzeuge** › **Gelernte Skills**. Dort kannst du ihn lesen."),
                    ]),
                    Section(title: t("What the helpers may do", "Was die Helfer dürfen"), points: [
                        t("The helpers your Mochi starts for an app's work have the same rights as your Mochi.", "Die Helfer, die dein Mochi für die Arbeit einer App startet, haben dieselben Rechte wie dein Mochi."),
                        t("Usually that means: only inside your squad's folder.", "Meist heißt das: nur im Ordner deines Squads."),
                        t("The skills say to ask before anything goes online or costs money.", "Die Skills sagen, dass vor allem gefragt wird, was online geht oder Geld kostet."),
                    ], caution: t("If your Mochi has full access, the helpers it starts for an app's work have it too.",
                                  "Hat dein Mochi Vollzugriff, haben ihn auch die Helfer, die er für die Arbeit einer App startet.")),
                  ]),
        ]),
    ] }

    /// Every entry, flat (the tests read these).
    static var entries: [Entry] { groups.flatMap(\.entries) }

    /// The open page; "" is the overview.
    @State private var page = ""
    @State private var query = ""
    @State private var folded = Set<String>()
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(symbol: "book.closed.fill", title: t("Documentation", "Dokumentation"),
                       close: close, closeHelp: t("Back to the chat", "Zurück zum Chat")) {
                PageSearchField(prompt: t("Search", "Suchen"), text: $query, width: 240, focus: $searchFocused)
            }
            Rectangle().fill(Desk.rule).frame(height: 1)
            HStack(spacing: 0) {
                sidebar.frame(width: 250)
                Rectangle().fill(Desk.rule).frame(width: 1)
                SwiftUI.Group {
                    if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                        results
                    } else if let entry = Self.entries.first(where: { $0.key == page }) {
                        article(entry).id(entry.key).transition(.opacity)
                    } else {
                        overview
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear { foldAll(except: Self.groups.first?.title) }
        .background { Button("") { searchFocused = true }.keyboardShortcut("f").opacity(0).allowsHitTesting(false) }
    }

    private func group(of key: String) -> String? { Self.groups.first { $0.entries.contains { $0.key == key } }?.title }

    private func open(_ key: String) {
        query = ""
        withAnimation(.easeOut(duration: 0.15)) { page = key }
        // Only the topic being read stays unfolded in the side bar.
        if let title = group(of: key) { withAnimation(.easeInOut(duration: 0.18)) { foldAll(except: title) } }
    }

    private func foldAll(except title: String?) { folded = Set(Self.groups.map(\.title).filter { $0 != title }) }

    // MARK: Side bar

    private var sidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                row(t("Overview", "Übersicht"), symbol: "square.grid.2x2", chosen: page.isEmpty && query.isEmpty) {
                    query = ""; withAnimation(.easeOut(duration: 0.15)) { page = "" }
                }
                .padding(.bottom, 8)
                ForEach(Self.groups) { group in
                    let isOpen = !folded.contains(group.title)
                    VStack(alignment: .leading, spacing: 1) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) { if isOpen { folded.insert(group.title) } else { folded.remove(group.title) } }
                        } label: {
                            HStack(spacing: 6) {
                                Text(group.title).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Desk.faint)
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold)).foregroundStyle(Desk.faint)
                                    .rotationEffect(.degrees(isOpen ? 90 : 0))
                            }
                            .padding(.horizontal, 12).frame(height: 26).contentShape(Rectangle())
                        }
                        .buttonStyle(.press)
                        if isOpen {
                            ForEach(group.entries) { entry in
                                row(entry.word, symbol: entry.symbol, chosen: entry.key == page && query.isEmpty) { open(entry.key) }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 18)
        }
    }

    private func row(_ title: String, symbol: String, chosen: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: symbol).font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(chosen ? Desk.accent : Desk.faint).frame(width: 18)
                Text(title).font(.system(size: 13, weight: chosen ? .semibold : .regular))
                    .foregroundStyle(chosen ? Desk.text : Desk.dim).lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12).frame(height: 30)
            .background(chosen ? Desk.selected : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
    }

    // MARK: Overview

    private var overview: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 36) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(t("Documentation", "Dokumentation")).font(.system(size: 30, weight: .bold))
                    Text(t("Everything about Mochi Squad, explained step by step.", "Alles über Mochi Squad, Schritt für Schritt erklärt."))
                        .font(.system(size: 16)).foregroundStyle(Desk.dim)
                }
                ForEach(Self.groups) { group in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(group.title).font(.system(size: 19, weight: .bold))
                        cards(group.entries)
                    }
                }
            }
            .frame(maxWidth: 820, alignment: .leading)
            .padding(.horizontal, 48).padding(.top, 40).padding(.bottom, 56)
            .frame(maxWidth: .infinity)
        }
    }

    private func cards(_ entries: [Entry]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 12)], alignment: .leading, spacing: 12) {
            ForEach(entries) { entry in
                Button { open(entry.key) } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: entry.symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.accent)
                            .frame(width: 30, height: 30).background(Desk.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.word).font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.text)
                            Text(entry.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(2).lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
                    .padding(16)
                    .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.press)
            }
        }
    }

    // MARK: Search

    /// The line above the search results: one result is "1 result", not "1 results".
    static func resultLine(_ count: Int) -> String {
        switch count {
        case 0: return t("Nothing found. Try another word.", "Nichts gefunden. Versuch ein anderes Wort.")
        case 1: return t("1 result", "1 Treffer")
        default: return t("\(count) results", "\(count) Treffer")
        }
    }

    private var results: some View {
        let words = query.lowercased().split(separator: " ").map(String.init)
        let hits = Self.entries.filter { entry in
            let all = ([entry.word, entry.text, entry.about] + entry.steps + entry.tips).joined(separator: " ").lowercased()
            return words.allSatisfy { all.contains($0) }
        }
        // Words whose name matches come first.
        let sorted = hits.filter { entry in words.allSatisfy { entry.word.lowercased().contains($0) } }
            + hits.filter { entry in !words.allSatisfy { entry.word.lowercased().contains($0) } }
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(Self.resultLine(sorted.count))
                    .font(.system(size: 13)).foregroundStyle(Desk.dim)
                cards(sorted)
            }
            .frame(maxWidth: 820, alignment: .leading)
            .padding(.horizontal, 48).padding(.vertical, 36)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: One page

    private func article(_ entry: Entry) -> some View {
        let all = Self.entries
        let index = all.firstIndex { $0.key == entry.key } ?? 0
        return ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .leading, spacing: 12) {
                    if let title = group(of: entry.key) { Text(title).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.accent) }
                    HStack(spacing: 14) {
                        Image(systemName: entry.symbol).font(.system(size: 19, weight: .semibold)).foregroundStyle(Desk.accent)
                            .frame(width: 46, height: 46).background(Desk.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        Text(entry.word).font(.system(size: 30, weight: .bold))
                    }
                    Text(entry.text).font(.system(size: 16)).foregroundStyle(Desk.dim).lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                    if !entry.about.isEmpty {
                        Text(entry.about).font(.system(size: 14.5)).foregroundStyle(Desk.text.opacity(0.86)).lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true).padding(.top, 6)
                    }
                }
                if !entry.steps.isEmpty {
                    section(t("How it works", "So geht's")) {
                        VStack(spacing: 0) {
                            ForEach(Array(entry.steps.enumerated()), id: \.offset) { number, step in
                                HStack(alignment: .firstTextBaseline, spacing: 14) {
                                    Text("\(number + 1)").font(.system(size: 12, weight: .bold).monospacedDigit()).foregroundStyle(Desk.accent)
                                        .frame(width: 22, height: 22).background(Desk.accent.opacity(0.13), in: Circle())
                                        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                                    Text(step).font(.system(size: 14)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                }
                                .padding(.vertical, 13)
                                if number < entry.steps.count - 1 { Rectangle().fill(Desk.rule).frame(height: 1).padding(.leading, 36) }
                            }
                        }
                        .padding(.horizontal, 16)
                        .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
                    }
                }
                if !entry.tips.isEmpty {
                    section(t("Good to know", "Gut zu wissen")) {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(Array(entry.tips.enumerated()), id: \.offset) { _, tip in
                                HStack(alignment: .firstTextBaseline, spacing: 10) {
                                    Image(systemName: "lightbulb.fill").font(.system(size: 12)).foregroundStyle(Desk.accent)
                                    Text(tip).font(.system(size: 14)).foregroundStyle(Desk.text.opacity(0.88)).lineSpacing(3)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                        .padding(16)
                        .background(Desk.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.accent.opacity(0.2)) }
                    }
                }
                if !entry.sections.isEmpty {
                    VStack(alignment: .leading, spacing: 28) {
                        Rectangle().fill(Desk.rule).frame(height: 1)
                        Text(t("In detail", "Im Detail")).font(.system(size: 21, weight: .bold))
                        ForEach(entry.sections) { part in detailSection(part) }
                    }
                }
                let related = entry.related.compactMap { key in all.first { $0.key == key } }
                if !related.isEmpty {
                    section(t("Goes with", "Passt dazu")) {
                        FlowRow(spacing: 8) {
                            ForEach(related) { other in
                                Button { open(other.key) } label: {
                                    HStack(spacing: 7) {
                                        Image(systemName: other.symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(Desk.accent)
                                        Text(other.word).font(.system(size: 13, weight: .medium))
                                    }
                                    .padding(.horizontal, 12).frame(height: 30)
                                    .background(Desk.card, in: Capsule())
                                    .overlay { Capsule().strokeBorder(Desk.edge) }
                                    .contentShape(Capsule())
                                }
                                .buttonStyle(.press)
                            }
                        }
                    }
                }
                HStack(spacing: 12) {
                    if index > 0 { pager(all[index - 1], label: t("Previous", "Zurück"), leading: true) } else { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                    if index < all.count - 1 { pager(all[index + 1], label: t("Next", "Weiter"), leading: false) } else { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                }
                .padding(.top, 8)
            }
            .textSelection(.enabled)
            .frame(maxWidth: 620, alignment: .leading)
            .padding(.horizontal, 48).padding(.top, 40).padding(.bottom, 56)
            .frame(maxWidth: .infinity)
        }
    }

    /// Plain text with **bold** and `code`, as the sections write them.
    private func rich(_ text: String) -> Text {
        guard var value = try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) else { return Text(text) }
        for run in value.runs where run.inlinePresentationIntent?.contains(.code) == true {
            value[run.range].font = .system(size: 13, weight: .medium, design: .monospaced)
            value[run.range].foregroundColor = Desk.text
        }
        for run in value.runs where run.link != nil { value[run.range].link = nil }
        return Text(value)
    }

    private func detailSection(_ part: Section) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(part.title).font(.system(size: 16.5, weight: .semibold))
            if !part.text.isEmpty {
                rich(part.text).font(.system(size: 14.5)).foregroundStyle(Desk.text.opacity(0.86)).lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !part.points.isEmpty {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(Array(part.points.enumerated()), id: \.offset) { number, point in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            if part.numbered {
                                Text("\(number + 1)").font(.system(size: 11.5, weight: .bold).monospacedDigit()).foregroundStyle(Desk.accent)
                                    .frame(width: 20, height: 20).background(Desk.accent.opacity(0.13), in: Circle())
                                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                            } else {
                                Circle().fill(Desk.dim).frame(width: 4.5, height: 4.5)
                                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }.frame(width: 20)
                            }
                            rich(point).font(.system(size: 14.5)).foregroundStyle(Desk.text.opacity(0.86)).lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            if let caution = part.caution {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 12.5)).foregroundStyle(Desk.warning).padding(.top, 2)
                    Text(caution).font(.system(size: 13.5)).foregroundStyle(Desk.text.opacity(0.88)).lineSpacing(3.5)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(14)
                .background(Desk.warning.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.warning.opacity(0.22)) }
            }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.dim).padding(.leading, 2)
            content()
        }
    }

    private func pager(_ target: Entry, label: String, leading: Bool) -> some View {
        Button { open(target.key) } label: {
            VStack(alignment: leading ? .leading : .trailing, spacing: 4) {
                Text(label).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                HStack(spacing: 5) {
                    if leading { Image(systemName: "chevron.left").font(.system(size: 10, weight: .semibold)) }
                    Text(target.word).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                    if !leading { Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)) }
                }
                .foregroundStyle(Desk.text)
            }
            .frame(maxWidth: .infinity, alignment: leading ? .leading : .trailing)
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
    }
}
