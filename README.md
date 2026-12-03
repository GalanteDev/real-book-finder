# Real Book Finder

A small native macOS app to find a tune in the **Bb Real Book (Vol. 1, 2 and 3)** and open just that tune's pages.

Type a title, pick it from the list and the app shows only the pages of that tune. Typos are fine ("stela starlite" finds *Stella By Starlight*).

![icon](icon_1024.png)

## Features

- 1,143 tunes indexed across the three Bb volumes
- Fuzzy search (accents, punctuation and small typos ignored)
- Multi-page tunes are shown together
- ◀ ▶ buttons nudge one page back/forward in case an entry is off by one
- "Open in Preview" exports just that tune as its own PDF (handy for printing or sending to an iPad)

## You need your own PDFs

**This repo does not include any sheet music.** You need your own copies of the Bb Real Book PDFs. The index was built from these specific scans, so the file names must match:

| Book | Expected file name |
|---|---|
| Vol. 1 (Bb, 5th edition) | `Volume-1-Bb-2.pdf` (496 pages) |
| Vol. 2 (Bb) | `Volume-2-Bb-2.pdf` (424 pages) |
| Vol. 3 (Bb) | `Volume-3-Bb-2.pdf` (370 pages) |

A downloaded copy with a suffix like `Volume-3-Bb-2 (1).pdf` also works. By default the app looks in `~/Desktop`; if the files are somewhere else it asks you to pick the folder.

A different scan or edition will have different page numbers, so pages may not line up.

## Build and install

Requires macOS 14+ and the Xcode command line tools (`xcode-select --install`).

```bash
git clone https://github.com/GalanteDev/real-book-finder.git
cd real-book-finder
./build.sh
```

`build.sh` compiles the app and installs it in `/Applications`, so it shows up in Launchpad and Spotlight. The app isn't signed with a developer certificate. If macOS blocks it the first time, right-click it → **Open**.

## How the index was made

The PDFs are scans with no text layer. The index pages were read with Apple's Vision OCR. Each tune was then checked against the title printed or handwritten at the top of its page, and the remaining mismatches were fixed by hand. Vol. 3 (engraved) is very accurate. Vols. 1 and 2 (handwritten) are mostly right, but an entry here and there may be off by a page. Use the ◀ ▶ buttons, or open an issue / PR fixing `songs.json`.

`songs.json` format:

```json
{ "book": "v1", "title": "Autumn Leaves", "page": 36, "pdf": [46], "verified": true }
```

`page` is the printed page number and `pdf` the 1-based PDF page(s) that make up the tune.

---

### En español

App de Mac para buscar un tema en el Real Book en Bb (Vol. 1, 2 y 3) y abrir solo sus páginas. Los PDFs no vienen incluidos: tenés que tener los tuyos con los nombres de la tabla de arriba. Para instalarla, corré `./build.sh` y aparece en el Launchpad.
