---
name: prose
description: >-
  Write and repair prose in German and English so it is free of errors and does
  not read as machine-written. Holds one opinionated style: no em dashes
  anywhere, the spaced en dash kept as the German Gedankenstrich but capped,
  emoji as literal labels on vault-note headings only and never in body text,
  DIN 5008 typography in German, American spelling in English. Bundles a checker
  that masks the markdown and runs LanguageTool when a backend is chosen, so
  correctness is verified rather than claimed. Use this whenever text is being
  produced or edited for a human reader: notes, daily notes, documentation,
  READMEs, mails, report entries, the body of a commit message, comments in
  source files, or when the user pastes text and asks to clean it up, proofread
  it, fix the German, kill the em dashes, or make it sound less like AI. Use it
  even when the request says nothing about style, because output otherwise
  drifts straight back to em dashes and machine rhythm.
license: MIT
metadata:
  languages: de, en
---

# Prose

Two jobs, same rules. To compose, write the text, verify it, and hand it over.
To repair, verify first, read what came back, fix it, and verify again.

The order matters in both directions. Composing without verifying means
shipping em dashes you did not notice writing. Repairing without verifying
first means guessing at what is wrong.

## The loop

Nothing is finished until the checker has run on the actual saved text and you
have read its output.

```bash
"${CLAUDE_SKILL_DIR}/bin/prose-check" path/to/file.md
```

If `${CLAUDE_SKILL_DIR}` above was not filled in, the checker is
`bin/prose-check` in the folder that holds this file (`bin/prose-check.exe` on
Windows).

**When the binary is missing**, after a fresh install or a plugin update (an
update lands in a new folder), run `/prose:setup`, or the `install` script
beside this file (`install.ps1` on Windows). The script reads the version from
the plugin manifest two folders up; a copied folder has none, so set
`PROSE_VERSION` to the release to install: a release tag of
`github.com/nemesis398/prose` without its `v`.
Until the checker has run, the text is unchecked: say so, and never report it
as checked.

Useful flags: `--no-lt` skips LanguageTool and runs the rule pass only,
`--picky` turns on LanguageTool's formal-text rules for something that has to
be correct in front of other people, `--json` for parsing, `--stdin` for text
that is not in a file yet, `--strict` to fail on warnings too, `--selftest` to
see the settings and which backend answers.

Exit 0 means clean, 1 means an error was found. **Exit 2 means the check did
not run, never that the text is clean.** Read the line it printed:

- It names the settings file: the file is broken. Pass on what it says.
  `/prose:setup` repairs a wrong backend, server, username, rbw item or
  language rule. A file that is not valid JSON, or a wrong-typed key that
  setup does not write, such as `ignoreWords`, has to be fixed by hand.
- It says LanguageTool did not run and names what is missing, such as the
  Premium account or key: run again with `--no-lt`, which still checks
  everything else, and say that LanguageTool did not run.
- It names a backend and an HTTP status: the configured LanguageTool refused
  or did not answer. Say so. No other backend stands in for it.
- It names an input: `not a file: PATH`, `PATH is not UTF-8` (or `<stdin> is
  not UTF-8`) or `cannot read PATH`. The run stops before it checks anything,
  even when only one of several inputs is at fault, so no input was checked.
  Correct the path or the encoding, and run again.
- It is a usage error: an unknown option, a missing or wrong `--lang` value, or
  no file at all (that prints the usage text). Correct the command line. No
  text was checked.

**`LanguageTool is off` in the report means grammar was not checked.** No
backend is chosen, so nothing left the machine: the rules ran, and English
spelling was checked by hunspell at most, when it is installed. Report that
instead of a clean text, and point at `/prose:setup` to choose a backend.

`--json` prints one object per file, with that file's findings nested under
`findings`. Flatten it with
`[x for f in json.load(sys.stdin) for x in f['findings']]` and index
`x['line']` directly. A filter over the top level matches nothing, and `.get`
lets that pass, so it reports a clean zero for a file with 16 errors.

Fix every `error`. Read every `warning` and decide, because some of them are
judgment calls the checker leaves open on purpose. Then run it again, and
report what the final run said instead of asserting the text is clean.

Most rule names explain themselves, and a few need a word. `AI-ARTIFACT` is an
error and reads the raw text, links included: it finds what a chat tool left
behind, such as `utm_source=chatgpt.com` or `oaicite`. `AI-PHRASE`, `AI-PAIR`
(a contrast split across one sentence, `not only … but`), `AI-VOCAB` (three or
more listed words in one paragraph), `CHAT-RESIDUE` and `DE-IN-YEAR` are
warnings; a real mail may well end with `let me know if`. A `note` is a style
measurement: `STYLE-SENTENCE-UNIFORM`, `STYLE-LIST-LABELS` and
`DE-HEADING-CASE`. Notes never fail a run, even under `--strict`. Read each one
and weigh it against the text in front of you.

One error is not about the text at all. `LT-CHUNK-FAILED` means part of the
document was never checked, usually a rate limit or a network problem. Re-run
it, and never report a clean result from a run containing it: the unchecked
stretch is precisely where an error would go unnoticed.

A huge count is a reason to read before fixing. When one rule fires hundreds
of times in one or two files, check whether the findings cluster inside
markup (links, HTML, inline CSS). Such a cluster is a masking bug in the
checker. Five of them once invented 654 of 890 errors, and obeying them would
have rewritten CSS to `17 px` and broken two diagrams.

The checker covers the mechanical layer and measures a little of the rest. It
cannot tell you that a paragraph restates itself or that every bullet has the
same shape, so a clean run is where the reading starts.

## Dashes

**The em dash `—` is never correct here**, in either language, in headings, in
tables, in commit messages, in comments. Readers take it as a sign of generated
text, and for Claude they are right: when The Economist counted em dashes,
Claude was the one current model that used more of them than human writers do.

**German keeps the spaced en dash ` – `.** It is the correct Gedankenstrich,
and careful German writers already use it. It is capped at roughly one per 200
words, and the checker reports the density for the document as a whole. The
cap exists because the character was never the problem. The problem is
reaching for the same move every third sentence, so the dash stops being a
device and becomes the default rhythm.

**English restructures**, and the period is only one way to do it. Reach for a
semicolon, a parenthesis, a colon or a subordinate clause just as often. Prose made of periods and commas alone, in sentences of 8 to 20
words, is what a model writes once its dashes are taken away; that is the 2026
pattern, and `STYLE-SENTENCE-UNIFORM` notes it.

```text
bad     Umami runs locally — no data protection agreement needed.
good    Umami runs locally, so no data protection agreement is needed.
good    Umami runs locally; it needs no data protection agreement.
good    Because Umami runs locally, it needs no data protection agreement.

bad     Umami läuft lokal — kein AVV nötig.
good    Umami läuft lokal – kein AVV nötig.
```

Ranges keep the unspaced en dash in both languages: `2020–2024`, `10–40 %`,
`Mittel–hoch`, `S. 341–356`.

## Emoji

Emoji label headings in vault notes and appear nowhere else. READMEs,
documentation and anything published get none: the English and the German
Wikipedia both list emoji headings as a sign of generated text, and the readers
of a published page apply that list.

In a note, an emoji works as a landmark the eye finds while scrolling.
Generated text scatters them as decoration, and these rules keep the two apart.

- One per heading, as the first character, single space after.
- Literal, matched to the content. `🍪` for the cookie banner, `🐞` for error
  tracking, `📊` for analytics, `🏫` for school. Never `🚀` for getting
  started, never `✨` for features, never `🎯` for goals.
- Only on headings a reader scans for. Sub-headings that exist as internal
  scaffolding get none.
- Never the same emoji twice in one document. A landmark that repeats stops
  being one.
- None in body text, tables or bullets.

```text
## 📊 Analytics          section anchor, gets one
### Vergleich            internal scaffolding, none
#### 🍪 Cookie-Banner    scan target, gets one
##### Empfehlung         internal, none
```

The exception is a document that already runs a legend, the way a reference
note may mark its rows with the same few emoji throughout. Follow the
convention already in the file instead of stripping it. The checker recognizes
this: an emoji that repeats, or that also labels a heading, is reported as a
legend and left alone.

## Heading case

In English, **Title Case for the note's name and its `#` heading, sentence
case for every heading inside it.** Proper nouns keep their capitals either
way, which is why `## ☁️ Tier 2: restic to B2 Cloud Storage` is already
correct: `restic` is lowercase because that is the tool's name, and Backblaze
sells a product actually called B2 Cloud Storage.

```text
Backup Plan.md                          filename, Title Case
# Backup Plan                           H1, Title Case
## 🔢 3-2-1 in one paragraph            H2, sentence case
## 🧪 Open: none of this is restore-tested
```

German capitalizes nouns anyway, so a German heading mostly goes wrong when it
copies English Title Case: `Die 5 Besten Tipps Für Mehr Zeit`.
`DE-HEADING-CASE` notes a capitalized article, conjunction or preposition after
the first word.

The English rule stays out of the checker. Telling a wrongly capitalized
heading from a run of proper nouns needs judgment the checker does not have,
and a rule that fires on `Proxmox Backup Server` would be worse than no rule.

## Voice

The checker measures some of this and enforces none of it, and it is where the
actual work is. A banned-word list produces text that dodges the words and
keeps the tic, because the tell is structural.

**Vary sentence length on purpose**, in both directions. Uniform length gives
generated prose away sooner than any word on a list, because every sentence
gets written to the same target. A four-word sentence after a thirty-word one
is what a person sounds like, and the long sentence counts as much as the
short one: a page of short punchy lines is just as uniform.

**Commit to a sentence before writing it.** The dash habit is a symptom: the
sentence finished, something else occurred to the writer, and a dash glued it
on. Decide what the sentence is about first, then the punctuation follows.

**Delete the sentence that restates the paragraph.** Sections that end by
summarizing themselves add length and no information. If the point was made,
it was made.

**Let bullets be ragged.** If every bullet has the same length and the same
grammatical shape, it was generated instead of observed. Real notes have a
two-word bullet next to a three-line one, because reality is uneven. A list
whose items all open with a bold label and a colon (`**Speed:** fast`) is the
formatting tell of current models; `STYLE-LIST-LABELS` notes it. Write those
items as plain sentences.

**Bold marks a landmark.** More than roughly one bold phrase per paragraph and
nothing stands out any more.

**Count before you list.** The rule of three is real, and reaching for it every
time is a tell. Some lists hold two things; others hold five.

**Say the thing instead of announcing it.** Cut `let's look at the options`
and give the options. Cut `it's worth noting` and note it.

**Prefer the verb to the noun**, especially in German. `Wir migrieren am
Freitag` beats `Die Durchführung der Migration erfolgt am Freitag`.

**Name who does it.** Passive hides the actor, and in a work note the actor is
usually the useful part.

**Be concrete.** Numbers, names and dates instead of "significant" and
"umfangreich". The register to match looks like this: `2–4 h`, `5.000
Fehler/Monat`, `ab 35 €/Monat`, `14 Monate Aufbewahrung`.

The English and German Wikipedia keep lists of the patterns their editors find
in generated articles. These are the current ones, as of October 2026:

| Pattern | English | Deutsch |
| --- | --- | --- |
| Puffed-up significance | `marks a pivotal moment for the project` | `markiert einen Meilenstein für das Projekt` |
| Copula avoidance | `The file serves as a cache.` | `Die Datei dient als Cache.` |
| Vague attribution | `Experts agree that backups matter.` | `Experten sind sich einig, dass Backups zählen.` |
| Vague connection | `This reflects broader trends in hosting.` | `Das steht im Kontext größerer Entwicklungen.` |
| Trailing participle clause | `The job runs nightly, ensuring fresh data.` | `Der Job läuft nachts, wodurch die Daten aktuell bleiben.` |
| Hedging about sources | `Based on available information, it shipped in 2019.` | `Nach verfügbaren Informationen erschien es 2019.` |
| Reversed contrast | `Rather than a library, it is a framework.` | `Statt einer Bibliothek ist es ein Framework.` |
| Fragment plus answer | `The result? A faster build.` | `Das Ergebnis? Ein schnellerer Build.` |
| Challenges and outlook | `Despite these challenges, the future looks bright.` | `Trotz aller Herausforderungen bleibt die Zukunft spannend.` |
| Synonym rotation | `the tool … the utility … the solution` | `das Tool … die Anwendung … die Lösung` |

Each has a plain repair. Write `is` where the copula fits, name the source or
drop the claim, say how two things connect or leave the connection out, and end
where the facts end. Synonym rotation is hard to unlearn for German writers,
because school teaches it as good style in the Aufsatz. A note repeats the
noun: a reader who meets `die Anwendung` after `das Tool` looks for a second
program.

The same goes for the shape of a note: terse, decision-first, tables for
comparisons, bold on the decision itself, `→` for something superseded. Do not
inflate a note into an essay.

## Your own tics

As of Claude Opus 5, December 2026. Graphite's study of AI tells and slhck's
notes on Claude's prose name these, and a reader who knows Claude spots them
before any dash:

- `deliberate` and `steady` as praise for anything at all
- `what comes next`, `rather than merely`, `every single`, `matters more than`
  and `the single most`
- `less like a X and more like a Y`
- openers: `Honest caveat:`, `The one thing you need to …`,
  `here's the smoking gun`
- stacked noun jargon, `drift-detection gate` or `failure-surface budget`, where
  a clause would say what happens

`AI-PHRASE` and `AI-VOCAB` catch some of them. The list churns with every model
release, and it gets rechecked then.

## What is not a tell

Perfect grammar is no tell. Neither is a formal word, a single `moreover`, or
one word from the lists above; careful people write all of them. The signal is
density, the same moves again and again through a whole text. Roughening a
text so it looks human (a planted typo, a dropped comma, slang it does not
need) is a failure of its own, and the reader pays for it.

## Language

Pick the language from the text and the reader; the language of the
conversation has no say. An existing text stays in its own language, with a
language rule or without one.

Before writing, run `"${CLAUDE_SKILL_DIR}/bin/prose-check" --rules` and follow
the language rule it prints: which language a text is written in, and when a
German reader gets `Sie`. Without a rule, write new text in the language of the
request, and address a German reader with lowercase `du`, held consistently
through a document.

If `--rules` exits 2, or the binary is missing, the rule was not read. For a
missing binary, run `/prose:setup` or the `install` script, as under
[The loop](#the-loop). For exit 2, the line it printed names the settings file;
`/prose:setup` repairs a wrong `languageRule`, and the list above says which
other faults it cannot. Do not guess a rule. Write as you would without one,
and tell the user that their rule was not applied.

Mixed files are normal and correct. English headings over German prose in one
note is a real pattern, so leave the mixture alone. The checker detects
language per paragraph and sends each stretch to LanguageTool under its own
language.

English is **American** spelling: `organize`, `behavior`, `color`, `center`.

## References

Load these when the work is actually in that language. They carry the detail
that does not belong in this file.

- `references/german.md` for German. Komma rules that matter, `das`/`dass`,
  `ss`/`ß`, Groß- und Kleinschreibung, Komposita and the Deppenleerzeichen,
  numbers and units per DIN 5008, quotation marks, calques from English, the
  elevated register, and the German phrasings that read as machine-written.
- `references/english.md` for English. The dash policy in detail, the
  structural AI tells, and a section on German interference errors that
  survive proofreading because they are real English words. Read this one even
  when the English looks fine, because that is exactly when those slip through.
- `references/languagetool.md` for the checker's settings file, its backends
  and key sources, self-hosting, and what to do when it will not connect.

## Scope

This governs prose written for a human reader. It applies to files, to the body
of a commit message, and to comments and identifiers in source.

In source files, apply the spelling and dash rules and nothing else. The emoji
convention and the register guidance apply to documents only. For the shape of
a commit message, `conventional-commits` decides; this skill only makes the
prose inside it correct.

It does not govern chat replies.
