import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:google_sheet/services/inspection_service.dart';
import 'package:google_sheet/services/export_service.dart';
import 'package:google_sheet/models/vistoria.dart';
import 'package:google_sheet/wizard/vistoria_wizard.dart';

class DashboardScreen extends StatefulWidget {
  final String spreadsheetId;
  final String sheetName;
  const DashboardScreen({Key? key, required this.spreadsheetId, required this.sheetName}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int total = 0;
  int concluidas = 0;
  int rascunhos = 0;
  int pendenciaComercial = 0;
  int revisitas = 0;
  int notificacoes = 0; // placeholder para futuros alerts

  String filtroStatus = 'Todos';
  DateTime? filtroInicio;
  DateTime? filtroFim;
  final TextEditingController buscaController = TextEditingController();

  List<int> vistoriasPorMes = List.filled(12, 0);
  Map<String, double> statusData = {
    'Concluídas': 0,
    'Rascunhos': 0,
    'Pendência Comercial': 0,
    'Revisitas': 0,
  };

  List<Vistoria> vistorias = [];
  final InspectionService _inspectionService = InspectionService();
  final ExportService _exportService = ExportService();
  bool _loading = true;

  @override
  void dispose() {
    buscaController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
    });
    try {
      final items = await _inspectionService.fetchInspections(spreadsheetId: widget.spreadsheetId, sheetName: widget.sheetName);
      setState(() {
        vistorias = items;
      });
      _recomputeStats();
    } catch (e) {
      // log
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _recomputeStats() {
    total = vistorias.length;
    concluidas = vistorias.where((v) => v.statusFinal.toLowerCase().contains('concl')).length;
    rascunhos = vistorias.where((v) => v.statusFinal.toLowerCase().contains('rasc')).length;
    pendenciaComercial = vistorias.where((v) => v.existePendenciaComercial.toLowerCase() == 'sim').length;
    revisitas = vistorias.where((v) => v.lembreteRevisita.toLowerCase() == 'sim' || (v.lembreteRevisita2.trim().isNotEmpty)).length;
    // Distribuição por mês (usa dataVisita)
    final counts = List<int>.filled(12, 0);
    for (final v in vistorias) {
      final parts = v.dataVisita.split('/');
      if (parts.length == 3) {
        final m = int.tryParse(parts[1]);
        if (m != null && m >= 1 && m <= 12) counts[m - 1]++;
      }
    }
    vistoriasPorMes = counts;
    statusData = {
      'Concluídas': concluidas.toDouble(),
      'Rascunhos': rascunhos.toDouble(),
      'Pendência Comercial': pendenciaComercial.toDouble(),
      'Revisitas': revisitas.toDouble(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications),
                onPressed: () {},
              ),
              if (notificacoes > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      '$notificacoes',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Reset wizard with context
          VistoriaWizard.instance.reset(spreadsheetId: widget.spreadsheetId, sheetName: widget.sheetName);
          Navigator.pushNamed(context, '/form1');
        },
        backgroundColor: Colors.indigo,
        child: const Icon(Icons.add),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 600;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildStatusGrid(isWide),
                const SizedBox(height: 16),
                _buildChartsCard(),
                const SizedBox(height: 16),
                _buildFiltersCard(),
                const SizedBox(height: 16),
                _buildVistoriasList(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusGrid(bool isWide) {
    final cards = [
      _statusCard('Total', total, Colors.indigo, Icons.list_alt),
      _statusCard('Concluídas', concluidas, Colors.green, Icons.check_circle),
      _statusCard('Rascunhos', rascunhos, Colors.grey, Icons.edit),
      _statusCard('Pend. Comercial', pendenciaComercial, Colors.purple, Icons.warning),
      _statusCard('Revisitas', revisitas, Colors.red, Icons.calendar_today),
    ];

    return GridView.count(
      crossAxisCount: isWide ? 5 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.5,
      children: cards,
    );
  }

  Widget _buildChartsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Vistorias por Mês', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            SizedBox(
              height: 160,
              child: LineChart(
                LineChartData(
                  lineTouchData: LineTouchData(
                    handleBuiltInTouches: true,
                    touchTooltipData: LineTouchTooltipData(
                      // Updated: fl_chart removed tooltipBgColor; use getTooltipColor callback instead
                      getTooltipColor: (spot) => Colors.indigo,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((t) {
                          return LineTooltipItem('${t.y.toInt()}', const TextStyle(color: Colors.white, fontWeight: FontWeight.bold));
                        }).toList();
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          const meses = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];
                          final idx = value.toInt() % 12;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              meses[idx],
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 2,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey.withOpacity(0.15),
                        strokeWidth: 1,
                      );
                    },
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      bottom: BorderSide(color: Colors.grey.withOpacity(0.2)),
                      left: BorderSide(color: Colors.grey.withOpacity(0.2)),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(vistoriasPorMes.length, (i) => FlSpot(i.toDouble(), vistoriasPorMes[i].toDouble())),
                      isCurved: true,
                      color: Colors.indigo,
                      barWidth: 2.5,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                          radius: 4,
                          color: Colors.indigo,
                          strokeWidth: 1,
                          strokeColor: Colors.white,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.indigo.withOpacity(0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Proporção de Status', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            // Proporção por status em coluna (barra horizontal por linha)
            Builder(builder: (context) {
              final total = statusData.values.fold<double>(0, (prev, v) => prev + v);
              if (total == 0) return const Text('Sem dados de status');
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: statusData.entries.map((e) {
                  final color = _pieColor(e.key);
                  final pct = (e.value / total).clamp(0.0, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600))),
                            const SizedBox(width: 8),
                            Text('${e.value.toInt()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 12,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: pct,
                              valueColor: AlwaysStoppedAnimation<Color>(color),
                              backgroundColor: color.withOpacity(0.15),
                              minHeight: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltersCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Filtros', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(
            controller: buscaController,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Buscar por SEI, empreendedor ou matrícula'),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: filtroStatus,
                decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Status'),
                items: ['Todos', 'Concluídas', 'Rascunhos', 'Pend. Comercial', 'Revisitas']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (val) => setState(() => filtroStatus = val ?? 'Todos'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: _dateField(label: 'Data início', value: filtroInicio, onPicked: (d) => setState(() => filtroInicio = d))),
            const SizedBox(width: 12),
            Expanded(child: _dateField(label: 'Data fim', value: filtroFim, onPicked: (d) => setState(() => filtroFim = d))),
          ])
        ]),
      ),
    );
  }

  Widget _dateField({required String label, DateTime? value, required ValueChanged<DateTime?> onPicked}) {
    final text = value != null ? DateFormat('dd/MM/yyyy').format(value) : '';
    final controller = TextEditingController(text: text);
    return TextField(
      controller: controller,
      readOnly: true,
      decoration: InputDecoration(border: const OutlineInputBorder(), labelText: label, prefixIcon: const Icon(Icons.date_range)),
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
        onPicked(picked);
      },
    );
  }

  Widget _buildVistoriasList() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Lista de Vistorias', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Row(children: [
              ElevatedButton.icon(
                  onPressed: vistorias.isEmpty ? null : () async {
                    final file = await _exportService.exportarCSV(vistorias);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('CSV salvo em: ${file.path}')));
                  },
                  icon: const Icon(Icons.download),
                  label: const Text('Exportar CSV')),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                  onPressed: vistorias.isEmpty ? null : () async {
                    final file = await _exportService.exportarPDF(vistorias);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF salvo em: ${file.path}')));
                  },
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Exportar PDF')),
            ])
          ]),
          const SizedBox(height: 12),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (vistorias.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Nenhuma vistoria encontrada')))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: vistorias.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final v = vistorias[index];
                final dataVisita = v.dataVisita; // já vem formatado dd/MM/yyyy
                return ListTile(
                  leading: _statusIcon(v.statusFinal),
                  title: Text('SEI: ${v.numeroSei}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${v.empreendedor}\nMatrícula 1: ${v.matricula1} • Data: $dataVisita'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (v.existePendenciaComercial.toLowerCase() == 'sim') _tag(Icons.warning, 'Pendência', Colors.purple),
                    if (v.lembreteRevisita.toLowerCase() == 'sim' || v.lembreteRevisita2.trim().isNotEmpty) _tag(Icons.calendar_today, 'Revisita', Colors.red),
                  ]),
                  onTap: () {},
                );
              },
            )
        ]),
      ),
    );
  }

  Widget _tag(IconData icon, String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: color, size: 14), const SizedBox(width: 6), Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600))]),
    );
  }

  Widget _statusCard(String label, int value, Color color, IconData icon) {
    return Card(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: color, size: 28), const SizedBox(height: 8), Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text(label, textAlign: TextAlign.center)]),
      ),
    );
  }

  Color _pieColor(String status) {
    switch (status) {
      case 'Concluídas':
        return Colors.green;
      case 'Rascunhos':
        return Colors.grey;
      case 'Pendência Comercial':
        return Colors.purple;
      case 'Revisitas':
        return Colors.red;
      default:
        return Colors.indigo;
    }
  }

  Widget _statusIcon(String statusFinal) {
    final s = statusFinal.toLowerCase();
    if (s.contains('concl')) {
      return CircleAvatar(backgroundColor: Colors.green.shade100, child: const Icon(Icons.check_circle, color: Colors.green));
    } else if (s.contains('rasc')) {
      return CircleAvatar(backgroundColor: Colors.grey.shade100, child: const Icon(Icons.edit, color: Colors.grey));
    } else if (s.contains('revis')) {
      return CircleAvatar(backgroundColor: Colors.red.shade100, child: const Icon(Icons.calendar_today, color: Colors.red));
    }
    return CircleAvatar(backgroundColor: Colors.indigo.shade100, child: const Icon(Icons.assignment, color: Colors.indigo));
  }

  // ... no additional helpers
}
