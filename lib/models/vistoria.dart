
/// Modelo que representa uma linha (vistoria) na planilha.
/// A ordem das colunas é definida em [Vistoria.headerOrdered].
/// Campos obrigatórios (exceto Observacao que é condicional):
/// Numero do SEI, Empreendedor solicitante, CPF/CNPJ, Status da Construção,
/// Viabilidade de água, Viabilidade de esgoto, Data da visita, Matricula 1,
/// Matricula 1 -Tem débito?, Valor do débito matricula 1, Coordenada,
/// Caminhos das fotos, video, Lembrete de revisita, lembrete de revisita,
/// Suspeita de fraude, Existe pendência comercial, Pendecia comercial foi sanada,
/// Status Final, ID da Vistoria.
/// Observação é obrigatória somente se Existe pendência comercial = 'Sim' e
/// Pendecia comercial foi sanada = 'Sim'.
class Vistoria {
  // Cabeçalhos (manter exatamente igual ao da planilha)
  static const headerOrdered = [
    'Número do SEI',
    'Empreendedor solicitante',
    'CPF/CNPJ',
    'Status da Construção',
    'Viabilidade de água',
    'Viabilidade de esgoto',
    'Data da visita',
    'Matricula 1',
    'Matricula 1 -Tem débito?',
    'Valor do débito matricula 1',
    'Matricula 2',
    'Matricula 2 -Tem débito?',
    'Valor do débito matricula 2',
    'Matricula 3',
    'Matricula 3-Tem débito?',
    'Valor do débito matricula 3',
    'Matricula 4',
    'Matricula 4-Tem débito?',
    'Valor do débito matricula 4',
    'Matricula 5',
    'Matricula 5 -Tem débito?',
    'Valor do débito matricula 5',
    'Coordenada',
    'Caminhos das fotos',
    'video',
    'Lembrete de revisita',
    'lembrete de revisita',
    'Suspeita de fraude',
    'Fotos da fraude',
    'Existe pendência comercial',
    'Observação',
    'Pendecia comercial foi sanada',
    'Observação', // (duplicado possível na planilha original?) manter para compat.
    'Status Final',
    'ID da Vistoria'
  ];

  // Campos (usar nomes em camelCase)
  final String numeroSei;
  final String empreendedor;
  final String cpfCnpj;
  final String statusConstrucao;
  final String viabilidadeAgua;
  final String viabilidadeEsgoto;
  final String dataVisita; // manter como string dd/MM/yyyy (sem parse por simplicidade)
  final String matricula1;
  final String matricula1TemDebito;
  final String valorDebitoMatricula1;
  final String coordenada;
  final String caminhosFotos; // separado por ;
  final String video;
  final String lembreteRevisita;
  final String lembreteRevisita2; // o segundo campo similar
  final String suspeitaFraude;
  final String existePendenciaComercial;
  final String pendenciaSanada; // Pendecia comercial foi sanada
  final String statusFinal;
  final String idVistoria;
  final String? observacao; // condicional

  // Opcionais extras (matriculas e fraude fotos etc)
  final String? matricula2;
  final String? matricula2TemDebito;
  final String? valorDebitoMatricula2;
  final String? matricula3;
  final String? matricula3TemDebito;
  final String? valorDebitoMatricula3;
  final String? matricula4;
  final String? matricula4TemDebito;
  final String? valorDebitoMatricula4;
  final String? matricula5;
  final String? matricula5TemDebito;
  final String? valorDebitoMatricula5;
  final String? fotosFraude;
  final String? observacao2; // caso a planilha tenha segunda coluna Observação

  Vistoria({
    required this.numeroSei,
    required this.empreendedor,
    required this.cpfCnpj,
    required this.statusConstrucao,
    required this.viabilidadeAgua,
    required this.viabilidadeEsgoto,
    required this.dataVisita,
    required this.matricula1,
    required this.matricula1TemDebito,
    required this.valorDebitoMatricula1,
    required this.coordenada,
    required this.caminhosFotos,
    required this.video,
    required this.lembreteRevisita,
    required this.lembreteRevisita2,
    required this.suspeitaFraude,
    required this.existePendenciaComercial,
    required this.pendenciaSanada,
    required this.statusFinal,
    required this.idVistoria,
    this.observacao,
    this.matricula2,
    this.matricula2TemDebito,
    this.valorDebitoMatricula2,
    this.matricula3,
    this.matricula3TemDebito,
    this.valorDebitoMatricula3,
    this.matricula4,
    this.matricula4TemDebito,
    this.valorDebitoMatricula4,
    this.matricula5,
    this.matricula5TemDebito,
    this.valorDebitoMatricula5,
    this.fotosFraude,
    this.observacao2,
  });

  /// Validação básica conforme regras.
  /// Quando statusFinal == 'Rascunho', nenhum campo é obrigatório.
  void validate() {
    // Se for rascunho, não há campos obrigatórios - pode salvar com qualquer dado
    if (statusFinal.toLowerCase() == 'rascunho') {
      return;
    }

    final missing = <String>[];
    void req(String value, String label) { if (value.trim().isEmpty) missing.add(label); }
    req(numeroSei, 'Número do SEI');
    req(empreendedor, 'Empreendedor solicitante');
    req(cpfCnpj, 'CPF/CNPJ');
    req(statusConstrucao, 'Status da Construção');
    req(viabilidadeAgua, 'Viabilidade de água');
    req(viabilidadeEsgoto, 'Viabilidade de esgoto');
    req(dataVisita, 'Data da visita');
    req(matricula1, 'Matricula 1');
    req(matricula1TemDebito, 'Matricula 1 -Tem débito?');
    req(valorDebitoMatricula1, 'Valor do débito matricula 1');
    req(coordenada, 'Coordenada');
    req(caminhosFotos, 'Caminhos das fotos');
    req(video, 'video');
    req(lembreteRevisita, 'Lembrete de revisita');
    req(lembreteRevisita2, 'lembrete de revisita');
    req(suspeitaFraude, 'Suspeita de fraude');
    req(existePendenciaComercial, 'Existe pendência comercial');
    req(pendenciaSanada, 'Pendecia comercial foi sanada');
    req(statusFinal, 'Status Final');
    req(idVistoria, 'ID da Vistoria');
    final precisaObs = existePendenciaComercial.toLowerCase() == 'sim'
        && pendenciaSanada.toLowerCase() == 'sim';
    // A planilha possui duas colunas "Observação". Aceitamos que o valor
    // obrigatório esteja em qualquer uma delas para compatibilizar com dados
    // existentes onde apenas a segunda foi preenchida.
    final obsPreenchida = (observacao ?? '').trim().isNotEmpty
        || (observacao2 ?? '').trim().isNotEmpty;
    if (precisaObs && !obsPreenchida) {
      missing.add('Observação (uma das colunas) obrigatória quando pendência existe e foi sanada');
    }
    if (missing.isNotEmpty) {
      throw Exception('Campos obrigatórios ausentes: ${missing.join(', ')}');
    }
  }

  /// Observação consolidada (prioriza a primeira, senão segunda).
  String? get observacaoUnica =>
      (observacao != null && observacao!.trim().isNotEmpty)
          ? observacao
          : (observacao2 != null && observacao2!.trim().isNotEmpty)
              ? observacao2
              : null;

  /// Converte para a lista (ordem das colunas) para append.
  List<Object> toRow() {
    return [
      numeroSei,
      empreendedor,
      cpfCnpj,
      statusConstrucao,
      viabilidadeAgua,
      viabilidadeEsgoto,
      dataVisita,
      matricula1,
      matricula1TemDebito,
      valorDebitoMatricula1,
      matricula2 ?? '',
      matricula2TemDebito ?? '',
      valorDebitoMatricula2 ?? '',
      matricula3 ?? '',
      matricula3TemDebito ?? '',
      valorDebitoMatricula3 ?? '',
      matricula4 ?? '',
      matricula4TemDebito ?? '',
      valorDebitoMatricula4 ?? '',
      matricula5 ?? '',
      matricula5TemDebito ?? '',
      valorDebitoMatricula5 ?? '',
      coordenada,
      caminhosFotos,
      video,
      lembreteRevisita,
      lembreteRevisita2,
      suspeitaFraude,
      fotosFraude ?? '',
      existePendenciaComercial,
      observacao ?? '',
      pendenciaSanada,
      observacao2 ?? '',
      statusFinal,
      idVistoria,
    ];
  }

  static Vistoria fromRow(List<Object?> row) {
    // Expand row to expected length
    final r = List<Object?>.from(row);
    while (r.length < headerOrdered.length) { r.add(null); }
    return Vistoria(
      numeroSei: '${r[0] ?? ''}',
      empreendedor: '${r[1] ?? ''}',
      cpfCnpj: '${r[2] ?? ''}',
      statusConstrucao: '${r[3] ?? ''}',
      viabilidadeAgua: '${r[4] ?? ''}',
      viabilidadeEsgoto: '${r[5] ?? ''}',
      dataVisita: '${r[6] ?? ''}',
      matricula1: '${r[7] ?? ''}',
      matricula1TemDebito: '${r[8] ?? ''}',
      valorDebitoMatricula1: '${r[9] ?? ''}',
      matricula2: _emptyToNull(r[10]),
      matricula2TemDebito: _emptyToNull(r[11]),
      valorDebitoMatricula2: _emptyToNull(r[12]),
      matricula3: _emptyToNull(r[13]),
      matricula3TemDebito: _emptyToNull(r[14]),
      valorDebitoMatricula3: _emptyToNull(r[15]),
      matricula4: _emptyToNull(r[16]),
      matricula4TemDebito: _emptyToNull(r[17]),
      valorDebitoMatricula4: _emptyToNull(r[18]),
      matricula5: _emptyToNull(r[19]),
      matricula5TemDebito: _emptyToNull(r[20]),
      valorDebitoMatricula5: _emptyToNull(r[21]),
      coordenada: '${r[22] ?? ''}',
      caminhosFotos: '${r[23] ?? ''}',
      video: '${r[24] ?? ''}',
      lembreteRevisita: '${r[25] ?? ''}',
      lembreteRevisita2: '${r[26] ?? ''}',
      suspeitaFraude: '${r[27] ?? ''}',
      fotosFraude: _emptyToNull(r[28]),
      existePendenciaComercial: '${r[29] ?? ''}',
      observacao: _emptyToNull(r[30]),
      pendenciaSanada: '${r[31] ?? ''}',
      observacao2: _emptyToNull(r[32]),
      statusFinal: '${r[33] ?? ''}',
      idVistoria: '${r[34] ?? ''}',
    );
  }

  static String? _emptyToNull(Object? o) {
    final s = (o ?? '').toString();
    return s.trim().isEmpty ? null : s;
  }
}
