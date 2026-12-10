# Changelog

All notable changes to prose are listed here. The format follows [Keep a
Changelog](https://keepachangelog.com/en/1.1.0/), and the project follows
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- `AI-PAIR` reports a contrast split across one sentence: `not only … but`,
  `it's not … it's`, `nicht nur … sondern` and `es geht nicht … sondern`, when
  the two halves stand at most 15 words apart. The `it's` closer counts only
  at the start of a clause.
- `AI-VOCAB` reports a paragraph that holds three or more different words from
  its language's list of words models overuse, and names them. One such word
  alone gives no finding.
- `CHAT-RESIDUE` reports leftovers of a chat, such as `let me know if` or
  `ich hoffe, das hilft`, as a warning. A mail that ends with `Let me know if
  you need anything.` passes by default and fails under `--strict`.
- `AI-ARTIFACT` reports what a chat tool leaves in links and citations
  (`utm_source=chatgpt.com`, `oaicite`, `turn0search`) as an error. It reads
  link targets, bare URLs and HTML, and skips code spans and fenced code.
- `DE-IN-YEAR` reports `in 2025` in German prose. It skips a number followed
  by a capitalized word, a unit or `%`, `€`, `$`, `°`, so `in 2025 Fällen` and
  `in 2025 m` pass.
- Three style measurements at `note` severity: `STYLE-SENTENCE-UNIFORM`,
  `STYLE-LIST-LABELS` and `DE-HEADING-CASE`. A note never fails a run, even
  with `--strict`.
- `PROSE_UPDATE_GOLDEN=1 make test-odin` rewrites the golden files from the
  current checker, and the diff in git is the review.
- An eval, `evals/compose-from-scratch`, has the skill write a German note and
  an English README section from nothing.
- The skill has a section on Claude's own tics, dated December 2026, and one on
  what is not a tell.

### Changed

- `AI-PHRASE` knows more English and German phrases, among them `serves as a`,
  `experts agree`, `dient als` and `macht Sinn`.
- Single tell words such as `seamless`, `tapestry`, `nahtlos` and
  `gamechanger` left `AI-PHRASE` for the `AI-VOCAB` lists, so one of them
  alone gives no finding any more.
- `nicht nur, sondern auch` is reported as `AI-PAIR` instead of `AI-PHRASE`.
  With `--json`, that finding carries the new rule ID.
- `it's not just`, `it is not just` and `this isn't about` stay in `AI-PHRASE`
  for the contrast split over two sentences. Within one sentence, `AI-PAIR`
  reports it.
- Emoji headings belong to vault notes only. READMEs, docs and anything
  published get none.
- The skill teaches the current Wikipedia patterns with an English and a German
  example each, and varied punctuation as the way out of the em dash. The
  German reference adds calques, the elevated register and the reason for the
  Gedankenstrich budget.
- The skill's own text drops the contrast lines and tic words it warns about.

### Fixed

- Phrase matching reads the typographic apostrophe `’` as `'`, so `It’s not
  just` is found like `It's not just`.
- `AI-PHRASE` matches whole words only, also across a line break. `unlock
  them` no longer matches `unlock the`, and `within today's` no longer
  matches `in today's`.
- The sentence splitter behind `STYLE-SENTENCE-UNIFORM` knows `ggf.`, `vgl.`,
  `evtl.` and `inkl.` and no longer ends a sentence there.

## [0.1.2] - 2026-11-23

### Added

- A checker binary for Intel Macs, `prose-check-macos-x86_64`. The macOS arm64
  job cross-compiles it, and a job on an Intel runner tests it. The installer
  picks it on a Mac that reports `x86_64` and is not running under Rosetta.

## [0.1.1] - 2026-11-18

A patch release. A setup or a settings file that worked on 0.1.0 keeps
working.

### Added

- The plugin has an icon.
- `--selftest` notes a trailing comma in `config.json` with its line and
  column, and says that `--setup` writes strict JSON.
- `--selftest` says when it put `http://` in front of a `LANGUAGETOOL_SERVER`
  value that had no scheme, and shows the URL it uses.

### Changed

- Emoji are counted as the reader sees them: one finding per visible emoji.
  A skin tone belongs to the emoji before it, a joined sequence such as a
  person at work or a family is one emoji even with toned members, and a
  keycap is one emoji. Only a fully qualified keycap counts: a digit, `#` or
  `*`, then U+FE0F, then U+20E3. A bare digit with U+20E3 is no emoji.
- A keycap in a heading is an `EMOJI-POSITION` finding unless it is the
  heading's first-character label. This is by design: a keycap is an emoji,
  and the position rule applies to every emoji.
- `--setup` refuses options it would ignore (`--rules`, `--json`, `--strict`,
  `--lang`, `--no-lt`, `--picky`) and `--values-stdin` without `--setup`, with
  exit 2 and nothing written. Standard input that cannot be read is told apart
  from standard input that is too big.
- The probe names its tier from `software.premium`: "premium rules active"
  only when the server says premium and carries no `premiumHint`, "free rules
  only" otherwise, which includes a self-hosted open-source server.
- A server that answers but is not checking (no `matches` list, no match on the
  probe sentence, an answer that is not JSON) is reported as "answered but is
  not checking", not as unreachable. The check still stops with exit 2.
- A failure of the libcurl on this machine (a missing feature, a refused
  option) is reported as such: "libcurl on this machine refused ...; the check
  stops". It no longer reads as an unreachable server. The exit code stays 2.
- A loopback server (`localhost`, `127.0.0.1`, `::1`) bypasses a proxy unless
  you set `no_proxy` or `NO_PROXY` yourself, in which case your list wins. A
  libcurl built without proxy support, which refuses that option, works.
- What a retry cannot fix is not retried: a certificate that does not verify,
  a bad URL, an answer that is too big, a refused libcurl option. Every libcurl
  option is checked, so a timeout that silently vanished is now an error.
- A server URL is checked where it is used, case-insensitively, and the message
  says whether it came from `LANGUAGETOOL_SERVER` or from `config.json`
  (never the value, which may hold a login). A message that names the settings
  file gives its whole path, `--selftest` included.
- JSON errors in `config.json` and in the values given to `--setup` name the
  line and the column.
- Setup refuses every spelling of a credential's name (`apiKey`, `api-key`,
  `API_KEY`, `password`, anything ending in token, secret or password), at the
  top and under `languagetool`. The key never goes in the settings file.
- Numbers in `config.json` are kept exactly. Setup writes an integer as an
  integer and a float with its `.0`, and refuses a number it cannot keep: an
  integer beyond 64 bits, or a float that overflows or underflows.
- The credentials file is checked on the file that is read: a mode wider than
  600 or a size beyond the limit is refused, and a FIFO is no key and no hang.
- `--selftest` asks the rbw agent for the Premium key once.
- Setup syncs the directory after the rename, sweeps the temporary files of
  dead processes, reports a directory it cannot make, and reads a relative
  symbolic link from the directory it is really in.
- The checker gives up on a hunspell run when no writer thread starts, and
  reads the command's output while it runs, so its 64 KiB cap applies. A lone
  carriage return ends a line in a dictionary.
- The installer reads the top-level version of `plugin.json`, treats a shell
  under Rosetta on Apple silicon as arm64, and sweeps the temporary folders of
  killed runs. The probe of an installed binary's `--version` gets a
  `timeout -k 2 10` where `timeout` exists (and runs without it where `-k` is
  not understood), so a hung binary cannot hang the install.
- The PowerShell installer bounds idle reads on PowerShell 7.4 and later, and
  accepts a 32-bit PowerShell on 64-bit Windows.

### Fixed

- An answer with no HTTP status line is a failed request that is not retried.
  libcurl before 7.66 took such a reply as HTTP/0.9 and as a success, so the
  check went on with an empty answer.
- A keycap whose digit is in no emoji range no longer slips through
  `EMOJI-BODY` in body text, and a keycap on `*` is found although the mask
  reads a lone `*` as markup.
- Output reaches standard output before the error that ends a run with exit 2.
- An answer from LanguageTool that holds an integer beyond 64 bits is a failed
  chunk, not a finding at a wrong place.

## [0.1.0] - 2026-11-17

First release.
