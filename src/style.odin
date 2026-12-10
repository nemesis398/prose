package prose

import "core:math"
import "core:strings"
import "core:unicode"
import "core:unicode/utf8"

// The style measurements. Each is a note: it never fails a run, not even
// with --strict, because a measurement over a whole text is a hint to the
// writer and no proof of machine prose.

// STYLE-SENTENCE-UNIFORM needs this many prose sentences before it judges.
@(private = "file")
STYLE_MIN_SENTENCES :: 12

// Below this coefficient of variation the sentence lengths count as uniform.
@(private = "file")
STYLE_MAX_CV :: 0.40

// Above this share of sentences of 8 to 20 words they count as uniform too.
@(private = "file")
STYLE_MAX_MID_SHARE :: 0.80

// A list needs this many items, all with a bold label, for STYLE-LIST-LABELS.
@(private = "file")
STYLE_MIN_LIST_ITEMS :: 3

// The words DE-HEADING-CASE expects lower-case inside a German heading:
// articles, conjunctions and prepositions, which sentence case never
// capitalizes and English title case does.
@(private = "file", rodata)
DE_HEADING_LOWER := [?]string {
	"Der", "Die", "Das", "Den", "Dem", "Des", "Ein", "Eine", "Einen", "Einem", "Einer",
	"Und", "Oder", "Aber", "Für", "Mit", "Von", "Vom", "Zu", "Zum", "Zur", "Im", "In",
	"Am", "An", "Auf", "Aus", "Bei", "Nach", "Über", "Unter", "Ohne", "Gegen", "Bis",
	"Durch", "Als", "Wie",
}

@(private = "file")
Line_Kind :: enum {
	Blank,
	Heading,
	Item,
	Table,
	Code,
	Quote,
	Text,
}

// One source line: `start` up to `end` without the line break, `indent` the
// leading blanks, and `content` where a heading's text or an item's text
// starts.
@(private = "file")
Style_Line :: struct {
	start, end, indent, content: int,
	kind:                        Line_Kind,
}

// An open list of STYLE-LIST-LABELS: items at one indent.
@(private = "file")
Open_List :: struct {
	indent, first, items: int,
	labeled:              bool,
}

rule_style :: proc(r: ^Rules) {
	lines := style_lines(r)
	defer delete(lines, r.allocator)
	rule_sentence_uniform(r, lines)
	rule_list_labels(r, lines)
	rule_de_heading_case(r, lines)
}

// style_lines classifies every line of the source. A line inside a code
// block is code, whatever it looks like, and so is one with no letter or
// digit outside markup (a fence, a rule, frontmatter, a bare URL). A line
// opening with `>` is a block quote, and a line of text directly above a
// `===` or `---` underline is a heading.
@(private = "file")
style_lines :: proc(r: ^Rules) -> []Style_Line {
	src := r.src
	n := len(src)
	lines := make([]Style_Line, len(r.starts), r.allocator)
	for ls, k in r.starts {
		le := r.starts[k + 1] - 1 if k + 1 < len(r.starts) else n
		l := Style_Line{start = ls, end = le, kind = .Blank}
		i := ls
		for i < le && is_py_space(src[i]) {
			i += 1
		}
		l.indent = i - ls
		lines[k] = l
		if i == le {
			continue
		}
		if heading_is_code(r, i) {
			lines[k].kind = .Code
			continue
		}
		hashes := 0
		for ls + hashes < le && src[ls + hashes] == '#' {
			hashes += 1
		}
		if hashes >= 1 && hashes <= 6 && ls + hashes < le && (src[ls + hashes] == ' ' || src[ls + hashes] == '\t') {
			lines[k].kind = .Heading
			lines[k].content = skip_blanks(src, ls + hashes, le)
			continue
		}
		if (k + 1) in r.tables {
			lines[k].kind = .Table
			continue
		}
		if src[i] == '>' {
			lines[k].kind = .Quote
			continue
		}
		if c := item_content(src, i, le); c >= 0 {
			lines[k].kind = .Item
			lines[k].content = c
			continue
		}
		lines[k].kind = .Code
		for j in i ..< le {
			if !r.m.is_markup[j] && (unicode.is_letter(src[j]) || unicode.is_digit(src[j])) {
				lines[k].kind = .Text
				break
			}
		}
	}
	for k in 1 ..< len(lines) {
		if lines[k - 1].kind == .Text && setext_underline(src, lines[k]) {
			lines[k - 1].kind = .Heading
			lines[k - 1].content = lines[k - 1].start + lines[k - 1].indent
		}
	}
	return lines
}

// setext_underline is true when the line is a run of `=` or of `-`, at most
// three blanks in, with nothing but blanks after it.
@(private = "file")
setext_underline :: proc(src: []rune, l: Style_Line) -> bool {
	i := l.start + l.indent
	if l.indent > 3 || i >= l.end || (src[i] != '=' && src[i] != '-') {
		return false
	}
	mark := src[i]
	for i < l.end && src[i] == mark {
		i += 1
	}
	return skip_blanks(src, i, l.end) == l.end
}

@(private = "file")
skip_blanks :: proc(src: []rune, i, end: int) -> int {
	i := i
	for i < end && (src[i] == ' ' || src[i] == '\t') {
		i += 1
	}
	return i
}

// item_content is where the text of a list item starts when a list marker
// (`-`, `*`, `+`, or up to nine digits and `.` or `)`) and a blank start at
// `i`, else -1.
@(private = "file")
item_content :: proc(src: []rune, i, end: int) -> int {
	j := i
	switch src[i] {
	case '-', '*', '+':
		j = i + 1
	case '0' ..= '9':
		for j < end && j - i < 9 && src[j] >= '0' && src[j] <= '9' {
			j += 1
		}
		if j >= end || (src[j] != '.' && src[j] != ')') {
			return -1
		}
		j += 1
	case:
		return -1
	}
	if j >= end || (src[j] != ' ' && src[j] != '\t') {
		return -1
	}
	return skip_blanks(src, j, end)
}

// ---------------------------------------------------------------------------
// STYLE-SENTENCE-UNIFORM.
// ---------------------------------------------------------------------------

// rule_sentence_uniform measures the sentences of the prose paragraphs:
// lines of text outside headings, list items with their continuation lines,
// tables and code. A sentence ends at `.`, `!` or `?` outside markup that is
// followed, after any closing quotes or brackets, by white space or the end
// of the paragraph. Its words are the white-space separated tokens that hold
// a letter or a digit.
@(private = "file")
rule_sentence_uniform :: proc(r: ^Rules, lines: []Style_Line) {
	src := r.src
	counts := make([dynamic]int, r.allocator)
	defer delete(counts)
	first := -1
	words := 0
	flush :: proc(counts: ^[dynamic]int, words: ^int) {
		if words^ > 0 {
			append(counts, words^)
		}
		words^ = 0
	}

	in_list, after_blank := false, true
	for l in lines {
		switch l.kind {
		case .Blank:
			flush(&counts, &words)
		case .Item:
			flush(&counts, &words)
			in_list = true
		case .Heading:
			flush(&counts, &words)
			in_list = false
		case .Table, .Code, .Quote:
			flush(&counts, &words)
		case .Text:
			if in_list && (l.indent > 0 || !after_blank) {
				break
			}
			in_list = false
			in_token, has_alnum, ends := false, false, false
			token := l.start
			for i in l.start ..= l.end {
				if i == l.end || is_py_space(src[i]) {
					if in_token && has_alnum {
						words += 1
					}
					if in_token && ends {
						flush(&counts, &words)
					}
					in_token, ends = false, false
					continue
				}
				c := src[i]
				if !in_token {
					in_token, has_alnum, token = true, false, i
				}
				if unicode.is_letter(c) || unicode.is_digit(c) {
					has_alnum = true
					if first < 0 {
						first = i
					}
				}
				if (c == '.' || c == '!' || c == '?') && !r.m.is_markup[i] {
					j := i + 1
					for j < l.end && (r.m.is_markup[j] || is_closer(src[j])) {
						j += 1
					}
					ends = (j == l.end || is_py_space(src[j])) && !(c == '.' && abbreviated(src, token, i))
				}
			}
		}
		after_blank = l.kind == .Blank
	}
	flush(&counts, &words)

	n := len(counts)
	if n < STYLE_MIN_SENTENCES {
		return
	}
	sum, mid := 0, 0
	for c in counts {
		sum += c
		if c >= 8 && c <= 20 {
			mid += 1
		}
	}
	mean := f64(sum) / f64(n)
	variance := 0.0
	for c in counts {
		d := f64(c) - mean
		variance += d * d
	}
	cv := math.sqrt(variance / f64(n)) / mean
	share := f64(mid) / f64(n)
	if cv >= STYLE_MAX_CV && share <= STYLE_MAX_MID_SHARE {
		return
	}
	add(
		r,
		first,
		.Note,
		"STYLE-SENTENCE-UNIFORM",
		msgf(
			r,
			"%d sentences average %.1f words, with a coefficient of variation of %.2f and %d %% of them 8 to 20 words long. Prose this even in length reads as machine rhythm.",
			n,
			mean,
			cv,
			int(math.round(share * 100)),
		),
		"vary the length: a few short sentences, a few long ones",
	)
}

// The abbreviations whose period ends no sentence, lower-case and without
// their periods. Those of single letters (`e.g.`, `z. B.`, `d. h.`) need no
// entry: a period after a single letter never ends a sentence.
@(private = "file", rodata)
SENTENCE_ABBREVIATIONS := [?]string {
	"dr", "mr", "mrs", "ms", "prof", "st", "nr", "bzw", "usw", "ca", "etc", "vs",
	"ggf", "vgl", "evtl", "inkl",
}

// abbreviated is true when the period at `dot` closes a single letter or a
// known abbreviation: the letters right before it, back to the token start
// at `token` or to a non-letter.
@(private = "file")
abbreviated :: proc(src: []rune, token, dot: int) -> bool {
	k := dot
	for k > token && unicode.is_letter(src[k - 1]) {
		k -= 1
	}
	n := dot - k
	if n == 1 {
		return true
	}
	outer: for a in SENTENCE_ABBREVIATIONS {
		if len(a) != n {
			continue
		}
		for c, j in a {
			if unicode.to_lower(src[k + j]) != c {
				continue outer
			}
		}
		return true
	}
	return false
}

// is_closer is a mark that may stand between the end of a sentence and the
// white space after it.
@(private = "file")
is_closer :: proc(c: rune) -> bool {
	switch c {
	case '"', '\'', ')', ']', '“', '”', '’', '»', '«', '›':
		return true
	}
	return false
}

// ---------------------------------------------------------------------------
// STYLE-LIST-LABELS.
// ---------------------------------------------------------------------------

// rule_list_labels reports a list of three or more items that all open with
// a bold label ending in a colon. A list is the items at one indent; a
// nested list is a list of its own, and text at or left of the marker after
// a blank line, a heading, a table or code at the margin ends it.
@(private = "file")
rule_list_labels :: proc(r: ^Rules, lines: []Style_Line) {
	stack := make([dynamic]Open_List, r.allocator)
	defer delete(stack)
	close :: proc(r: ^Rules, stack: ^[dynamic]Open_List, indent: int) {
		for len(stack) > 0 && stack[len(stack) - 1].indent >= indent {
			l := pop(stack)
			if l.items >= STYLE_MIN_LIST_ITEMS && l.labeled {
				add(
					r,
					l.first,
					.Note,
					"STYLE-LIST-LABELS",
					msgf(
						r,
						"All %d items of this list open with a bold label and a colon. A stack of labeled fragments reads as a generated summary.",
						l.items,
					),
					"write some items as sentences, or make the list a paragraph",
				)
			}
		}
	}

	after_blank := true
	for l in lines {
		switch l.kind {
		case .Blank:
		case .Item:
			close(r, &stack, l.indent + 1)
			labeled := bold_label(r.src, l.content, l.end)
			if len(stack) > 0 && stack[len(stack) - 1].indent == l.indent {
				top := &stack[len(stack) - 1]
				top.items += 1
				top.labeled = top.labeled && labeled
			} else {
				append(&stack, Open_List{l.indent, l.start + l.indent, 1, labeled})
			}
		case .Heading, .Table:
			close(r, &stack, 0)
		case .Code, .Quote, .Text:
			if l.indent == 0 && (l.kind != .Text || after_blank) {
				close(r, &stack, 0)
			} else if after_blank {
				close(r, &stack, l.indent)
			}
		}
		after_blank = l.kind == .Blank
	}
	close(r, &stack, 0)
}

// bold_label is true when the item text at `i` opens with `**Label:**` or
// `**Label**:`.
@(private = "file")
bold_label :: proc(src: []rune, i, end: int) -> bool {
	if i + 2 > end || src[i] != '*' || src[i + 1] != '*' {
		return false
	}
	for k := i + 3; k + 1 < end; k += 1 {
		if src[k] == '*' && src[k + 1] == '*' {
			return src[k - 1] == ':' || (k + 2 < end && src[k + 2] == ':')
		}
	}
	return false
}

// ---------------------------------------------------------------------------
// DE-HEADING-CASE.
// ---------------------------------------------------------------------------

// rule_de_heading_case reports the first article, conjunction or
// preposition that a German heading capitalizes. The first word is exempt,
// and so is the first after a colon, a sentence mark or a dash, since a new
// phrase starts there. Words in markup, such as code spans, are skipped.
@(private = "file")
rule_de_heading_case :: proc(r: ^Rules, lines: []Style_Line) {
	src := r.src
	for l in lines {
		if l.kind != .Heading || l.content >= l.end || lang_at(r, l.content) != "de" {
			continue
		}
		exempt := true
		heading: for i := l.content; i < l.end; {
			for i < l.end && is_py_space(src[i]) {
				i += 1
			}
			lo := i
			for i < l.end && !is_py_space(src[i]) {
				i += 1
			}
			hi := i
			if lo == hi {
				break
			}
			a, b := lo, hi
			for a < b && !unicode.is_letter(src[a]) {
				a += 1
			}
			for b > a && !unicode.is_letter(src[b - 1]) {
				b -= 1
			}
			opens_phrase := false
			for k in (lo if a == b else b) ..< hi {
				switch src[k] {
				case ':', '.', '!', '?':
					opens_phrase = true
				}
			}
			if a == b {
				switch src[lo] {
				case '-', '–', '—', '|', '/':
					exempt = true
				}
				exempt = exempt || opens_phrase
				continue
			}
			if !exempt && !r.m.is_markup[a] {
				word := utf8.runes_to_string(src[a:b], r.allocator)
				defer delete(word, r.allocator)
				for w in DE_HEADING_LOWER {
					if w == word {
						lower := strings.to_lower(word, r.allocator)
						defer delete(lower, r.allocator)
						add(
							r,
							a,
							.Note,
							"DE-HEADING-CASE",
							msgf(
								r,
								"“%s” is capitalized inside a German heading. German headings use sentence case: the first word and nouns start upper-case, function words lower-case.",
								word,
							),
							lower,
							b - a,
						)
						break heading
					}
				}
			}
			exempt = opens_phrase
		}
	}
}
