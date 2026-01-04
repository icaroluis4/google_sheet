import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_sheet/services/inspection_service.dart';
import 'package:google_sheet/services/export_service.dart';
import 'package:google_sheet/models/vistoria.dart';
import 'package:google_sheet/wizard/vistoria_wizard.dart';
import 'package:google_sheet/integrate/vistoria_detail_screen.dart';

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

  List<(Vistoria, int)> vistoriasWithRow = []; // Lista com vistoria e número da linha
  List<Vistoria> get vistorias => vistoriasWithRow.map((e) => e.$1).toList();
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
      final items = await _inspectionService.fetchInspectionsWithRowNumber(
        spreadsheetId: widget.spreadsheetId, 
        sheetName: widget.sheetName,
      );
      setState(() {
        vistoriasWithRow = items;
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
                      // Updated to new fl_chart API: use getTooltipColor instead of deprecated/removed tooltipBackgroundColor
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 500;
            
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header com botão limpar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Filtros', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    if (_hasActiveFilters())
                      TextButton.icon(
                        onPressed: _clearFilters,
                        icon: const Icon(Icons.clear_all, size: 18),
                        label: const Text('Limpar'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey.shade600,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                // Campo de busca
                TextField(
                  controller: buscaController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: 'Buscar por SEI, empreendedor ou matrícula',
                    border: const OutlineInputBorder(),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    suffixIcon: buscaController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () {
                              buscaController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                // Filtros em layout responsivo
                if (isCompact) ...[
                  // Layout vertical para telas pequenas
                  DropdownButtonFormField<String>(
                    value: filtroStatus,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Status',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    ),
                    items: ['Todos', 'Concluídas', 'Rascunhos', 'Pend. Comercial', 'Revisitas']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) => setState(() => filtroStatus = val ?? 'Todos'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _dateField(
                          label: 'De',
                          value: filtroInicio,
                          onPicked: (d) => setState(() => filtroInicio = d),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _dateField(
                          label: 'Até',
                          value: filtroFim,
                          onPicked: (d) => setState(() => filtroFim = d),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  // Layout horizontal para telas maiores
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          value: filtroStatus,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'Status',
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                          ),
                          items: ['Todos', 'Concluídas', 'Rascunhos', 'Pend. Comercial', 'Revisitas']
                              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (val) => setState(() => filtroStatus = val ?? 'Todos'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: _dateField(
                          label: 'Data início',
                          value: filtroInicio,
                          onPicked: (d) => setState(() => filtroInicio = d),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: _dateField(
                          label: 'Data fim',
                          value: filtroFim,
                          onPicked: (d) => setState(() => filtroFim = d),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  bool _hasActiveFilters() {
    return filtroStatus != 'Todos' || 
           filtroInicio != null || 
           filtroFim != null || 
           buscaController.text.isNotEmpty;
  }

  void _clearFilters() {
    setState(() {
      filtroStatus = 'Todos';
      filtroInicio = null;
      filtroFim = null;
      buscaController.clear();
    });
  }

  /// Retorna a lista de vistorias aplicando todos os filtros ativos
  List<(Vistoria, int)> get _vistoriasFiltradas {
    return vistoriasWithRow.where((item) {
      final v = item.$1;
      // Filtro de busca (SEI, empreendedor ou matrícula)
      final busca = buscaController.text.toLowerCase().trim();
      if (busca.isNotEmpty) {
        final matchSei = v.numeroSei.toLowerCase().contains(busca);
        final matchEmpreendedor = v.empreendedor.toLowerCase().contains(busca);
        final matchMatricula = v.matricula1.toLowerCase().contains(busca);
        if (!matchSei && !matchEmpreendedor && !matchMatricula) {
          return false;
        }
      }

      // Filtro de status
      if (filtroStatus != 'Todos') {
        final statusLower = v.statusFinal.toLowerCase();
        switch (filtroStatus) {
          case 'Concluídas':
            if (!statusLower.contains('concl')) return false;
            break;
          case 'Rascunhos':
            if (!statusLower.contains('rasc')) return false;
            break;
          case 'Pend. Comercial':
            if (v.existePendenciaComercial.toLowerCase() != 'sim') return false;
            break;
          case 'Revisitas':
            final hasRevisita = v.lembreteRevisita.toLowerCase() == 'sim' || 
                               v.lembreteRevisita2.trim().isNotEmpty;
            if (!hasRevisita) return false;
            break;
        }
      }

      // Filtro de data
      final dataVistoria = _parseDate(v.dataVisita);
      if (dataVistoria != null) {
        if (filtroInicio != null) {
          final inicio = DateTime(filtroInicio!.year, filtroInicio!.month, filtroInicio!.day);
          if (dataVistoria.isBefore(inicio)) return false;
        }
        if (filtroFim != null) {
          final fim = DateTime(filtroFim!.year, filtroFim!.month, filtroFim!.day, 23, 59, 59);
          if (dataVistoria.isAfter(fim)) return false;
        }
      } else {
        // Se não conseguiu parsear a data e há filtro de data ativo, exclui
        if (filtroInicio != null || filtroFim != null) return false;
      }

      return true;
    }).toList();
  }

  /// Converte string dd/MM/yyyy para DateTime
  DateTime? _parseDate(String dateStr) {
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

  Widget _dateField({required String label, DateTime? value, required ValueChanged<DateTime?> onPicked}) {
    final text = value != null ? DateFormat('dd/MM/yyyy').format(value) : '';
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );
        onPicked(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          prefixIcon: const Icon(Icons.calendar_today, size: 20),
          suffixIcon: value != null
              ? IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => onPicked(null),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                )
              : null,
        ),
        child: Text(
          text.isNotEmpty ? text : 'Selecionar',
          style: TextStyle(
            color: text.isNotEmpty ? Colors.black87 : Colors.grey.shade500,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildVistoriasList() {
    final listaFiltrada = _vistoriasFiltradas;
    final totalFiltrado = listaFiltrada.length;
    final totalGeral = vistorias.length;
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Lista de Vistorias', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (_hasActiveFilters())
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Exibindo $totalFiltrado de $totalGeral',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ),
              ],
            ),
            ElevatedButton.icon(
              onPressed: listaFiltrada.isEmpty ? null : () async {
                final vistoriasParaExportar = listaFiltrada.map((e) => e.$1).toList();
                final file = await _exportService.exportarExcel(vistoriasParaExportar);
                if (!mounted) return;
                await SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(file.path)],
                    subject: 'Vistorias - Exportação Excel',
                    text: 'Relatório de vistorias exportado em ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                  ),
                );
              },
              icon: const Icon(Icons.share, size: 18),
              label: const Text('Exportar Excel'),
            )
          ]),
          const SizedBox(height: 12),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (vistorias.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Nenhuma vistoria encontrada')))
          else if (listaFiltrada.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.filter_list_off, size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    Text(
                      'Nenhuma vistoria encontrada com os filtros aplicados',
                      style: TextStyle(color: Colors.grey.shade600),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: listaFiltrada.length,
              itemBuilder: (context, index) {
                final item = listaFiltrada[index];
                final v = item.$1;
                final rowNumber = item.$2;
                return _buildVistoriaCard(v, rowNumber);
              },
            )
        ]),
      ),
    );
  }

  Widget _buildVistoriaCard(Vistoria v, int rowNumber) {
    final hasPendencia = v.existePendenciaComercial.toLowerCase() == 'sim';
    final hasRevisita = v.lembreteRevisita.toLowerCase() == 'sim' || v.lembreteRevisita2.trim().isNotEmpty;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (context) => VistoriaDetailScreen(
                vistoria: v,
                rowNumber: rowNumber,
                spreadsheetId: widget.spreadsheetId,
                sheetName: widget.sheetName,
              ),
            ),
          );
          // Recarrega se houve alteração (edição ou exclusão)
          if (result == true) {
            _loadData();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Status icon + SEI + Tags
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _statusIcon(v.statusFinal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('SEI: ', style: TextStyle(color: Colors.grey, fontSize: 13)),
                            Expanded(
                              child: SelectableText(
                                v.numeroSei,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  fontFamily: 'monospace',
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          v.empreendedor,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Info row: Matrícula + Data
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _infoItem(Icons.badge_outlined, 'Matrícula', v.matricula1),
                    ),
                    Container(width: 1, height: 30, color: Colors.grey.shade300),
                    Expanded(
                      child: _infoItem(Icons.calendar_today_outlined, 'Data', v.dataVisita),
                    ),
                  ],
                ),
              ),
              // Tags row (se houver)
              if (hasPendencia || hasRevisita) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (hasPendencia) _tag(Icons.warning_amber_rounded, 'Pendência Comercial', Colors.purple),
                    if (hasRevisita) _tag(Icons.event_repeat, 'Revisita Agendada', Colors.red),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoItem(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                Text(
                  value.isNotEmpty ? value : '-',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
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
}
