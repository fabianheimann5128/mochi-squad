# VOICE.md — write like a person, tell a story

The words carry the site as much as the design. They must read like a good writer who knows the business wrote them
— never like a model. Read every text aloud before it goes in; if it sounds like an ad or a machine, rewrite it.

## The tells of AI copy (never use them)

| Tell | Example | Why it fails |
|---|---|---|
| **Staccato chains** | „Mehl. Wasser. Zeit.“ · „Ehrlich. Regional. Gut.“ · "Fast. Simple. Yours." | The most common AI device. Three one-word sentences pretend to be poetry and say nothing. |
| **"Not X, but Y" / "Kein X. Kein Y."** | „Nicht einfach Brot, sondern Handwerk.“ · „Kein Schnickschnack. Keine Kompromisse.“ · "It's not just coffee, it's a ritual." | A fake contrast against something nobody claimed. |
| **Mini-question + answer** | „Das Geheimnis? Zeit.“ · „Der Unterschied? Sie schmecken ihn.“ · "The result? Pure magic." | A tic, not a thought. |
| **Dash cascades** | „Gebacken – mit Liebe – für Sie.“ | Dashes as dramatic pauses everywhere. One dash per page is plenty. |
| **Triads by reflex** | „schnell, einfach und zuverlässig“ | Three adjectives because three sounds complete. Say the one that matters. |
| **Invitation formulas** | „Tauchen Sie ein in …“, „Entdecken Sie …“, „Erleben Sie …“, „Willkommen in der Welt von …“, „wo Tradition auf Moderne trifft“, "Discover", "Step into", "Where X meets Y" | Empty movement words. |
| **Inflated adjectives** | „einzigartig“, „unvergleichlich“, „mit Leidenschaft“, „liebevoll handgemacht“ | Claimed, not shown. |
| **Summary closers** | „Kurz gesagt: …“, „Am Ende zählt …“ | The reader got it already. |
| **Emoji and exclamation marks** in body text | „Jetzt bestellen! 🥖“ | Shouting. |
| **The joined-clause tic** | „Um sieben schließen wir auf, und das Brot …“ · „…gemacht, und ab dann …“ · „…Teig, und gebacken wird …“ | When the obvious tells are banned, models fall back to building every sentence as „A, und B“. Read aloud it is a drone. |
| **Comma splices** | „Eine Mail genügt, am Telefon erreichst du uns …“ | Two sentences glued with a comma. Make it two sentences or join them properly. |
| **Copied example lines** | any sentence from the tables in this file | They are examples of a *kind* of sentence; reused, they make every site sound the same. |

`slop_check.py` flags staccato chains, "nicht nur … sondern", mini-questions, dash cascades and the formulas above.

## What to do instead

1. **Tell the page as one story.** Each section is a scene in order: where you arrive (the place, the smell, the
   first impression) → what happens here (the craft, step by step, with real numbers from the brief) → who does it
   (names, how they started) → what you get (the products, the course) → how to get it (the main action). The visitor
   should feel carried from section to section, not handed a list.
2. **Show with concrete detail from the facts.** Not „hochwertige Zutaten“ but „Mehl aus einer Mühle in Brandenburg,
   Wasser, Salz und 48 Stunden“. Use the user's facts; never invent sensory details that imply facts (a
   „knisternder Holzofen“ when the brief says stone oven).
3. **Vary the rhythm and the build.** Mostly flowing sentences of 8–22 words; now and then a short one for weight,
   never three short ones in a row. Vary how sentences are built: start some with the time, the place or the object
   („Um sieben …“, „Im Steinofen …“), use a relative clause, a colon, a question that is a real question. At most one
   „, und“ join per paragraph. Read it aloud: it should breathe like speech.
3b. **Scenes, not summaries.** Each section gets one concrete moment the visitor can picture, built only from facts
   in the brief: what happens at a time, in a place, with a thing (the door opening at seven, the dough in its tub on
   the first evening, the loaf leaving the stone oven). When the facts are thin, write less and let the image carry
   the section; never pad with general truths about bread, time or craft.
4. **Verbs over adjectives.** „Der Teig ruht zwei Nächte“ instead of „unser langsam gereifter Teig“.
5. **Headlines are sentences with a thought**, not slogans: „Unser Brot braucht zwei Tage. Ihr Frühstück nicht.“
   is fine (one clear contrast, earned by the facts); „Brot. Zeit. Liebe.“ is not.
6. **The business's own voice.** Use the tone the brief names (warm, direct, dry humour …): one dry line per
   section at most, never a joke per sentence. Keep du/Sie consistent.
7. **Specific calls to action.** „Brot für Samstag vorbestellen“, „Platz im Sauerteig-Kurs anfragen“.
8. **German typography.** „Anführungszeichen“, Gedankenstrich only where a real break is needed, 7–18 Uhr with en
   dash, numbers as digits for facts (48 Stunden, 79 €).

## Before / after

These are examples from other trades on purpose. Never copy a line from here into a site; write the business's own.

| Before (AI) | After (a person) |
|---|---|
| „Rad. Werkstatt. Leidenschaft.“ | „Wer bis neun Uhr sein Rad bringt, fährt abends damit nach Hause.“ |
| „Nicht einfach ein Friseur – ein Ort zum Ankommen.“ | „Am Fenster steht ein Stuhl von 1962, und auf dem sitzt man bei uns zuerst.“ |
| „Das Geheimnis? Geduld.“ | „Ein Maßanzug braucht drei Anproben. Bei der zweiten sieht man zum ersten Mal, wie er fällt.“ |
| „Entdecken Sie unsere handverlesenen Weine.“ | „Achtzig Weine im Regal, fast alle von Winzern, die wir einmal besucht haben.“ |
| "Elevate your mornings. Taste the difference." | "The first espresso goes out at 6:40, before the trams get busy." |
