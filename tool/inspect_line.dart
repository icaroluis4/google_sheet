import 'dart:io';

void main() {
  final file = File('lib/main.dart');
  final lines = file.readAsLinesSync();
  final targetIndex = 342; // line 343 (0-based)
  if (targetIndex >= lines.length) {
    // print('Line not found');
    return;
  }
  final line = lines[targetIndex];
  // Uso simbólico para evitar warning de variável não utilizada.
  // (Removido type check redundante: line já é String.)
  if (line.isEmpty) {
    // no-op
  }
  // Debug desativado para evitar warnings de lint:
  // print('LINE 343 RAW:');
  // print(line);
  // print('CODE UNITS:');
  // print(line.codeUnits.join(','));
  // for (var i = 0; i < line.runes.length; i++) {
  //   final ch = String.fromCharCode(line.runes.elementAt(i));
  //   print('[${i+1}] ${ch == ' ' ? 'SPACE' : ch} -> U+${line.runes.elementAt(i).toRadixString(16).toUpperCase()}');
  // }
}
