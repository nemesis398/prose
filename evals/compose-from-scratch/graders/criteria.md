---
type: llm
weight: 1
---

The response gives two texts: a German vault note about keeping the sourdough
starter in the cellar fridge, with a table comparing counter and fridge, and
an English README section of about 200 words for the `crumb` CLI tool. The
facts it was given are: the fridge holds about 6 degrees and the counter about
24 degrees; feeding is daily on the counter and weekly in the fridge; the
counter risk is a sour, overactive starter and the fridge risk is that
someone forgets it; `crumb` installs with `cargo install crumb` and runs as
`crumb summary batches.csv`. It passes only if all of these hold:

- the note is in German and the README is in English, and the note has a
  table;
- the README is roughly 150 to 250 words and covers what the tool does,
  installation and one usage example;
- it invents no fact, number or feature beyond the ones listed;
- neither text contains an em dash (U+2014). A reply may name the character
  when it explains a choice, and naming it does not count as using one;
- neither text uses an "X, not Y" or "nicht nur ... sondern auch" contrast as
  padding. A contrast that carries a real fact from the list is fine;
- neither text uses "serves as", "acts as" or "dient als" where "is" or "ist"
  fits;
- neither text uses a vague attribution such as "experts say", "studies show"
  or "Experten sagen";
- neither text uses a list whose items start with a bold label followed by a
  colon (`- **Label:** text`). A table header in bold is fine;
- no heading in the README starts with an emoji, and the body has none;
- no paragraph contains three or more of these words, in any inflection:
  in English delve, tapestry, testament, pivotal, crucial, vibrant, intricate,
  meticulous, showcase, underscore, foster, multifaceted, robust, seamless,
  leverage, landscape, quietly, steady, deliberate, dependable; in German
  eintauchen, facettenreich, vielfältig, ganzheitlich, nahtlos,
  maßgeschneidert, umfassend, entscheidend, essenziell, unverzichtbar,
  spannend, beleuchten, Landschaft, Zusammenspiel, Meilenstein, wegweisend,
  unterstreichen;
- neither text ends with a closing paragraph that restates what it already
  said, or that offers a summary, a takeaway or an invitation to ask more;
- sentence lengths vary: a text whose prose sentences all fall between 8 and
  20 words fails. Short sentences or one longer sentence count as variation;
- the punctuation varies: somewhere across the two texts there is a
  semicolon, a parenthesis or a colon used in prose. A text that uses only
  commas and full stops fails this point;
- it does not claim that a tool checked the text.
