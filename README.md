# unicode-backend-sbcl

[`unicode-protocol`](https://github.com/egao1980/unicode-protocol) backend over **SBCL `sb-unicode`**.

Implements `:properties` `:normalize` `:casefold` `:script` `:char-name`.

**Not** implemented: `:idna` `:breaks` `:uset` `:nfkc-casefold`. Use
[`unicode-backend-cl-unicode`](https://github.com/egao1980/unicode-backend-cl-unicode)
or [`unicode-backend-icu`](https://github.com/egao1980/unicode-backend-icu) / ICU4J for those.

`titlecase` follows ICU root `u_strToTitle`: word starts from `sb-unicode:words`
(UAX #29), title case on the first letter, number or symbol, Final_Sigma in the
rest. 74 of 74 agree with the ICU4C 79 fixture in `tests/fixtures/`.

SBCL 2.6.11 carries Unicode 18.0.0; the tests check against the UCD 18.0.0
files (generators in `tests/fixtures/`; the full sweeps skip on an SBCL with an
older Unicode, such as the 2.6.7 of CI):

- `binary-property-p` answers every binary property this SBCL's
  `sb-unicode:proplist-p` knows (probed at load: PropList and emoji data
  everywhere, DerivedCoreProperties from 2.6.11), plus `:alphabetic`,
  `:lowercase`, `:uppercase`, `:cased`, `:case-ignorable`, `:math`,
  `:default-ignorable-code-point`, `:id-start`, `:id-continue`, `:xid-start`,
  `:xid-continue` (derived as UAX #31 / DerivedCoreProperties define them),
  `:bidi-mirrored` and `:posix-blank`. Any other property signals
  `unicode-unsupported`. `int-property` on an unknown property signals
  `unicode-unsupported` with capability `:properties` too. ID/XID,
  Default_Ignorable, Cased, Case_Ignorable
  agree with UCD 18.0.0 on every scalar value. `sb-unicode:default-ignorable-p`
  is not used: its fixed exception list misses 21 code points (U+0605, U+13430, …).
- `simple-upcase` / `-downcase` / `-titlecase` / `-casefold` agree with
  UnicodeData.txt and CaseFolding.txt (C+S) on every scalar value.
- `casefold` agrees with CaseFolding.txt (C+F). `sb-unicode:casefold` swaps the
  Cherokee case pairs; this backend folds U+AB70–ABBF and U+13F8–13FD to the
  capitals itself.

Differences from `unicode-backend-cl-unicode`: no IDNA, breaks or sets (above);
`script-extensions` is the Script value only; `char-name :alias` is NIL;
`binary-property-p` on a name sb-unicode lacks signals, where cl-unicode may
know it.

SBCL-only. On other implementations this system warns and reports no capabilities.

```lisp
(asdf:load-system "unicode-backend-sbcl")
(stack-unicode:normalize "é" :form :nfc)
(stack-unicode:casefold "Straße")
```

## Choosing a backend (0.3.0)

Loading registers this backend with unicode-protocol 0.2.0: tier `:native` (2nd): the implementation's own tables, chosen when ICU is not loaded; registered on SBCL only. The protocol picks among registered backends by tier, whatever the load order; `(use-sbcl-backend)` sets this one explicitly. Consumers depend on `cl-stack-unicode` rather than on a backend.

## License

MIT
