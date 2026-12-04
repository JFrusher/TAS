# Thesis (LaTeX)

LuaLaTeX + biber thesis that reads the project's records in place.

## Build

```bash
cd report && latexmk        # or: make
```

`make watch` rebuilds on save; `make clean` removes build files. `main.pdf` is not committed.
Requires TeX Live with LuaLaTeX, biber and latexmk (on Ubuntu: `texlive-luatex texlive-latex-extra
texlive-bibtex-extra texlive-science texlive-pictures texlive-plain-generic biber latexmk`).

## Layout

| path | role |
|---|---|
| `main.tex` | root: front matter, IMRaD chapters, references, appendices, glossary |
| `metadata.tex` | title, author, supervisors, institution (replace the `<...>` placeholders) |
| `preamble.tex` | packages, layout, units, colours, notation macros, provenance macros |
| `glossary.tex` | abbreviations, glossary terms and the list of symbols (with units) |
| `frontmatter/` | title page, declaration, abstract, acknowledgements |
| `chapters/` | `01_introduction`, `02_methods`, `03_results`, `04_discussion` |
| `appendices/` | A parameters, B verification tests, C reproducibility and run records |
| `figures/` | figures made only for the thesis |

## Conventions

- **Citations:** `\parencite{Key}` / `\textcite{Key}` with keys from `../CITATION.bib`, the repository's
  single bibliography. Add new sources there (DOI checked), never in a second `.bib`.
- **Figures:** project figures are referenced in place (`\includegraphics{D1.pdf}` finds
  `docs/report/decisions/figures/D1.pdf`), so re-running `analysis/rebuild_run_records.m` updates the thesis.
- **Notation:** use the macros in `preamble.tex` §17 (`\Oxy`, `\Reff`, `\gammat`, ...) and add new symbols
  to `glossary.tex` with their unit. Units through `siunitx` (`\SI{288}{\hour}`).
- **Provenance:** `\repofile{src/...}`, `\runid{<run_id>}` and `\decision{D1}` link the text to the repository.
- **Drafting:** `\TODO{}`, `\FIXME{}`, `\CITEME`; set `\reportdraftfalse` in `preamble.tex` to hide notes
  and line numbers for submission. Remove `\glsaddallunused` in `main.tex` once the text uses `\gls`.
