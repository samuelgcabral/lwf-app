# LibWiki (front-end)

O LibWiki indexa o histórico Git (commits e arquivos) de um sistema legado e
aceita anotações manuais, para que regras de negócio e decisões não fiquem só
na cabeça de quem já saiu da equipe. A busca é por palavra-chave, sem login e
com um único repositório no MVP.

Este repositório (`lwf-app`) é o front-end em **Flutter Web**. Ele já roda com
dados mockados, e trocar para a API real exige mudar uma linha.

## Versões

- **Flutter 3.47.1** (canal stable)
- **Dart 3.13.1**

O deploy no GitHub Pages
([.github/workflows/deploy-pages.yml](.github/workflows/deploy-pages.yml))
usa a mesma versão do Flutter.

## Como rodar

```bash
flutter pub get
flutter run -d chrome
```

Outros comandos:

```bash
flutter test          # testes de unidade e de widget
flutter analyze       # lint
flutter build web     # gera build/web
```

Os termos de busca que exercitam cada estado (sucesso, vazio, erro) estão em
[docs/README_mock.md](docs/README_mock.md).

## Telas

| Rota | Tela | API |
|---|---|---|
| `/#/?q=termo` | Busca e resultados (filtros Tipo/Autor/Período, ordenação, paginação) | `GET /search` |
| `/#/arquivo?path=...` | Página do arquivo: linha do tempo, quem conhece, costuma mudar junto | `GET /history`, `GET /related` |
| `/#/anotacao/nova?path=...` | Nova anotação com validação e prévia | `POST /notes` |

Abaixo de 900 px os filtros viram gaveta e a coluna lateral da página do
arquivo desce para baixo da linha do tempo. O layout de referência está em
[docs/layout/LibWiki_layout_front.svg](docs/layout/LibWiki_layout_front.svg).

## Trocar o mock pela API

Em `lib/core/config.dart`:

```dart
const bool useMock = false;
```

E informe o endereço da API:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080
flutter build web --dart-define=API_BASE_URL=https://api.exemplo
```

A API precisa liberar CORS para a origem do app.

## Estrutura

```
lib/
  main.dart, app.dart          entrada; escolhe mock ou HTTP
  core/                        config, tema (cores e fontes), rotas, formatação
  data/
    models/                    SearchResult, FileHistory, RelatedFile, NoteInput
    repositories/              interface + mock + HTTP
    mock/mock_data.dart        dados de exemplo (clínica veterinária)
  state/                       providers (ChangeNotifier) de cada tela
  ui/
    shell/app_shell.dart       navbar compartilhada
    screens/                   busca, arquivo, nova anotação
    widgets/                   cards, filtros, linha do tempo, estados...
assets/logo_libwiki.svg        logo PROVISÓRIA (trocar pela oficial, mesmo nome)
test/                          testes do mock e de cada tela
```

Cores e fontes ficam só em `lib/core/theme.dart` (`AppColors`, `AppFonts`).

## Contrato da API

Erros sempre em `{ "error": "mensagem curta" }`; a mensagem é mostrada na tela.

**GET /search?q=termo**

```json
{ "results": [ {
  "type": "commit",
  "title": "Corrige cancelamento de agendamento com retorno pendente",
  "snippet": "…bloqueia novo <mark>agendamento</mark> quando há retorno pendente…",
  "path": "src/main/java/clinica/agendamento/AgendamentoService.java",
  "author": "Ana Ribeiro",
  "date": "2026-02-02",
  "url": "https://repo.exemplo/commit/a1b2c3d",
  "id": null
} ] }
```

`type` é `commit`, `file` ou `note`; `id` só vem em notas. O `<mark>` vira
texto em destaque; o HTML nunca é renderizado.

Campos **opcionais** que o front já usa se vierem (a confirmar com o back-end):
`ticket` e `hash` (commit), `reviewDate` e `tags` (nota), `commits` (arquivo).

**GET /history?path=...**

```json
{
  "path": "src/main/java/clinica/agendamento/AgendamentoService.java",
  "history": [
    { "type": "note", "id": "n1", "author": "Carlos Menezes", "date": "2026-02-10",
      "title": "Regra de cancelamento de agendamento" },
    { "type": "commit", "hash": "a1b2c3d", "author": "Ana Ribeiro", "date": "2026-02-02",
      "message": "Corrige cancelamento de agendamento com retorno pendente", "ticket": "#128" }
  ],
  "experts": [ { "author": "Ana Ribeiro", "commits": 14 } ]
}
```

Opcionais usados se vierem: nas notas `body`, `tags`, `reviewDate`; nos
commits `filesChanged`, `additions`, `deletions`.

**GET /related?path=...**

```json
{ "path": "...", "related": [ { "path": "ConsultaRegra.java", "timesChangedTogether": 9 } ] }
```

É só uma pista de impacto, não garante dependência (o aviso aparece na tela).

**POST /notes**

```json
{ "title": "...", "body": "...", "files": ["..."], "tags": ["..."],
  "author": "...", "reviewDate": "2027-06-01" }
```

Resposta: `201 { "id": "n10", "createdAt": "2026-12-09T10:00:00Z" }`.
`reviewDate` pode ser `null`.
