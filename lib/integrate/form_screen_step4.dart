import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_sheet/wizard/vistoria_wizard.dart';
import 'package:google_sheet/models/vistoria.dart';
import 'package:google_sheet/services/sheets_service.dart';
import 'package:google_sheet/services/inspection_service.dart';
import 'package:google_sheet/services/drive_service.dart';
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
  String? _uploadProgress;
  final wizard = VistoriaWizard.instance;
  final _inspectionService = InspectionService();

  @override
  void initState() {
    super.initState();
    // Se estiver editando, inicializa o status com o valor existente
    if (wizard.isEditing) {
      status = wizard.statusFinal;
    }
  }

  Future<void> _salvar() async {
    setState(() { 
      _error = null; 
      _uploadProgress = null;
    });
    
    if (wizard.spreadsheetId == null || wizard.sheetName == null) {
      setState(() { _error = 'Contexto da planilha perdido. Reinicie o fluxo.'; });
      return;
    }

    setState(() { _saving = true; });

    try {
      // Upload de arquivos para o Google Drive (se houver arquivos e SEI preenchido)
      if (wizard.temArquivosPendentes && wizard.numeroSei.isNotEmpty) {
        setState(() { _uploadProgress = 'Enviando fotos para o Drive...'; });
        
        // Upload das fotos principais
        if (wizard.fotosFiles.isNotEmpty) {
          final linksFotos = await DriveService.instance.uploadFotos(
            numeroSei: wizard.numeroSei,
            fotos: wizard.fotosFiles,
          );
          wizard.fotos = linksFotos.isNotEmpty ? linksFotos.split('; ') : [];
        }

        // Upload do vídeo
        if (wizard.videoFile != null) {
          setState(() { _uploadProgress = 'Enviando vídeo para o Drive...'; });
          final linkVideo = await DriveService.instance.uploadVideo(
            numeroSei: wizard.numeroSei,
            video: wizard.videoFile,
          );
          wizard.video = linkVideo;
        }

        // Upload das fotos de fraude
        if (wizard.fotosFraudeFiles.isNotEmpty) {
          setState(() { _uploadProgress = 'Enviando fotos de fraude...'; });
          final linksFraude = await DriveService.instance.uploadFotosFraude(
            numeroSei: wizard.numeroSei,
            fotos: wizard.fotosFraudeFiles,
          );
          wizard.fotosFraude = linksFraude?.split(':') ?? [];
        }

        // Limpa os arquivos locais após upload bem-sucedido
        wizard.fotosFiles = [];
        wizard.videoFile = null;
        wizard.fotosFraudeFiles = [];
      }

      setState(() { _uploadProgress = 'Salvando na planilha...'; });

      final matriculas = wizard.matriculas;
      Map<String,dynamic> m(int i) => i < matriculas.length ? matriculas[i] : {'numero':'','debito':false,'valor':''};
      
      // Se estiver editando, mantém o ID original, senão gera um novo
      final idVistoria = wizard.isEditing && wizard.editingIdVistoria != null
          ? wizard.editingIdVistoria!
          : 'id-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999)}';
      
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
        idVistoria: idVistoria,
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

      // Valida apenas se não for rascunho
      v.validate();

      if (wizard.isEditing && wizard.editingRowNumber != null) {
        // Atualiza a vistoria existente
        await _inspectionService.updateInspection(
          spreadsheetId: wizard.spreadsheetId!,
          sheetName: wizard.sheetName!,
          rowNumber: wizard.editingRowNumber!,
          vistoria: v,
        );
      } else {
        // Adiciona nova vistoria
        await SheetsService.instance.addVistoria(
          spreadsheetId: wizard.spreadsheetId!,
          sheetName: wizard.sheetName!,
          vistoria: v,
        );
      }

      if (mounted) {
        final mensagem = wizard.isEditing 
            ? 'Vistoria atualizada com sucesso!' 
            : 'Vistoria salva com sucesso!';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(mensagem),
            backgroundColor: Colors.green,
          ),
        );
        // Se estava editando, retorna true para indicar que houve alteração
        if (wizard.isEditing) {
          Navigator.of(context).popUntil((r) => r.isFirst);
          // Aguarda um frame e então faz pop do dashboard para forçar reload
        } else {
          Navigator.of(context).popUntil((r) => r.isFirst);
        }
      }
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      if (mounted) setState(() { 
        _saving = false; 
        _uploadProgress = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = wizard.isEditing;
    
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar Vistoria' : 'Finalização e Relatórios')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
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
                        value: status,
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
                      // Mostra resumo de arquivos pendentes para upload
                      if (wizard.temArquivosPendentes) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.cloud_upload, color: Colors.blue.shade700),
                                  const SizedBox(width: 8),
                            const Text(
                              'Arquivos para upload:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (wizard.fotosFiles.isNotEmpty)
                          Text('• ${wizard.fotosFiles.length} foto(s)'),
                        if (wizard.videoFile != null)
                          const Text('• 1 vídeo'),
                        if (wizard.fotosFraudeFiles.isNotEmpty)
                          Text('• ${wizard.fotosFraudeFiles.length} foto(s) de fraude'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                // Progresso de upload
                if (_uploadProgress != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(_uploadProgress!)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                // Progresso de upload
                if (_uploadProgress != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(_uploadProgress!)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Botões fixos na parte inferior
          Container(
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
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saving ? null : () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Voltar'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      icon: _saving 
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.save),
                      label: Text(_saving 
                          ? 'Salvando...' 
                          : (wizard.isEditing ? 'Atualizar Vistoria' : 'Salvar Vistoria')),
                      onPressed: _saving ? null : _salvar,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: Colors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
