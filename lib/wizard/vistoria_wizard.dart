import 'package:intl/intl.dart';
import 'dart:io';
import 'package:google_sheet/models/vistoria.dart';

/// Armazena estado temporário das telas passo a passo de criação de Vistoria.
/// Uso: VistoriaWizard.instance.reset(); e depois ir preenchendo campos.
class VistoriaWizard {
  VistoriaWizard._internal();
  static final VistoriaWizard instance = VistoriaWizard._internal();

  // Spreadsheet context
  String? spreadsheetId;
  String? sheetName;

  // Modo de edição
  bool isEditing = false;
  int? editingRowNumber;
  String? editingIdVistoria;

  // Passo 1
  String numeroSei = '';
  String empreendedor = '';
  String cpfCnpj = '';
  String statusConstrucao = 'Não iniciada';
  String viabilidadeAgua = 'Não';
  String viabilidadeEsgoto = 'Não';
  DateTime? dataVisita;
  // Lista de matrículas coletadas no passo 1. Cada mapa possui:
  // numero, debito(bool), valor
  List<Map<String, dynamic>> matriculas = [];

  // Passo 2
  String? coordenada; // lat,long
  List<File> fotosFiles = []; // arquivos locais para upload
  File? videoFile; // arquivo local para upload
  List<String> fotos = []; // links do Drive após upload
  String? video; // link do Drive após upload
  bool lembreteRevisita = false;
  DateTime? dataRevisita;

  // Passo 3
  bool suspeitaFraude = false;
  List<File> fotosFraudeFiles = []; // arquivos locais para upload
  List<String> fotosFraude = []; // links do Drive após upload (max 3)
  bool existePendenciaComercial = false;
  bool pendenciaComercialSanada = false;
  String? observacaoPendencia; // primeira coluna Observação
  String? observacaoPendenciaSanada; // segunda coluna Observação

  // Passo 4
  String statusFinal = 'Rascunho';

  void reset({String? spreadsheetId, String? sheetName}) {
    this.spreadsheetId = spreadsheetId;
    this.sheetName = sheetName;
    isEditing = false;
    editingRowNumber = null;
    editingIdVistoria = null;
    numeroSei = '';
    empreendedor = '';
    cpfCnpj = '';
    statusConstrucao = 'Não iniciada';
    viabilidadeAgua = 'Não';
    viabilidadeEsgoto = 'Não';
    dataVisita = null;
    matriculas = [];
    coordenada = null;
    fotosFiles = [];
    videoFile = null;
    fotos = [];
    video = null;
    lembreteRevisita = false;
    dataRevisita = null;
    suspeitaFraude = false;
    fotosFraudeFiles = [];
    fotosFraude = [];
    existePendenciaComercial = false;
    pendenciaComercialSanada = false;
    observacaoPendencia = null;
    observacaoPendenciaSanada = null;
    statusFinal = 'Rascunho';
  }

  /// Carrega dados de uma vistoria existente para edição.
  void loadFromVistoria({
    required String spreadsheetId,
    required String sheetName,
    required Vistoria vistoria,
    required int rowNumber,
  }) {
    reset(spreadsheetId: spreadsheetId, sheetName: sheetName);
    isEditing = true;
    editingRowNumber = rowNumber;
    editingIdVistoria = vistoria.idVistoria;
    
    // Passo 1
    numeroSei = vistoria.numeroSei;
    empreendedor = vistoria.empreendedor;
    cpfCnpj = vistoria.cpfCnpj;
    statusConstrucao = _normalizeStatusConstrucao(vistoria.statusConstrucao);
    viabilidadeAgua = _normalizeSimNao(vistoria.viabilidadeAgua);
    viabilidadeEsgoto = _normalizeSimNao(vistoria.viabilidadeEsgoto);
    dataVisita = _parseDate(vistoria.dataVisita);
    
    // Matrículas
    matriculas = [];
    if (vistoria.matricula1.isNotEmpty) {
      matriculas.add({
        'numero': vistoria.matricula1,
        'debito': vistoria.matricula1TemDebito.toLowerCase() == 'sim',
        'valor': vistoria.valorDebitoMatricula1,
      });
    }
    if (vistoria.matricula2 != null && vistoria.matricula2!.isNotEmpty) {
      matriculas.add({
        'numero': vistoria.matricula2!,
        'debito': vistoria.matricula2TemDebito?.toLowerCase() == 'sim',
        'valor': vistoria.valorDebitoMatricula2 ?? '',
      });
    }
    if (vistoria.matricula3 != null && vistoria.matricula3!.isNotEmpty) {
      matriculas.add({
        'numero': vistoria.matricula3!,
        'debito': vistoria.matricula3TemDebito?.toLowerCase() == 'sim',
        'valor': vistoria.valorDebitoMatricula3 ?? '',
      });
    }
    if (vistoria.matricula4 != null && vistoria.matricula4!.isNotEmpty) {
      matriculas.add({
        'numero': vistoria.matricula4!,
        'debito': vistoria.matricula4TemDebito?.toLowerCase() == 'sim',
        'valor': vistoria.valorDebitoMatricula4 ?? '',
      });
    }
    if (vistoria.matricula5 != null && vistoria.matricula5!.isNotEmpty) {
      matriculas.add({
        'numero': vistoria.matricula5!,
        'debito': vistoria.matricula5TemDebito?.toLowerCase() == 'sim',
        'valor': vistoria.valorDebitoMatricula5 ?? '',
      });
    }
    
    // Passo 2
    coordenada = vistoria.coordenada.isNotEmpty ? vistoria.coordenada : null;
    fotos = vistoria.caminhosFotos.isNotEmpty 
        ? vistoria.caminhosFotos.split('; ').where((s) => s.isNotEmpty).toList() 
        : [];
    video = vistoria.video.isNotEmpty ? vistoria.video : null;
    lembreteRevisita = vistoria.lembreteRevisita.toLowerCase() == 'sim';
    dataRevisita = _parseDate(vistoria.lembreteRevisita2);
    
    // Passo 3
    suspeitaFraude = vistoria.suspeitaFraude.toLowerCase() == 'sim';
    fotosFraude = vistoria.fotosFraude != null && vistoria.fotosFraude!.isNotEmpty
        ? vistoria.fotosFraude!.split(':').where((s) => s.isNotEmpty).toList()
        : [];
    existePendenciaComercial = vistoria.existePendenciaComercial.toLowerCase() == 'sim';
    pendenciaComercialSanada = vistoria.pendenciaSanada.toLowerCase() == 'sim';
    observacaoPendencia = vistoria.observacao;
    observacaoPendenciaSanada = vistoria.observacao2;
    
    // Passo 4
    statusFinal = vistoria.statusFinal.isNotEmpty ? vistoria.statusFinal : 'Rascunho';
  }

  /// Normaliza valor de Status da Construção para corresponder aos itens do dropdown
  String _normalizeStatusConstrucao(String value) {
    final lower = value.toLowerCase().trim();
    if (lower.contains('iniciada') && !lower.contains('não')) {
      return 'Iniciada';
    }
    return 'Não iniciada'; // default
  }

  /// Normaliza valor Sim/Não para corresponder aos itens do dropdown
  String _normalizeSimNao(String value) {
    final lower = value.toLowerCase().trim();
    if (lower == 'sim' || lower == 's') {
      return 'Sim';
    }
    return 'Não'; // default
  }

  DateTime? _parseDate(String dateStr) {
    if (dateStr.isEmpty) return null;
    try {
      final parts = dateStr.split('/');
      if (parts.length == 3) {
        final day = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        final year = int.parse(parts[2]);
        return DateTime(year, month, day);
      }
    } catch (_) {}
    return null;
  }

  String get dataVisitaFormatada => dataVisita == null ? '' : DateFormat('dd/MM/yyyy').format(dataVisita!);
  String get dataRevisitaFormatada => dataRevisita == null ? '' : DateFormat('dd/MM/yyyy').format(dataRevisita!);

  /// Concatena fotos com separador '; '
  String get caminhosFotos => fotos.join('; ');
  /// Concatena fotos fraude com separador ':'
  String get caminhosFotosFraude => fotosFraude.join(':');
  
  /// Verifica se há arquivos pendentes de upload
  bool get temArquivosPendentes => fotosFiles.isNotEmpty || videoFile != null || fotosFraudeFiles.isNotEmpty;
}
