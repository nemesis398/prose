package prose_tests

import "core:strings"
import "core:testing"
import prose "../src"

// sentences_of returns one paragraph of sentences with the given word counts.
// The caller frees the result.
@(private = "file")
sentences_of :: proc(lengths: []int) -> string {
	b := strings.builder_make()
	for n, i in lengths {
		if i > 0 {
			strings.write_byte(&b, ' ')
		}
		for w in 0 ..< n {
			if w > 0 {
				strings.write_byte(&b, ' ')
			}
			strings.write_string(&b, "word")
		}
		strings.write_byte(&b, '.')
	}
	return strings.to_string(b)
}

// repeated returns `line` `n` times, each ending in a newline.
@(private = "file")
repeated :: proc(line: string, n: int) -> string {
	b := strings.builder_make()
	for _ in 0 ..< n {
		strings.write_string(&b, line)
		strings.write_byte(&b, '\n')
	}
	return strings.to_string(b)
}

// rule_hits counts the findings of `rule` in `text` and returns a copy of
// the first one's message, which the caller frees.
@(private = "file")
rule_hits :: proc(t: ^testing.T, text, lang, rule: string) -> (hits: int, message: string) {
	result, err := prose.check_text(text, {lang = lang})
	defer prose.file_result_destroy(&result)
	testing.expect_value(t, err.message, "")
	for f in result.findings {
		if f.rule == rule {
			if hits == 0 {
				message = strings.clone(f.message)
			}
			hits += 1
		}
	}
	return
}

@(private = "file")
Style_Case :: struct {
	what, lang, text, rule: string,
	hits, line, col:        int,
}

@(test)
uniform_sentences_are_a_note_once_per_document :: proc(t: ^testing.T) {
	ten := [12]int{10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10}
	varied := [12]int{3, 31, 7, 18, 2, 25, 9, 40, 5, 12, 22, 4}
	five := [5]int{10, 10, 10, 10, 10}
	uniform := sentences_of(ten[:])
	defer delete(uniform)
	mixed := sentences_of(varied[:])
	defer delete(mixed)
	short := sentences_of(five[:])
	defer delete(short)
	two := strings.concatenate({"# Title\n\n", uniform, "\n\n", uniform, "\n"})
	defer delete(two)
	table := repeated("| The team moved the files to the new server today. | ok |", 20)
	defer delete(table)
	items := repeated("- The team moved the files to the new server today.", 12)
	defer delete(items)
	headings := repeated("## The team moved the files to the new server today.\n", 12)
	defer delete(headings)
	code := strings.concatenate({"Intro.\n\n```\n", uniform, "\n```\n"})
	defer delete(code)

	cases := [?]Style_Case {
		{"12 sentences of 10 words", "en", uniform, "STYLE-SENTENCE-UNIFORM", 1, 1, 1},
		{"varied lengths", "en", mixed, "STYLE-SENTENCE-UNIFORM", 0, 0, 0},
		{"5 sentences", "en", short, "STYLE-SENTENCE-UNIFORM", 0, 0, 0},
		{"two uniform paragraphs, one note", "en", two, "STYLE-SENTENCE-UNIFORM", 1, 3, 1},
		{"a 20-row table", "en", table, "STYLE-SENTENCE-UNIFORM", 0, 0, 0},
		{"12 list items", "en", items, "STYLE-SENTENCE-UNIFORM", 0, 0, 0},
		{"12 headings", "en", headings, "STYLE-SENTENCE-UNIFORM", 0, 0, 0},
		{"a code block", "en", code, "STYLE-SENTENCE-UNIFORM", 0, 0, 0},
	}
	run_style_cases(t, cases[:])

	_, message := rule_hits(t, uniform, "en", "STYLE-SENTENCE-UNIFORM")
	defer delete(message)
	for want in ([?]string{"12 sentences", "10.0 words", "0.00", "100 %"}) {
		testing.expectf(t, strings.contains(message, want), "message %q lacks %q", message, want)
	}
}

// Six sentences of 8 to 20 words, each with abbreviations whose periods do
// not end it. Split at those periods they would be 22 sentences.
@(private = "file")
ABBREVIATED :: "The new results were checked last week by Dr. Smith and the whole team before the board met. " +
	"Prof. White asked for a second review of the numbers, e.g. the costs of the new server. " +
	"Wir prüfen z. B. die Kosten der neuen Server und die Laufzeit der alten Verträge im Team. " +
	"The meeting with Mr. Jones and Mrs. Brown moved to the office on St. James Street in May. " +
	"The budget, i.e. the money for the year, stays the same as last year vs. the old plan. " +
	"Die Liste nennt u. a. Raum Nr. 4 bzw. Raum Nr. 5, d. h. ca. zehn Plätze usw. im Haus."

@(test)
abbreviations_quotes_and_setext_headings_are_no_sentences :: proc(t: ^testing.T) {
	ten := [6]int{10, 10, 10, 10, 10, 10}
	plain := sentences_of(ten[:])
	defer delete(plain)
	twelve := strings.concatenate({ABBREVIATED, " ", plain, "\n"})
	defer delete(twelve)
	quote := repeated("> The team moved the files to the new server today.", 12)
	defer delete(quote)
	equals := repeated("The team moved the files to the new server today.\n===\n", 12)
	defer delete(equals)
	dashes := repeated("The team moved the files to the new server today.\n---\n", 12)
	defer delete(dashes)

	cases := [?]Style_Case {
		{"six sentences with abbreviations", "en", ABBREVIATED + "\n", "STYLE-SENTENCE-UNIFORM", 0, 0, 0},
		{"twelve sentences, six with abbreviations", "en", twelve, "STYLE-SENTENCE-UNIFORM", 1, 1, 1},
		{"a block quote", "en", quote, "STYLE-SENTENCE-UNIFORM", 0, 0, 0},
		{"setext headings with ===", "en", equals, "STYLE-SENTENCE-UNIFORM", 0, 0, 0},
		{"setext headings with ---", "en", dashes, "STYLE-SENTENCE-UNIFORM", 0, 0, 0},
	}
	run_style_cases(t, cases[:])

	_, message := rule_hits(t, twelve, "en", "STYLE-SENTENCE-UNIFORM")
	defer delete(message)
	testing.expectf(t, strings.contains(message, "12 sentences"), "message %q does not count 12 sentences", message)
}

@(test)
label_lists_and_german_title_case_are_notes :: proc(t: ^testing.T) {
	cases := [?]Style_Case {
		{"three labeled items", "en", "- **Speed:** a\n- **Cost:** b\n- **Risk:** c\n", "STYLE-LIST-LABELS", 1, 1, 1},
		{"colon after the bold", "en", "Intro.\n\n1. **Speed**: a\n2. **Cost**: b\n3. **Risk**: c\n", "STYLE-LIST-LABELS", 1, 3, 1},
		{"one plain item", "en", "- **Speed:** a\n- **Cost:** b\n- Risk is c\n", "STYLE-LIST-LABELS", 0, 0, 0},
		{"two items", "en", "- **Speed:** a\n- **Cost:** b\n", "STYLE-LIST-LABELS", 0, 0, 0},
		{"bold without a colon", "en", "- **Speed** a\n- **Cost** b\n- **Risk** c\n", "STYLE-LIST-LABELS", 0, 0, 0},
		{"two lists", "en", "- **A:** a\n- **B:** b\n- **C:** c\n\nText.\n\n- **D:** d\n- **E:** e\n- **F:** f\n", "STYLE-LIST-LABELS", 2, 1, 1},
		{"nested plain items", "en", "- **A:** a\n  - plain\n- **B:** b\n- **C:** c\n", "STYLE-LIST-LABELS", 1, 1, 1},
		{"in a code block", "en", "Intro.\n\n```\n- **A:** a\n- **B:** b\n- **C:** c\n```\n", "STYLE-LIST-LABELS", 0, 0, 0},
		{"function word", "de", "## Die 5 Besten Tipps Für Mehr Zeit\n", "DE-HEADING-CASE", 1, 1, 23},
		{"after a colon", "de", "## Fazit: Die Lösung\n", "DE-HEADING-CASE", 0, 0, 0},
		{"proper name", "de", "## Die Deutsche Bahn im Test\n", "DE-HEADING-CASE", 0, 0, 0},
		{"after a number and a colon", "de", "## Schritt 3: Der Aufbau\n", "DE-HEADING-CASE", 0, 0, 0},
		{"after a chapter number", "de", "## Kapitel 2: Die Lösung\n", "DE-HEADING-CASE", 0, 0, 0},
		{"after a numbered step", "de", "## Kapitel 2. Der Anfang\n", "DE-HEADING-CASE", 0, 0, 0},
		{"once per heading", "de", "## Tipps Für Zeit Und Geld\n", "DE-HEADING-CASE", 1, 1, 10},
		{"English heading", "auto", "## Tips For More Time\n\nThis note collects the tips the team gathered for the week and keeps them short.\n", "DE-HEADING-CASE", 0, 0, 0},
		{"German heading, auto", "auto", "## Tipps Für Mehr Zeit\n\nDiese Notiz sammelt die Tipps, die wir im Team für die Woche gesammelt haben.\n", "DE-HEADING-CASE", 1, 1, 10},
		{"code heading", "de", "```\n## Tipps Für Zeit\n```\n", "DE-HEADING-CASE", 0, 0, 0},
	}
	run_style_cases(t, cases[:])

	_, message := rule_hits(t, "## Die 5 Besten Tipps Für Mehr Zeit\n", "de", "DE-HEADING-CASE")
	defer delete(message)
	testing.expectf(t, strings.contains(message, "Für"), "message %q does not name the word", message)
}

@(private = "file")
run_style_cases :: proc(t: ^testing.T, cases: []Style_Case) {
	for c in cases {
		result, err := prose.check_text(c.text, {lang = c.lang})
		defer prose.file_result_destroy(&result)
		testing.expect_value(t, err.message, "")
		hits, first := 0, -1
		for f, j in result.findings {
			if f.rule == c.rule {
				hits += 1
				if first < 0 {
					first = j
				}
			}
		}
		if !testing.expectf(t, hits == c.hits, "%s: %d %s findings, want %d", c.what, hits, c.rule, c.hits) {
			continue
		}
		if first >= 0 {
			f := result.findings[first]
			testing.expectf(t, f.line == c.line && f.col == c.col, "%s: %s at %d:%d, want %d:%d", c.what, c.rule, f.line, f.col, c.line, c.col)
			testing.expectf(t, f.severity == .Note, "%s: %s is %v, want a note", c.what, c.rule, f.severity)
		}
	}
}

// German abbreviations whose period ends no sentence. Split there, the
// twelve sentences would count eighteen.
@(test)
german_abbreviations_end_no_sentence :: proc(t: ^testing.T) {
	text :: "Wir prüfen ggf. die Kosten der neuen Server im Team. " +
		"Die Zahlen stehen im Bericht, vgl. die Tabelle auf Seite vier. " +
		"Wir verschieben evtl. das Treffen mit dem Team auf Mai. " +
		"Der Preis beträgt zehn Euro inkl. der Steuer für das Jahr. " +
		"Das Team prüft ggf. auch die alten Verträge im Haus. " +
		"Die Liste nennt evtl. noch weitere Räume im zweiten Stock. " +
		"Das Team zieht die Dateien heute auf den neuen Server. " +
		"Das Team zieht die Dateien morgen auf den alten Server. " +
		"Das Team prüft die Dateien heute auf dem neuen Server. " +
		"Das Team prüft die Dateien morgen auf dem alten Server. " +
		"Das Team löscht die Dateien heute auf dem neuen Server. " +
		"Das Team löscht die Dateien morgen auf dem alten Server.\n"
	hits, message := rule_hits(t, text, "de", "STYLE-SENTENCE-UNIFORM")
	defer delete(message)
	testing.expect_value(t, hits, 1)
	testing.expectf(t, strings.contains(message, "12 sentences"), "message %q does not count 12 sentences", message)
}
