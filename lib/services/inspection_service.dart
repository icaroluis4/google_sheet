import 'package:google_sheet/services/sheets_service.dart';
import 'package:google_sheet/models/vistoria.dart';

/// Serviço simples de leitura de vistorias para o Dashboard.
class InspectionService {
  final _sheets = SheetsService.instance;

  Future<List<Vistoria>> fetchInspections({required String spreadsheetId, required String sheetName}) async {
    final sheet = sheetName.contains(' ') ? "'${sheetName}'" : sheetName;
    final range = '$sheet!A:AI';
    return _sheets.listVistorias(spreadsheetId: spreadsheetId, range: range);
  }

  /// Busca vistorias com o número da linha para edição/deleção.
  Future<List<(Vistoria, int)>> fetchInspectionsWithRowNumber({
    required String spreadsheetId,
    required String sheetName,
  }) async {
    final sheet = sheetName.contains(' ') ? "'$sheetName'" : sheetName;
    final range = '$sheet!A:AI';
    return _sheets.listVistoriasWithRowNumber(spreadsheetId: spreadsheetId, range: range);
  }

  /// Atualiza uma vistoria existente.
  Future<void> updateInspection({
    required String spreadsheetId,
    required String sheetName,
    required int rowNumber,
    required Vistoria vistoria,
  }) async {
    await _sheets.updateVistoria(
      spreadsheetId: spreadsheetId,
      sheetName: sheetName,
      rowNumber: rowNumber,
      vistoria: vistoria,
    );
  }

  /// Deleta uma vistoria.
  Future<void> deleteInspection({
    required String spreadsheetId,
    required String sheetName,
    required int rowNumber,
  }) async {
    await _sheets.deleteVistoria(
      spreadsheetId: spreadsheetId,
      sheetName: sheetName,
      rowNumber: rowNumber,
    );
  }
}
