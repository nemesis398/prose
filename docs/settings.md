# LanguageTool and settings

## LanguageTool backends

The rules run locally. Grammar and spelling need LanguageTool, and you choose
where your text goes:

| Backend | Where your text goes | Grammar and spelling |
| --- | --- | --- |
| `none` (the default) | nowhere | not checked; English spelling through hunspell when it is installed |
| `public` | LanguageTool's free server, `api.languagetool.org` | free rules, rate-limited |
| `premium` | LanguageTool's Premium API, `api.languagetoolplus.com`, under your account | premium rules |
| `server` | the server at the URL you give, such as your own | the rules that server runs |

With `none`, every report says `LanguageTool is off`, and the skill tells you
that grammar was not checked instead of calling the text clean. On Windows,
backend `none` checks no spelling at all, as hunspell is not run there. A backend
that refuses or does not answer stops the check with exit 2; no other backend
stands in for it.

## The settings file

`/prose:setup` and `prose-check --setup` write
`$XDG_CONFIG_HOME/prose/config.json`, which is `~/.config/prose/config.json`
by default. Every key is optional:

```json
{
  "languageRule": "German for notes, English for code; Sie for customers",
  "ignoreWords": ["Proxmox", "Grafana"],
  "languagetool": {
    "backend": "premium",
    "username": "you@example.org",
    "keyItem": "LanguageTool"
  }
}
```

- `languageRule` says which language a text is written in, and when a German
  reader gets `Sie`. Claude reads it with `prose-check --rules` before it
  writes. Without it, Claude writes in the language of your request and
  addresses a German reader with lowercase `du`.
- `ignoreWords` are words LanguageTool should accept. Your own list,
  `$XDG_CONFIG_HOME/prose/dictionary.txt` with one word per line, takes the
  place of the one that ships with the skill; `ignoreWords` adds to either.
- `languagetool.backend` is one of the four above. `server` takes the URL in
  `languagetool.server`, and `premium` the account's login in
  `languagetool.username`.

The backend set in the file wins. Without one, `LANGUAGETOOL_SERVER` chooses
`server`, and `LANGUAGETOOL_API_KEY` together with `LANGUAGETOOL_USERNAME`
choose `premium`. Without either, the backend is `none`. A settings file that
is present but broken, such as a backend spelled `"premuim"`, stops the check
with exit 2 instead of quietly turning LanguageTool off.

## The Premium key

The API key never goes into `config.json`, and setup never asks for it. The
checker takes the first of:

1. the environment variable `LANGUAGETOOL_API_KEY`;
2. the password of the Bitwarden item named in `languagetool.keyItem`, read
   with `rbw` when it is installed and unlocked
   (the checker never prompts);
3. the file `$XDG_CONFIG_HOME/prose/credentials`, holding only the key, at
   mode 600. A file with a wider mode is refused.

[languagetool.md](../skills/prose/references/languagetool.md) has the details: limits, filters,
self-hosting, and what to do when the server will not answer.
