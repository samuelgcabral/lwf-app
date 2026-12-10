/// Estados comuns de uma tela que carrega dados.
enum LoadStatus { idle, loading, success, empty, error }

/// Mensagem usada quando o erro não veio da API já traduzido.
const genericErrorMessage =
    'Algo deu errado ao carregar os dados. Tente de novo.';
