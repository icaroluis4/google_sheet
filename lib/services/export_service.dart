import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:excel/excel.dart';
import 'package:google_sheet/models/vistoria.dart';

class ExportService {
  Future<File> exportarExcel(List<Vistoria> vistorias) async {
    final excel = Excel.createExcel();
    final sheet = excel['Vistorias'];
    
    // Remove a sheet padrão "Sheet1" se existir
    if (excel.sheets.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }
    
    // Header
    final headers = Vistoria.headerOrdered;
    for (var col = 0; col < headers.length; col++) {
      final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0));
      cell.value = TextCellValue(headers[col]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#4472C4'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      );
    }
    
    // Dados
    for (var rowIdx = 0; rowIdx < vistorias.length; rowIdx++) {
      final row = vistorias[rowIdx].toRow();
      for (var col = 0; col < row.length; col++) {
        final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: rowIdx + 1));
        cell.value = TextCellValue(row[col]?.toString() ?? '');
      }
    }
    
    // Salvar arquivo
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/vistorias_${DateTime.now().millisecondsSinceEpoch}.xlsx');
    final bytes = excel.encode();
    if (bytes != null) {
      await file.writeAsBytes(bytes);
    }
    return file;
  }
}
