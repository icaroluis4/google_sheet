
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_sheet/wizard/vistoria_wizard.dart';
import 'package:google_sheet/models/vistoria.dart';
import 'package:google_sheet/services/sheets_service.dart';
import 'dart:math';

class FormScreenStep4 extends StatefulWidget {
  const FormScreenStep4({super.key});

  @override
  State<FormScreenStep4> createState() => _FormScreenStep4State();
}

class _FormScreenStep4State extends State<FormScreenStep4> {
  String status = 'Rascunho';
  bool _saving = false;
  String? _error;
  final wizard = VistoriaWizard.instance;

  Future<void> _salvar() async {
    setState(() { _error = null; });
    // Build Vistoria from wizard draft
    if (wizard.spreadsheetId == null || wizard.sheetName == null) {
      setState(() { _error = 'Contexto da planilha perdido. Reinicie o fluxo.'; });
      return;
    }
    final matriculas = wizard.matriculas;
    Map<String,dynamic> m(int i) => i < matriculas.length ? matriculas[i] : {'numero':'','debito':false,'valor':''};
    final v = Vistoria(
      numeroSei: wizard.numeroSei,
      empreendedor: wizard.empreendedor,
      cpfCnpj: wizard.cpfCnpj,
      statusConstrucao: wizard.statusConstrucao,
      viabilidadeAgua: wizard.viabilidadeAgua,
      viabilidadeEsgoto: wizard.viabilidadeEsgoto,
      dataVisita: wizard.dataVisitaFormatada,
      matricula1: m(0)['numero'],
      matricula1TemDebito: (m(0)['debito'] as bool) ? 'Sim' : 'Não',
      valorDebitoMatricula1: m(0)['valor'],
      coordenada: wizard.coordenada ?? '',
      caminhosFotos: wizard.caminhosFotos,
      video: wizard.video ?? '',
      lembreteRevisita: wizard.lembreteRevisita ? 'Sim' : 'Não',
      lembreteRevisita2: wizard.dataRevisitaFormatada,
      suspeitaFraude: wizard.suspeitaFraude ? 'Sim' : 'Não',
      existePendenciaComercial: wizard.existePendenciaComercial ? 'Sim' : 'Não',
      pendenciaSanada: wizard.pendenciaComercialSanada ? 'Sim' : 'Não',
      statusFinal: status,
      idVistoria: 'id-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999)}',
      observacao: wizard.observacaoPendencia,
      observacao2: wizard.observacaoPendenciaSanada,
      matricula2: m(1)['numero'].toString().isEmpty ? null : m(1)['numero'],
      matricula2TemDebito: m(1)['numero'].toString().isEmpty ? null : ((m(1)['debito'] as bool) ? 'Sim' : 'Não'),
      valorDebitoMatricula2: m(1)['numero'].toString().isEmpty ? null : m(1)['valor'],
      matricula3: m(2)['numero'].toString().isEmpty ? null : m(2)['numero'],
      matricula3TemDebito: m(2)['numero'].toString().isEmpty ? null : ((m(2)['debito'] as bool) ? 'Sim' : 'Não'),
      valorDebitoMatricula3: m(2)['numero'].toString().isEmpty ? null : m(2)['valor'],
      matricula4: m(3)['numero'].toString().isEmpty ? null : m(3)['numero'],
      matricula4TemDebito: m(3)['numero'].toString().isEmpty ? null : ((m(3)['debito'] as bool) ? 'Sim' : 'Não'),
      valorDebitoMatricula4: m(3)['numero'].toString().isEmpty ? null : m(3)['valor'],
      matricula5: m(4)['numero'].toString().isEmpty ? null : m(4)['numero'],
      matricula5TemDebito: m(4)['numero'].toString().isEmpty ? null : ((m(4)['debito'] as bool) ? 'Sim' : 'Não'),
      valorDebitoMatricula5: m(4)['numero'].toString().isEmpty ? null : m(4)['valor'],
      fotosFraude: wizard.caminhosFotosFraude.isEmpty ? null : wizard.caminhosFotosFraude,
    );
    try {
      v.validate();
    } catch (e) {
      setState(() { _error = e.toString(); });
      return;
    }
    setState(() { _saving = true; });
    try {
      await SheetsService.instance.addVistoria(
        spreadsheetId: wizard.spreadsheetId!,
        sheetName: wizard.sheetName!,
        vistoria: v,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vistoria salva com sucesso.')));
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      if (mounted) setState(() { _saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Finalização e Relatórios')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Finalização',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(
                    labelText: 'Status da Vistoria',
                    border: OutlineInputBorder(),
                    helperText: 'O status pode ser alterado posteriormente',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Rascunho',
                      child: Text('Rascunho'),
                    ),
                    DropdownMenuItem(
                      value: 'Concluído',
                      child: Text('Concluído'),
                    ),
                  ],
                  onChanged: (val) => setState(() => status = val ?? status),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: Text(_saving ? 'Salvando...' : 'Salvar'),
                  onPressed: _saving ? null : _salvar,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.table_chart),
                  label: const Text('Exportar CSV'),
                  onPressed: () {
                    // Exportar CSV
                  },
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Gerar PDF'),
                  onPressed: () {
                    // Gerar PDF
                  },
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  icon: const Icon(Icons.map),
                  label: const Text('Mostrar Mapa'),
                  onPressed: () async {
                    // Exemplo de coordenada, substitua pelo valor real salvo
                    final latitude = -23.5505;
                    final longitude = -46.6333;
                    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$latitude,$longitude');
                    if (await canLaunchUrl(url)) {
                      await launchUrl(url);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Não foi possível abrir o mapa.')),
                      );
                    }
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
