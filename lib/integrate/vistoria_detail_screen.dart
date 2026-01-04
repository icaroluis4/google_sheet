import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_sheet/models/vistoria.dart';
import 'package:google_sheet/services/inspection_service.dart';
import 'package:google_sheet/wizard/vistoria_wizard.dart';

class VistoriaDetailScreen extends StatefulWidget {
  final Vistoria vistoria;
  final int rowNumber;
  final String spreadsheetId;
  final String sheetName;

  const VistoriaDetailScreen({
    super.key,
    required this.vistoria,
    required this.rowNumber,
    required this.spreadsheetId,
    required this.sheetName,
  });

  @override
  State<VistoriaDetailScreen> createState() => _VistoriaDetailScreenState();
}

class _VistoriaDetailScreenState extends State<VistoriaDetailScreen> {
  bool _deleting = false;
  final _inspectionService = InspectionService();

  Future<void> _confirmarDelecao() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Exclusão'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tem certeza que deseja excluir esta vistoria?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SEI: ${widget.vistoria.numeroSei}', 
                       style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('Empreendedor: ${widget.vistoria.empreendedor}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Esta ação não pode ser desfeita.',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Excluir', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() => _deleting = true);
      try {
        await _inspectionService.deleteInspection(
          spreadsheetId: widget.spreadsheetId,
          sheetName: widget.sheetName,
          rowNumber: widget.rowNumber,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Vistoria excluída com sucesso!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // true indica que houve alteração
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erro ao excluir: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _deleting = false);
      }
    }
  }

  void _editarVistoria() {
    VistoriaWizard.instance.loadFromVistoria(
      spreadsheetId: widget.spreadsheetId,
      sheetName: widget.sheetName,
      vistoria: widget.vistoria,
      rowNumber: widget.rowNumber,
    );
    Navigator.pushNamed(context, '/form1').then((result) {
      // Se voltou da edição e salvou, retorna para o dashboard
      if (result == true && mounted) {
        Navigator.pop(context, true);
      }
    });
  }

  Future<void> _abrirLink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.vistoria;
    final hasPendencia = v.existePendenciaComercial.toLowerCase() == 'sim';
    final hasRevisita = v.lembreteRevisita.toLowerCase() == 'sim' || v.lembreteRevisita2.trim().isNotEmpty;
    final hasFraude = v.suspeitaFraude.toLowerCase() == 'sim';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes da Vistoria'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Editar',
            onPressed: _deleting ? null : _editarVistoria,
          ),
          IconButton(
            icon: _deleting 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.delete),
            tooltip: 'Excluir',
            onPressed: _deleting ? null : _confirmarDelecao,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status e ID
            _buildStatusCard(v),
            const SizedBox(height: 16),
            
            // Informações Principais
            _buildSectionCard(
              title: 'Informações Principais',
              icon: Icons.info_outline,
              children: [
                _buildInfoRow('Nº do SEI', v.numeroSei),
                _buildInfoRow('Empreendedor', v.empreendedor),
                _buildInfoRow('CPF/CNPJ', v.cpfCnpj),
                _buildInfoRow('Status Construção', v.statusConstrucao),
                _buildInfoRow('Data da Visita', v.dataVisita),
              ],
            ),
            const SizedBox(height: 16),

            // Viabilidade
            _buildSectionCard(
              title: 'Viabilidade',
              icon: Icons.water_drop_outlined,
              children: [
                _buildInfoRow('Água', v.viabilidadeAgua, 
                    valueColor: v.viabilidadeAgua.toLowerCase() == 'sim' ? Colors.green : Colors.grey),
                _buildInfoRow('Esgoto', v.viabilidadeEsgoto,
                    valueColor: v.viabilidadeEsgoto.toLowerCase() == 'sim' ? Colors.green : Colors.grey),
              ],
            ),
            const SizedBox(height: 16),

            // Matrículas
            _buildMatriculasCard(v),
            const SizedBox(height: 16),

            // Localização e Mídia
            _buildSectionCard(
              title: 'Localização e Mídia',
              icon: Icons.location_on_outlined,
              children: [
                _buildInfoRow('Coordenada', v.coordenada),
                if (v.caminhosFotos.isNotEmpty)
                  _buildLinksRow('Fotos', v.caminhosFotos.split('; ')),
                if (v.video.isNotEmpty)
                  _buildLinkRow('Vídeo', v.video),
              ],
            ),
            const SizedBox(height: 16),

            // Revisita
            if (hasRevisita)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildSectionCard(
                  title: 'Revisita',
                  icon: Icons.event_repeat,
                  color: Colors.orange,
                  children: [
                    _buildInfoRow('Lembrete', v.lembreteRevisita),
                    if (v.lembreteRevisita2.isNotEmpty)
                      _buildInfoRow('Data Revisita', v.lembreteRevisita2),
                  ],
                ),
              ),

            // Fraude
            if (hasFraude)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildSectionCard(
                  title: 'Suspeita de Fraude',
                  icon: Icons.warning_amber,
                  color: Colors.red,
                  children: [
                    _buildInfoRow('Suspeita', v.suspeitaFraude, 
                        valueColor: Colors.red),
                    if (v.fotosFraude != null && v.fotosFraude!.isNotEmpty)
                      _buildLinksRow('Fotos Fraude', v.fotosFraude!.split(':')),
                  ],
                ),
              ),

            // Pendência Comercial
            if (hasPendencia)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildSectionCard(
                  title: 'Pendência Comercial',
                  icon: Icons.monetization_on_outlined,
                  color: Colors.purple,
                  children: [
                    _buildInfoRow('Existe Pendência', v.existePendenciaComercial),
                    _buildInfoRow('Foi Sanada', v.pendenciaSanada),
                    if (v.observacao != null && v.observacao!.isNotEmpty)
                      _buildInfoRow('Observação', v.observacao!),
                    if (v.observacao2 != null && v.observacao2!.isNotEmpty)
                      _buildInfoRow('Observação 2', v.observacao2!),
                  ],
                ),
              ),

            // ID da Vistoria
            Card(
              color: Colors.grey.shade100,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.tag, size: 18, color: Colors.grey.shade600),
                    const SizedBox(width: 8),
                    Text(
                      'ID: ${v.idVistoria}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _deleting ? null : _confirmarDelecao,
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text('Excluir', style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _deleting ? null : _editarVistoria,
                  icon: const Icon(Icons.edit),
                  label: const Text('Editar Vistoria'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard(Vistoria v) {
    final status = v.statusFinal.toLowerCase();
    Color statusColor;
    IconData statusIcon;
    
    if (status.contains('concl')) {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle;
    } else if (status.contains('rasc')) {
      statusColor = Colors.grey;
      statusIcon = Icons.edit;
    } else {
      statusColor = Colors.indigo;
      statusIcon = Icons.assignment;
    }

    return Card(
      color: statusColor.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: statusColor.withOpacity(0.2),
              child: Icon(statusIcon, color: statusColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status Final',
                    style: TextStyle(
                      fontSize: 12,
                      color: statusColor.withOpacity(0.8),
                    ),
                  ),
                  Text(
                    v.statusFinal.isNotEmpty ? v.statusFinal : 'Não definido',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Color color = Colors.indigo,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : '-',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkRow(String label, String url) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => _abrirLink(url),
              child: Text(
                url,
                style: const TextStyle(
                  color: Colors.blue,
                  decoration: TextDecoration.underline,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinksRow(String label, List<String> urls) {
    final validUrls = urls.where((u) => u.trim().isNotEmpty).toList();
    if (validUrls.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: validUrls.asMap().entries.map((entry) {
              return ActionChip(
                avatar: const Icon(Icons.link, size: 16),
                label: Text('${entry.key + 1}'),
                onPressed: () => _abrirLink(entry.value),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMatriculasCard(Vistoria v) {
    final matriculas = <Map<String, String>>[];
    
    if (v.matricula1.isNotEmpty) {
      matriculas.add({
        'numero': v.matricula1,
        'debito': v.matricula1TemDebito,
        'valor': v.valorDebitoMatricula1,
      });
    }
    if (v.matricula2 != null && v.matricula2!.isNotEmpty) {
      matriculas.add({
        'numero': v.matricula2!,
        'debito': v.matricula2TemDebito ?? '',
        'valor': v.valorDebitoMatricula2 ?? '',
      });
    }
    if (v.matricula3 != null && v.matricula3!.isNotEmpty) {
      matriculas.add({
        'numero': v.matricula3!,
        'debito': v.matricula3TemDebito ?? '',
        'valor': v.valorDebitoMatricula3 ?? '',
      });
    }
    if (v.matricula4 != null && v.matricula4!.isNotEmpty) {
      matriculas.add({
        'numero': v.matricula4!,
        'debito': v.matricula4TemDebito ?? '',
        'valor': v.valorDebitoMatricula4 ?? '',
      });
    }
    if (v.matricula5 != null && v.matricula5!.isNotEmpty) {
      matriculas.add({
        'numero': v.matricula5!,
        'debito': v.matricula5TemDebito ?? '',
        'valor': v.valorDebitoMatricula5 ?? '',
      });
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.badge_outlined, color: Colors.indigo, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Matrículas',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.indigo,
                  ),
                ),
                const Spacer(),
                Chip(
                  label: Text('${matriculas.length}'),
                  backgroundColor: Colors.indigo.withOpacity(0.1),
                ),
              ],
            ),
            const Divider(height: 20),
            if (matriculas.isEmpty)
              const Text('Nenhuma matrícula cadastrada', 
                  style: TextStyle(color: Colors.grey))
            else
              ...matriculas.asMap().entries.map((entry) {
                final idx = entry.key + 1;
                final m = entry.value;
                final hasDebito = m['debito']?.toLowerCase() == 'sim';
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: hasDebito ? Colors.red.withOpacity(0.05) : Colors.grey.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: hasDebito ? Colors.red.withOpacity(0.3) : Colors.grey.withOpacity(0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: Colors.indigo.withOpacity(0.2),
                        child: Text(
                          '$idx',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m['numero'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            if (hasDebito && (m['valor']?.isNotEmpty ?? false))
                              Text(
                                'Débito: R\$ ${m['valor']}',
                                style: const TextStyle(color: Colors.red, fontSize: 12),
                              ),
                          ],
                        ),
                      ),
                      if (hasDebito)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Com débito',
                            style: TextStyle(color: Colors.red, fontSize: 11),
                          ),
                        ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
