# LibWiki mock data

By default (`USE_MOCK=true`) the app uses `MockLibwikiRepository`
(`lib/data/repositories/mock_libwiki_repository.dart`) with data from a
veterinary clinic written in Java/Spring Boot (`lib/data/mock/mock_data.dart`).

- Responses are built in the **exact shape of the API contract** (integer ids,
  `query` and `total`, `yyyy-MM-dd` dates) and parsed with the same code as the
  HTTP client.
- Search, history, experts and "Costuma mudar junto" all derive from the same
  commit and note log, so the numbers match across screens.
- Each call takes 300 to 700 ms, so loading states are visible.
- Snippets come with `<mark>` around the searched terms.

## Search terms for the demo

| Type / open | State exercised |
|---|---|
| `agendamento` | Success: 47 results (28 commits, 11 files, 8 notes), filters, "load more" |
| `remarcação` or `remarcacao` | Success; accents and case don't matter |
| `#128` | Search by ticket (commit `a1b2c3d`) |
| `Ana Ribeiro`, `Beatriz` | Search by author |
| `vacina` | Results in another module (vaccination calendar) |
| `erro` | **Error**: message plus "Tentar de novo" button |
| `xyzabc` (any term with no results) | **Empty**: "Nada encontrado" plus "Criar anotação" |
| Período filter = "Últimos 30 dias" with `vacina` | Empty by filter: "Nenhum resultado com estes filtros" |

## File page

| Path (`/#/arquivo?path=...`) | State |
|---|---|
| `src/main/java/clinica/agendamento/AgendamentoService.java` | Full history: 17 commits, 4 notes, 5 authors |
| `src/main/java/clinica/agendamento/RemarcacaoService.java`, `EncaixeEmergenciaPolicy.java`, `NotificacaoAgendamentoJob.java`, `src/main/java/clinica/vacina/CalendarioVacinal.java` | Other files with notes |
| Any path containing `erro` | **Error** |
| A path that doesn't exist, e.g. `src/nao/Existe.java` | **Empty** |

## New note

- Saving keeps the note in memory: it **shows up in search** (by title, text,
  tag or file) and **in the timeline** of every linked file.
- `updateNote` (`PUT /notes/{id}`) also works in memory; there is no edit
  screen yet.
- The "Arquivos ligados" autocomplete suggests paths seen in the session, so
  run a search first (e.g. `agendamento`). A full path typed and confirmed
  with Enter is accepted too.
- Title `erro` simulates a **save failure** (the form is kept).
- Everything is lost when the page is reloaded (memory only).
