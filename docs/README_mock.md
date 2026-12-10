# Dados mockados do LibWiki

Enquanto a API não existe, o app usa `MockLibwikiRepository`
(`lib/data/repositories/mock_libwiki_repository.dart`), com dados de uma
clínica veterinária em Java/Spring Boot (`lib/data/mock/mock_data.dart`).

Busca, histórico, especialistas e "costuma mudar junto" saem todos do mesmo
log de commits e anotações, então os números batem entre as telas. Cada
chamada demora de 300 a 700 ms, para os estados de carregamento aparecerem.

## Termos para a demo

| O que digitar / abrir | Estado exercitado |
|---|---|
| `agendamento` | Sucesso: 47 resultados (28 commits, 11 arquivos, 8 anotações), filtros, paginação |
| `remarcação` ou `remarcacao` | Sucesso; acento e maiúsculas não importam |
| `#128` | Busca por ticket (commit `a1b2c3d`) |
| `Ana Ribeiro`, `Beatriz` | Busca por autor |
| `vacina` | Resultados em outro módulo (calendário vacinal) |
| `erro` | **Erro**: mensagem + botão "Tentar de novo" |
| `xyzabc` (qualquer termo sem resultado) | **Vazio**: "Nada encontrado" + "Criar anotação" |
| Filtro Período = "Últimos 30 dias" com `vacina` | Vazio por filtro: "Nenhum resultado com estes filtros" |

## Página do arquivo

| Caminho (`/#/arquivo?path=...`) | Estado |
|---|---|
| `src/main/java/clinica/agendamento/AgendamentoService.java` | Histórico completo: 17 commits, 4 anotações, 5 autores |
| `src/main/java/clinica/agendamento/RemarcacaoService.java`, `EncaixeEmergenciaPolicy.java`, `NotificacaoAgendamentoJob.java`, `src/main/java/clinica/vacina/CalendarioVacinal.java` | Outros arquivos com notas |
| Qualquer caminho contendo `erro` | **Erro** |
| Caminho que não existe, ex.: `src/nao/Existe.java` | **Vazio** |

## Nova anotação

- Salvar guarda a nota em memória: ela **aparece na busca** (por título, texto,
  tag ou arquivo) e **na linha do tempo** de cada arquivo ligado.
- Título `erro` simula **falha ao salvar** (o formulário é mantido).
- Tudo é perdido ao recarregar a página (é só memória).
