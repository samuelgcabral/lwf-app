/// Sample data: a Java/Spring Boot repository of a veterinary clinic.
///
/// Everything the mock returns (search, history, experts, files that change
/// together) is derived from these lists, so the numbers match across
/// screens. For "agendamento": 28 commits + 11 files + 8 notes = 47.
///
/// Commit, file and note texts are in Portuguese: they are user-facing
/// content of the sample repository.
library;

import '../../core/config.dart';
import '../../core/repo_info.dart';

class MockCommit {
  const MockCommit(
    this.hash,
    this.author,
    this.date,
    this.message,
    this.body,
    this.files, {
    this.ticket,
    this.additions = 0,
    this.deletions = 0,
  });

  final String hash;
  final String author;
  final String date;
  final String message;
  final String body;
  final List<String> files;
  final String? ticket;
  final int additions;
  final int deletions;
}

class MockNote {
  const MockNote({
    required this.id,
    required this.author,
    required this.date,
    required this.title,
    required this.body,
    required this.files,
    this.tags = const [],
    this.reviewDate,
  });

  final int id;
  final String author;
  final String date;
  final String title;
  final String body;
  final List<String> files;
  final List<String> tags;
  final String? reviewDate;
}

/// Repository name and demo search shortcuts that match this sample data.
const mockRepoInfo = RepoInfo(
  name: repoName,
  exampleSearches: ['agendamento', 'remarcação', 'vacina', '#128', 'Ana Ribeiro'],
);

const ana = 'Ana Ribeiro';
const carlos = 'Carlos Menezes';
const beatriz = 'Beatriz Lima';
const diego = 'Diego Santos';
const fernanda = 'Fernanda Rocha';
const rafael = 'Rafael Costa';

const _ag = 'src/main/java/clinica/agendamento';
const svcPath = '$_ag/AgendamentoService.java';
const ctrlPath = '$_ag/AgendamentoController.java';
const repoPath = '$_ag/AgendamentoRepository.java';
const entPath = '$_ag/Agendamento.java';
const dtoPath = '$_ag/AgendamentoDTO.java';
const remarcPath = '$_ag/RemarcacaoService.java';
const encaixePath = '$_ag/EncaixeEmergenciaPolicy.java';
const jobPath = '$_ag/NotificacaoAgendamentoJob.java';
const testPath = 'src/test/java/clinica/agendamento/AgendamentoServiceTest.java';
const sqlPath = 'src/main/resources/db/migration/agendamento.sql';
const emailPath = 'src/main/resources/templates/email-agendamento.html';
const agendaVetPath =
    'src/main/java/clinica/veterinario/AgendaVeterinarioService.java';
const regraPath = 'src/main/java/clinica/consulta/ConsultaRegra.java';
const consultaPath = 'src/main/java/clinica/consulta/ConsultaService.java';
const prontuarioPath = 'src/main/java/clinica/consulta/ProntuarioService.java';
const tutorSvcPath = 'src/main/java/clinica/tutor/TutorService.java';
const tutorPath = 'src/main/java/clinica/tutor/Tutor.java';
const vacinaPath = 'src/main/java/clinica/vacina/VacinaService.java';
const calendarioPath = 'src/main/java/clinica/vacina/CalendarioVacinal.java';
const cobrancaPath = 'src/main/java/clinica/financeiro/CobrancaService.java';
const precosPath = 'src/main/java/clinica/financeiro/TabelaPrecos.java';
const appYmlPath = 'src/main/resources/application.yml';

/// Indexed files (source of the file-type search results).
const mockFiles = <String>[
  svcPath,
  ctrlPath,
  repoPath,
  entPath,
  dtoPath,
  remarcPath,
  encaixePath,
  jobPath,
  testPath,
  sqlPath,
  emailPath,
  agendaVetPath,
  regraPath,
  consultaPath,
  prontuarioPath,
  tutorSvcPath,
  tutorPath,
  vacinaPath,
  calendarioPath,
  cobrancaPath,
  precosPath,
  appYmlPath,
];

const mockCommits = <MockCommit>[
  MockCommit(
    'f3a9c21', ana, '2026-11-24',
    'Envia lembrete de agendamento 24h antes por WhatsApp',
    'Job de notificação passa a usar o canal preferido do tutor; e-mail continua como alternativa.',
    [jobPath, tutorSvcPath, appYmlPath],
    ticket: '#214', additions: 96, deletions: 12,
  ),
  MockCommit(
    'b7e2d40', rafael, '2026-11-18',
    'Ajusta cobrança de taxa de não comparecimento',
    'Taxa só é cobrada quando o agendamento não foi cancelado nem remarcado até 2h antes.',
    [cobrancaPath, svcPath],
    ticket: '#209', additions: 38, deletions: 9,
  ),
  MockCommit(
    '8e7d6c5', ana, '2026-11-02',
    'Limita agendamentos online a 60 dias de antecedência',
    'Pedido da recepção: agenda aberta muito à frente gerava faltas.',
    [svcPath, regraPath],
    ticket: '#206', additions: 21, deletions: 4,
  ),
  MockCommit(
    'c4d8e17', fernanda, '2026-10-30',
    'Atualiza calendário vacinal felino',
    'Inclui reforço anual da quádrupla felina conforme protocolo de 2026.',
    [calendarioPath, vacinaPath],
    ticket: '#203', additions: 54, deletions: 21,
  ),
  MockCommit(
    '9a1f0b3', carlos, '2026-10-12',
    'Corrige fuso horário nos horários de agendamento',
    'Horários eram gravados em UTC e exibidos sem conversão para America/Sao_Paulo.',
    [svcPath, entPath, sqlPath],
    ticket: '#198', additions: 27, deletions: 14,
  ),
  MockCommit(
    '5e6c7d8', beatriz, '2026-09-22',
    'Adiciona testes de remarcação de agendamento',
    'Cobre o limite de uma remarcação por agendamento e o bloqueio da segunda tentativa.',
    [testPath, remarcPath],
    ticket: '#190', additions: 132, deletions: 4,
  ),
  MockCommit(
    '1b2c3d4', diego, '2026-09-03',
    'Expõe disponibilidade do veterinário na API',
    'Endpoint GET /agenda/disponibilidade usado pela recepção.',
    [agendaVetPath, ctrlPath],
    ticket: '#184', additions: 71, deletions: 3,
  ),
  MockCommit(
    'd0e1f23', ana, '2026-08-19',
    'Bloqueia agendamento de vacina antes do intervalo mínimo',
    'Nova dose só pode ser marcada respeitando o intervalo do calendário vacinal.',
    [svcPath, calendarioPath, regraPath],
    ticket: '#176', additions: 48, deletions: 6,
  ),
  MockCommit(
    '4b3a291', beatriz, '2026-08-05',
    'Corrige paginação da lista de agendamentos',
    'A página 2 repetia itens quando havia dois agendamentos no mesmo minuto.',
    [repoPath, ctrlPath],
    ticket: '#174', additions: 9, deletions: 3,
  ),
  MockCommit(
    '7f8a9b0', rafael, '2026-07-28',
    'Reajusta tabela de preços de consultas',
    'Valores de consulta de rotina e retorno atualizados pelo financeiro.',
    [precosPath],
    ticket: '#171', additions: 22, deletions: 22,
  ),
  MockCommit(
    '3c4d5e6', carlos, '2026-07-07',
    'Permite encaixe de emergência fora do expediente',
    'Plantonista pode abrir encaixe até 22h com aprovação registrada.',
    [encaixePath, svcPath, agendaVetPath],
    ticket: '#165', additions: 64, deletions: 18,
  ),
  MockCommit(
    'c2b1a09', ana, '2026-06-30',
    'Remarcação passa a manter o mesmo veterinário',
    'Ao remarcar, sugere horários do mesmo veterinário antes de outros.',
    [remarcPath, agendaVetPath],
    ticket: '#162', additions: 37, deletions: 11,
  ),
  MockCommit(
    'e9f0a1b', fernanda, '2026-06-16',
    'Registra motivo de cancelamento no prontuário',
    'Cancelamento com menos de 24h grava a justificativa no prontuário do animal.',
    [prontuarioPath, svcPath, entPath],
    ticket: '#158', additions: 45, deletions: 7,
  ),
  MockCommit(
    '2d3e4f5', ana, '2026-05-25',
    'Cria consulta de agendamentos por período',
    'Consulta paginada de agendamentos por veterinário e data.',
    [repoPath, sqlPath],
    ticket: '#151', additions: 58,
  ),
  MockCommit(
    '8b9c0d1', beatriz, '2026-05-04',
    'Valida dados do tutor antes de agendar',
    'Tutor sem telefone válido não pode ter agendamento confirmado.',
    [tutorSvcPath, tutorPath, svcPath],
    ticket: '#147', additions: 33, deletions: 5,
  ),
  MockCommit(
    '9f8e7d6', carlos, '2026-04-27',
    'Ajusta mensagem de horário indisponível',
    'A mensagem passa a indicar o próximo horário livre do veterinário.',
    [svcPath, ctrlPath],
    ticket: '#149', additions: 15, deletions: 6,
  ),
  MockCommit(
    '6a7b8c9', diego, '2026-04-14',
    'Atualiza dependências do Spring Boot',
    'Spring Boot 3.2 para 3.3 e ajustes de configuração.',
    [appYmlPath],
    additions: 12, deletions: 10,
  ),
  MockCommit(
    '0c1d2e3', carlos, '2026-03-23',
    'Separa regras de remarcação em serviço próprio',
    'RemarcacaoService concentra o limite de uma remarcação por agendamento.',
    [remarcPath, svcPath, regraPath],
    ticket: '#139', additions: 118, deletions: 76,
  ),
  MockCommit(
    '5a4b3c2', ana, '2026-03-09',
    'Retorno gratuito em até 15 dias',
    'Agendamento de retorno dentro de 15 dias da consulta não gera cobrança.',
    [svcPath, regraPath, cobrancaPath],
    ticket: '#135', additions: 49, deletions: 8,
  ),
  MockCommit(
    '1e2d3c4', diego, '2026-02-16',
    'Melhora desempenho da busca de horários livres',
    'Índice composto (veterinario_id, inicio) na tabela de agendamento.',
    [sqlPath, repoPath],
    ticket: '#131', additions: 14, deletions: 2,
  ),
  MockCommit(
    'a1b2c3d', ana, '2026-02-02',
    'Corrige cancelamento de agendamento com retorno pendente',
    'Bloqueia novo agendamento quando há retorno pendente do tutor.',
    [svcPath, regraPath, ctrlPath],
    ticket: '#128', additions: 42, deletions: 8,
  ),
  MockCommit(
    '4f5a6b7', fernanda, '2026-01-19',
    'Adiciona campo de observações ao agendamento',
    'Recepção pode registrar observações visíveis só para o veterinário.',
    [entPath, dtoPath, sqlPath, ctrlPath],
    ticket: '#124', additions: 39, deletions: 2,
  ),
  MockCommit(
    'b8c9d0e', ana, '2026-01-06',
    'Ajusta e-mail de confirmação',
    'Inclui endereço da unidade e orientações de jejum.',
    [emailPath, jobPath],
    ticket: '#121', additions: 26, deletions: 11,
  ),
  MockCommit(
    'b6a5948', ana, '2025-12-22',
    'Libera horários não confirmados automaticamente',
    'Agendamentos não confirmados até 12h antes voltam para a agenda.',
    [jobPath, svcPath],
    ticket: '#119', additions: 58, deletions: 4,
  ),
  MockCommit(
    '5c6d7e8', rafael, '2025-12-15',
    'Gera cobrança automática ao concluir consulta',
    'Cobrança criada com base na tabela de preços vigente.',
    [cobrancaPath, consultaPath, precosPath],
    ticket: '#117', additions: 87, deletions: 5,
  ),
  MockCommit(
    '9d0e1f2', beatriz, '2025-12-01',
    'Cria calendário vacinal canino',
    'Protocolo V10 e antirrábica com intervalos configuráveis.',
    [calendarioPath, vacinaPath],
    ticket: '#112', additions: 140,
  ),
  MockCommit(
    '7d6e5f4', beatriz, '2025-11-26',
    'Cobre regras de encaixe com testes',
    'Casos de encaixe dentro e fora do expediente.',
    [testPath, encaixePath],
    ticket: '#110', additions: 88,
  ),
  MockCommit(
    '7c9d0e1', carlos, '2025-11-14',
    'Ajusta horário de encaixe para emergências',
    'Encaixes de emergência ocupam blocos de 20 minutos.',
    [svcPath, encaixePath],
    ticket: '#109', additions: 18, deletions: 3,
  ),
  MockCommit(
    '3e4f5a6', ana, '2025-10-28',
    'Impede agendamento duplo no mesmo horário',
    'Checagem de conflito por veterinário e sala antes de confirmar.',
    [svcPath, repoPath, testPath],
    ticket: '#103', additions: 61, deletions: 9,
  ),
  MockCommit(
    '3a2b1c0', ana, '2025-10-15',
    'Valida conflito com cirurgias marcadas',
    'Cirurgias bloqueiam a sala por 2h e impedem novos agendamentos.',
    [svcPath, regraPath],
    ticket: '#105', additions: 31, deletions: 2,
  ),
  MockCommit(
    'f1a2b3c', diego, '2025-10-09',
    'Documenta endpoints no OpenAPI',
    'Anotações @Operation nos endpoints de criação e cancelamento.',
    [ctrlPath, dtoPath],
    additions: 44, deletions: 1,
  ),
  MockCommit(
    'c5d6e7f', ana, '2025-09-30',
    'Adiciona status CONFIRMADO e FALTOU',
    'Novo enum de status com migração dos registros antigos.',
    [entPath, sqlPath, svcPath],
    ticket: '#98', additions: 53, deletions: 12,
  ),
  MockCommit(
    'e4f5a6b', beatriz, '2025-09-19',
    'Cria serviço de agendamentos',
    'Primeira versão do serviço de agendamento de consultas e vacinas.',
    [svcPath, entPath, repoPath, ctrlPath, sqlPath],
    ticket: '#87', additions: 214,
  ),
  MockCommit(
    '0a9b8c7', fernanda, '2025-08-27',
    'Cria cadastro de tutores',
    'Cadastro com CPF, telefone e canal preferido de contato.',
    [tutorPath, tutorSvcPath],
    ticket: '#80', additions: 166,
  ),
  MockCommit(
    '6d5c4b3', rafael, '2025-08-12',
    'Cria módulo financeiro',
    'Estrutura inicial de cobranças e tabela de preços.',
    [cobrancaPath, precosPath],
    ticket: '#76', additions: 190,
  ),
  MockCommit(
    'a7b6c5d', carlos, '2025-08-01',
    'Cria prontuário eletrônico',
    'Registro de anamnese, diagnóstico e prescrição por consulta.',
    [prontuarioPath, consultaPath],
    ticket: '#71', additions: 205,
  ),
  MockCommit(
    '2f1e0d9', diego, '2025-07-30',
    'Configura projeto Spring Boot',
    'Estrutura inicial da clínica veterinária, banco e migrações.',
    [appYmlPath],
    additions: 320,
  ),
];

const mockNotes = <MockNote>[
  MockNote(
    id: 1,
    author: carlos,
    date: '2026-02-10',
    title: 'Regra de cancelamento de agendamento',
    body: 'Cancelamentos com menos de 24h exigem justificativa registrada no '
        'prontuário; o agendamento só pode ser remarcado uma vez. A segunda '
        'remarcação passa pela recepção.',
    files: [svcPath, remarcPath],
    tags: ['agendamento', 'regras'],
    reviewDate: '2027-06-01',
  ),
  MockNote(
    id: 2,
    author: ana,
    date: '2026-03-12',
    title: 'Por que o retorno em 15 dias é gratuito',
    body: 'Decisão da diretoria clínica: retorno em até 15 dias da consulta é '
        'cortesia para fidelizar tutores. Não vale para exames. O agendamento '
        'do retorno precisa citar a consulta de origem.',
    files: [svcPath, cobrancaPath],
    tags: ['financeiro', 'retorno'],
    reviewDate: '2026-09-01',
  ),
  MockNote(
    id: 3,
    author: carlos,
    date: '2026-07-08',
    title: 'Encaixe de emergência fora do expediente',
    body: 'Só o plantonista aprova. O encaixe ocupa um bloco de 20 minutos e '
        'não conta como remarcação do agendamento original.',
    files: [encaixePath, svcPath],
    tags: ['emergencia', 'plantao'],
    reviewDate: '2027-01-15',
  ),
  MockNote(
    id: 4,
    author: beatriz,
    date: '2026-05-06',
    title: 'Telefone obrigatório para confirmar agendamento',
    body: 'Exigência do atendimento: sem telefone válido não há como enviar '
        'lembrete, então o agendamento fica pendente até a recepção ligar.',
    files: [tutorSvcPath, svcPath],
    tags: ['tutor', 'atendimento'],
  ),
  MockNote(
    id: 5,
    author: ana,
    date: '2025-12-23',
    title: 'Liberação automática de horários não confirmados',
    body: 'O job roda a cada 30 min e libera horários não confirmados até 12h '
        'antes. Tutores com plano anual ficam fora da regra (lista em '
        'application.yml).',
    files: [jobPath, appYmlPath],
    tags: ['agendamento', 'job'],
    reviewDate: '2026-12-31',
  ),
  MockNote(
    id: 6,
    author: diego,
    date: '2026-02-17',
    title: 'Não remover o índice de horários livres',
    body: 'Sem o índice composto (veterinario_id, inicio) a tela da recepção '
        'passa de 8 segundos. Nenhuma migração futura deve removê-lo.',
    files: [sqlPath, repoPath],
    tags: ['desempenho', 'banco'],
  ),
  MockNote(
    id: 7,
    author: fernanda,
    date: '2026-01-20',
    title: 'Observações internas não vão para o tutor',
    body: 'O campo observacoes é interno. O e-mail de confirmação usa só data, '
        'horário, unidade e orientações de preparo.',
    files: [entPath, emailPath],
    tags: ['lgpd', 'privacidade'],
    reviewDate: '2027-01-20',
  ),
  MockNote(
    id: 8,
    author: ana,
    date: '2026-11-25',
    title: 'Canal de lembrete do tutor',
    body: 'Lembretes saem pelo canal preferido do tutor (WhatsApp ou e-mail). '
        'Se o envio falhar, o agendamento recebe a marca LEMBRETE_FALHOU para '
        'a recepção ligar.',
    files: [jobPath, tutorSvcPath],
    tags: ['notificacao'],
    reviewDate: '2027-05-25',
  ),
  MockNote(
    id: 9,
    author: fernanda,
    date: '2026-10-31',
    title: 'Intervalo mínimo entre doses de vacina',
    body: 'Os intervalos seguem o protocolo do conselho de medicina '
        'veterinária; alterar só com aval da responsável técnica.',
    files: [calendarioPath, vacinaPath],
    tags: ['vacina', 'regras'],
    reviewDate: '2027-10-31',
  ),
];
