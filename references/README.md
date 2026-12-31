# Ferref library records

[`library.bib`](library.bib) stores citation metadata and tags. Ferref writes
tags to the BibLaTeX `keywords` field. [`collections.json`](collections.json)
maps collection paths to citation keys, including empty collections.

From the repository root, restore the citations, tags, and collections into
your current Ferref library using Python 3 and `ferref`:

```sh
python3 references/library.py import
```

The restore command reuses entries with a matching citation key or DOI and
adds missing tags and collection memberships. Existing citation fields and
additional local tags and collections are preserved. Running
`ferref import references/library.bib` directly imports citations and their
tags for new entries.

After updating the library in Ferref, refresh both tracked files and review
their changes before committing:

```sh
python3 references/library.py export
git diff -- references/library.bib references/collections.json
```

The Ferref database, PDF attachments, and extracted PDF text live in the
local library (`~/.ferref` by default, or the directory set by `FERREF_HOME`).
