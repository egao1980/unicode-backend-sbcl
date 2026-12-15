# unicode-backend-sbcl

[`unicode-protocol`](https://github.com/egao1980/unicode-protocol) backend over **SBCL `sb-unicode`**.

Implements `:properties` `:normalize` `:casefold` `:script` `:char-name`.

**Not** implemented: `:idna` `:breaks` `:uset` `:nfkc-casefold`. Use
[`unicode-backend-cl-unicode`](https://github.com/egao1980/unicode-backend-cl-unicode)
or [`unicode-backend-icu`](https://github.com/egao1980/unicode-backend-icu) / ICU4J for those.

`titlecase` follows ICU root `u_strToTitle`: word starts from `sb-unicode:words`
(UAX #29), title case on the first letter, number or symbol, Final_Sigma in the
rest. 74 of 74 agree with the ICU4C 79 fixture in `tests/fixtures/`.

SBCL-only. On other implementations this system warns and reports no capabilities.

```lisp
(asdf:load-system "unicode-backend-sbcl")
(stack-unicode:normalize "é" :form :nfc)
(stack-unicode:casefold "Straße")
```

## License

MIT
