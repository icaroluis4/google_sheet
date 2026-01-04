import 'dart:async';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis/drive/v3.dart' as drive;
import '../models/vistoria.dart';
import 'drive_service.dart';

/// Service responsável por autenticação e operações básicas na Google Sheets API.
/// Pré-requisitos:
/// - Habilitar Google Sheets API (e Google Drive API para upload de mídia)
/// - Configurar OAuth consent screen e credenciais
/// - Substituir [spreadsheetIdDefault] com o ID real da planilha ou definir na UI
class SheetsService {
  SheetsService._internal();
  static final SheetsService instance = SheetsService._internal();

  final _googleSignIn = GoogleSignIn(
    scopes: <String>[
      sheets.SheetsApi.spreadsheetsScope,
      drive.DriveApi.driveFileScope, // Para upload de arquivos no Drive
    ],
  );

  GoogleSignInAccount? _currentUser;
  sheets.SheetsApi? _sheetsApi;

  GoogleSignInAccount? get user => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  
  /// Expõe o GoogleSignIn para uso pelo DriveService
  GoogleSignIn get googleSignIn => _googleSignIn;

  // Substitua por um ID de planilha real depois (parte após /d/ na URL)
  String? spreadsheetIdDefault;

  final _authStateStreamController = StreamController<GoogleSignInAccount?>.broadcast();
  Stream<GoogleSignInAccount?> get authStateChanges => _authStateStreamController.stream;

  Future<void> signIn() async {
    final account = await _googleSignIn.signIn();
    _currentUser = account;
    _authStateStreamController.add(account);
    if (account != null) {
      await _prepareApis();
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.disconnect();
    _currentUser = null;
    _sheetsApi = null;
    DriveService.instance.clearCache();
    _authStateStreamController.add(null);
  }

  Future<void> _prepareApis() async {
    final client = await _googleSignIn.authenticatedClient();
    if (client == null) {
      throw Exception('Falha ao obter cliente autenticado');
    }
    _sheetsApi = sheets.SheetsApi(client);
    // Inicializa também o DriveService com o mesmo cliente
    await DriveService.instance.initialize(_googleSignIn);
  }

  Future<List<List<Object?>>?> readRange({
    required String spreadsheetId,
    required String range,
  }) async {
    final api = _sheetsApi;
    if (api == null) throw Exception('SheetsApi não inicializada. Usuário logado?');

    final response = await api.spreadsheets.values.get(spreadsheetId, range);
    return response.values;
  }

  Future<void> updateRange({
    required String spreadsheetId,
    required String range,
    required List<List<Object>> values,
    bool asUserEntered = true,
  }) async {
    final api = _sheetsApi;
    if (api == null) throw Exception('SheetsApi não inicializada. Usuário logado?');

    final valueRange = sheets.ValueRange(values: values);
    await api.spreadsheets.values.update(
      valueRange,
      spreadsheetId,
      range,
      valueInputOption: asUserEntered ? 'USER_ENTERED' : 'RAW',
    );
  }

  Future<void> appendRows({
    required String spreadsheetId,
    required String range,
    required List<List<Object>> values,
    bool asUserEntered = true,
  }) async {
    final api = _sheetsApi;
    if (api == null) throw Exception('SheetsApi não inicializada. Usuário logado?');

    final valueRange = sheets.ValueRange(values: values);
    await api.spreadsheets.values.append(
      valueRange,
      spreadsheetId,
      range,
      valueInputOption: asUserEntered ? 'USER_ENTERED' : 'RAW',
      insertDataOption: 'INSERT_ROWS',
    );
  }

  /// Lista vistorias a partir de um range completo que inclui cabeçalho.
  /// [range] deve começar na linha 1 para capturar o header.
  Future<List<Vistoria>> listVistorias({
    required String spreadsheetId,
    required String range,
  }) async {
    final rows = await readRange(spreadsheetId: spreadsheetId, range: range) ?? [];
    if (rows.isEmpty) return [];
    // Remover header se primeira linha bater com os cabeçalhos esperados (parcial ok)
    final header = rows.first.map((e) => (e ?? '').toString().trim()).toList();
    final startsWithHeader = header.isNotEmpty && header.first == Vistoria.headerOrdered.first;
    final dataRows = startsWithHeader ? rows.skip(1) : rows;
    return dataRows.map((r) => Vistoria.fromRow(r)).toList();
  }

  /// Adiciona uma nova vistoria ao final da planilha.
  /// [sheetName] nome da aba (ex: Sheet1). Usa append.
  Future<void> addVistoria({
    required String spreadsheetId,
    required String sheetName,
    required Vistoria vistoria,
  }) async {
    vistoria.validate();
    await appendRows(
      spreadsheetId: spreadsheetId,
      range: '$sheetName!A:A', // qualquer coluna para posicionar append
      values: [vistoria.toRow()],
    );
  }
  
  /// Retorna a lista de títulos de abas (worksheets) da planilha. Útil para debug
  /// quando ocorre erro "Unable to parse range" – geralmente indica que o nome
  /// da aba não existe ou tem diferença de acentuação / espaço.
  Future<List<String>> listSheetTitles(String spreadsheetId) async {
    final api = _sheetsApi;
    if (api == null) throw Exception('SheetsApi não inicializada. Usuário logado?');
    final spreadsheet = await api.spreadsheets.get(spreadsheetId);
    final titles = spreadsheet.sheets
            ?.map((s) => s.properties?.title)
            .whereType<String>()
            .toList() ??
        [];
    return titles;
  }

  /// Atualiza uma vistoria existente na planilha.
  /// [rowNumber] é o número da linha na planilha (1-indexed, onde 1 é o header).
  Future<void> updateVistoria({
    required String spreadsheetId,
    required String sheetName,
    required int rowNumber,
    required Vistoria vistoria,
  }) async {
    vistoria.validate();
    final sheet = sheetName.contains(' ') ? "'$sheetName'" : sheetName;
    final range = '$sheet!A$rowNumber:AI$rowNumber';
    await updateRange(
      spreadsheetId: spreadsheetId,
      range: range,
      values: [vistoria.toRow()],
    );
  }

  /// Deleta uma vistoria da planilha removendo a linha.
  /// [rowNumber] é o número da linha na planilha (1-indexed).
  Future<void> deleteVistoria({
    required String spreadsheetId,
    required String sheetName,
    required int rowNumber,
  }) async {
    final api = _sheetsApi;
    if (api == null) throw Exception('SheetsApi não inicializada. Usuário logado?');

    // Primeiro, obtenha o sheetId da aba
    final spreadsheet = await api.spreadsheets.get(spreadsheetId);
    final sheet = spreadsheet.sheets?.firstWhere(
      (s) => s.properties?.title == sheetName,
      orElse: () => throw Exception('Aba "$sheetName" não encontrada'),
    );
    final sheetId = sheet?.properties?.sheetId;
    if (sheetId == null) throw Exception('Não foi possível obter o ID da aba');

    // Cria requisição para deletar a linha
    final deleteRequest = sheets.DeleteDimensionRequest(
      range: sheets.DimensionRange(
        sheetId: sheetId,
        dimension: 'ROWS',
        startIndex: rowNumber - 1, // 0-indexed
        endIndex: rowNumber, // exclusive
      ),
    );

    final batchRequest = sheets.BatchUpdateSpreadsheetRequest(
      requests: [
        sheets.Request(deleteDimension: deleteRequest),
      ],
    );

    await api.spreadsheets.batchUpdate(batchRequest, spreadsheetId);
  }

  /// Lista vistorias com número da linha para edição/deleção.
  Future<List<(Vistoria, int)>> listVistoriasWithRowNumber({
    required String spreadsheetId,
    required String range,
  }) async {
    final rows = await readRange(spreadsheetId: spreadsheetId, range: range) ?? [];
    if (rows.isEmpty) return [];
    
    // Remover header se primeira linha bater com os cabeçalhos esperados
    final header = rows.first.map((e) => (e ?? '').toString().trim()).toList();
    final startsWithHeader = header.isNotEmpty && header.first == Vistoria.headerOrdered.first;
    
    final result = <(Vistoria, int)>[];
    final startRow = startsWithHeader ? 2 : 1; // Se tem header, dados começam na linha 2
    
    for (var i = startsWithHeader ? 1 : 0; i < rows.length; i++) {
      final vistoria = Vistoria.fromRow(rows[i]);
      final rowNumber = startRow + (startsWithHeader ? i - 1 : i);
      result.add((vistoria, rowNumber));
    }
    
    return result;
  }

  void dispose() {
    _authStateStreamController.close();
  }
}
