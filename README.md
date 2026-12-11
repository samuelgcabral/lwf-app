# LibWiki (front-end)

LibWiki indexes the Git history (commits and files) of a legacy system and
accepts manual notes, so business rules and decisions don't live only in the
heads of people who have left. Search is keyword-based: no AI, no login, a
single repository.

This repository (`lwf-app`, Dart package `libwiki_app`) is the **Flutter Web**
front-end. By default it talks to the real Java backend; build it with
`--dart-define=USE_MOCK=true` to use the in-memory sample data instead. The UI
is in Brazilian Portuguese; code and docs are in English.

## Versions

- **Flutter 3.47.1** (stable channel)
- **Dart 3.13.1**

## How to run

```bash
flutter pub get

# Development against the local backend (default: real API at localhost:8080)
flutter run -d chrome --web-port=5000

# Development against another backend
flutter run -d chrome --web-port=5000 --dart-define=API_URL=<url>

# Development with sample data (no backend needed, any port)
flutter run -d chrome --dart-define=USE_MOCK=true

# Production build (output in build/web)
flutter build web --release --dart-define=API_URL=<url>
```

The API's CORS only allows the CloudFront site and `http://localhost:5000`,
so local runs against the API must use `--web-port=5000`. The official
deploy is to AWS (S3 + CloudFront) on every push to `main`; there is no
GitHub Pages build.

Other commands:

```bash
flutter test      # unit and widget tests
flutter analyze   # lints
```

Search terms that exercise each state with sample data (`USE_MOCK=true`) are in
[docs/README_mock.md](docs/README_mock.md).

## Build variables

Defined in [lib/core/config.dart](lib/core/config.dart) and set with
`--dart-define`:

| Variable | Default | Meaning |
|---|---|---|
| `API_URL` | `http://localhost:8080` | Base URL of the Java backend |
| `USE_MOCK` | `false` | `false`: real HTTP API. `true`: in-memory sample data |

The app uses the default `#` URL strategy (`/#/arquivo?path=...`), so static
hosting on S3/CloudFront needs no route redirects.

## Screens

| Route | Screen | API |
|---|---|---|
| `/#/?q=term` | Search and results (Tipo/Autor/Período filters, sorting, "load more") | `GET /search` |
| `/#/arquivo?path=...` | File page: timeline, "Quem conhece este arquivo", "Costuma mudar junto" | `GET /history`, `GET /related` |
| `/#/anotacao/nova?path=...` | New note with validation and live preview | `POST /notes` |

Below 900 px the filter panel becomes a drawer and the file page side column
moves below the timeline. The reference layout is
[docs/layout/LibWiki_layout_front.svg](docs/layout/LibWiki_layout_front.svg).

## Folder structure

```
lib/
  main.dart, app.dart          entry point; picks mock or HTTP from USE_MOCK
  core/                        config, theme (colors, fonts), routes, formatters
  data/
    models/                    SearchResponse, FileHistory, RelatedFile, Note
    repositories/              interface + mock + HTTP
    mock/mock_data.dart        sample data (veterinary clinic)
  state/                       ChangeNotifier providers + session path registry
  ui/
    shell/app_shell.dart       shared navbar
    screens/                   search, file, new note
    widgets/                   cards, filters, timeline, states...
assets/logo_libwiki.svg        PLACEHOLDER logo (replace, keep the file name)
docs/                          OpenAPI (api/api-docs.json), layout, mock guide
test/                          model, mock, HTTP and widget tests
```

Colors and fonts live only in `lib/core/theme.dart` (`AppColors`, `AppFonts`).

## API contract (summary)

Source of truth: [docs/api/api-docs.json](docs/api/api-docs.json) (OpenAPI 3.1
from the Java team).

All fields may be `null`. Dates are `yyyy-MM-dd` and shown as DD/MM/YYYY.

| Operation | Response |
|---|---|
| `GET /search?q=` | `{ query, total, results: [{ type, id, title, snippet, path, author, date, url }] }` |
| `GET /history?path=` | `{ path, history: [{ type, hash, id, author, date, message, ticket, title }], experts: [{ author, commits }] }` |
| `GET /related?path=` | `{ path, related: [{ path, timesChangedTogether }] }` |
| `POST /notes` | body `{ title, body, files[], tags[], author, reviewDate }`, returns the full note `{ id, title, body, files, tags, author, reviewDate, createdAt }` (200 or 201) |
| `PUT /notes/{id}` | same body as POST, returns the note (no screen yet) |

How the front-end uses it:

- `type` is `commit`, `file` or `note`. In `/history`, commits use `hash`,
  `message`, `ticket` and notes use `id`, `title`.
- **Client-side** (the backend doesn't provide them): type/author/period
  filters, per-type counts, sorting and "load more". The heading uses `total`.
- **Highlighting:** a `<mark>` in `snippet` becomes highlighted text (raw HTML
  is never rendered). Without `<mark>`, the searched terms are highlighted on
  the client, accent- and case-insensitive.
- **Commit ticket pill:** read from a trailing `(#123)` in the commit title,
  or from a `ticket` field if the backend adds one.
- **"Revisar até" pill on notes:** `reviewDate` if present, otherwise `date`.
- **Repository name:** the API doesn't return it, so it is fixed as `repoName`
  in `lib/core/config.dart` (`spring-petclinic`) and shown in the navbar pill
  and the file breadcrumb. Change it there if the indexed repository changes.
- **Example searches ("Por onde começar"):** the API has no endpoint for
  them, so the clickable terms are the `exampleSearches` list in
  `lib/core/config.dart`. Pick terms that return results in the indexed
  repository; if the list is empty, the panel shows generic tips. With
  `USE_MOCK=true` the sample data brings its own name (`clinica-vet`) and
  terms.
- **"Arquivos ligados" autocomplete:** there is no file list endpoint, so it
  suggests paths seen in searches and histories during the session, and also
  accepts a typed path (Enter).
- **"Abrir no repositório":** `/history` has no `url`, so the button uses the
  `url` of a `file` search result seen in the session; otherwise it is
  disabled.
- **Errors:** the backend error body is always
  `{ timestamp, status, erro, mensagem, campos: [{ campo, mensagem }] }`.
  The rules live in `LibwikiException.fromResponse`
  ([lib/data/repositories/libwiki_repository.dart](lib/data/repositories/libwiki_repository.dart)):

  | Case | Shown to the user |
  |---|---|
  | 404 | `mensagem` (e.g. "Arquivo não encontrado") |
  | 400 with `campos` | each `mensagem` next to its field (`title`, `body`, `author`) plus "Corrija os campos destacados." |
  | 500 | "Erro no servidor. Tente de novo em instantes." |
  | any other status | "Não foi possível carregar. Tente de novo." |
  | network failure or 15 s timeout | "Sem conexão com o servidor." |

  Spring's technical texts (`erro`, other `mensagem`s) are never shown.
- Optional extensions used if present: `hash`, `ticket`, `reviewDate`, `tags`
  on search items; `body`, `tags`, `reviewDate`, `filesChanged`, `additions`,
  `deletions` on history entries.

The backend must allow CORS from the app origin (currently `*`).

## To confirm with the Java team

- **Does `snippet` come with `<mark>`?** Both cases are supported.
- **Real backend base URL:** the S3/CloudFront deploy workflow uses an API
  Gateway URL; confirm it is final.
- **Result limit of `/search`:** is `total` the full match count while
  `results` is capped? Client-side filters and "load more" only see `results`.
- **Which date is `date` on note search items** (creation or review)? It feeds
  the "Revisar até" pill when `reviewDate` is absent.
- **Ticket on commit search items:** a `ticket` field would be more reliable
  than parsing the title.
- **Repository name and example searches from the API:** a field or endpoint
  (e.g. popular terms) would replace the values fixed in `config.dart`.
