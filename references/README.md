# Ferref bibliography

[`library.bib`](library.bib) is the Git-tracked bibliography exported from
Ferref in BibLaTeX format.

From the repository root, import it into your current Ferref library:

```sh
ferref import references/library.bib
```

Ferref skips entries with an existing citation key or DOI. Running the same
command again adds only new entries, and edits to existing citations in the
file are not applied to the library.

After updating the bibliography in Ferref, refresh the repository copy and
review the diff before committing:

```sh
ferref export --biblatex --out references/library.bib
git diff -- references/library.bib
```

The export includes citation metadata and tags. The Ferref database,
collections, PDF attachments, and extracted PDF text live in the local
library (`~/.ferref` by default, or the directory set by `FERREF_HOME`).
