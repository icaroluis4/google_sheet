import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:video_player/video_player.dart';
import 'package:google_sheet/wizard/vistoria_wizard.dart';

class FormScreenStep2 extends StatefulWidget {
  const FormScreenStep2({super.key});

  @override
  State<FormScreenStep2> createState() => _FormScreenStep2State();
}

class _FormScreenStep2State extends State<FormScreenStep2> {
  final wizard = VistoriaWizard.instance;
  String? coordenada; // local preview (persist on next)
  List<File> fotos = [];
  File? video;
  bool lembreteRevisita = false;
  DateTime? dataRevisita;
  final ImagePicker _picker = ImagePicker();
  bool _capturandoCoordenada = false; // indicador de loading

  @override
  void initState() {
    super.initState();
    // Se estiver editando, carrega os dados do wizard
    if (wizard.isEditing || wizard.coordenada != null) {
      coordenada = wizard.coordenada;
      fotos = List.from(wizard.fotosFiles);
      video = wizard.videoFile;
      lembreteRevisita = wizard.lembreteRevisita;
      dataRevisita = wizard.dataRevisita;
    }
  }

  Future<void> _capturarCoordenada() async {
    if (_capturandoCoordenada) return; // evita múltiplos cliques
    
    setState(() {
      _capturandoCoordenada = true;
    });

    try {
      // Verifica se serviço de localização está habilitado
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Serviço de localização desativado. Habilite nas configurações.')),
        );
        // Não usa await aqui para não travar esperando o usuário
        Geolocator.openLocationSettings();
        return;
      }

      // Verifica permissão
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permissão de localização negada.')),
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permissão negada permanentemente. Habilite nas configurações.')),
        );
        Geolocator.openAppSettings();
        return;
      }

      // Obtém a posição com timeout
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(
        const Duration(seconds: 20),
        onTimeout: () => throw Exception('Tempo limite excedido'),
      );

      if (!mounted) return;
      setState(() {
        coordenada = '${pos.latitude},${pos.longitude}';
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Coordenada capturada com sucesso!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao obter localização: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _capturandoCoordenada = false;
        });
      }
    }
  }

  void _adicionarFoto() async {
    if (fotos.length < 4) {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        setState(() {
          fotos.add(File(picked.path));
        });
      }
    }
  }

  void _removerFoto(int index) {
    setState(() {
      fotos.removeAt(index);
    });
  }

  void _adicionarVideo() async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked != null) {
      final file = File(picked.path);
      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      final duration = controller.value.duration;
      if (duration.inSeconds <= 30) {
        setState(() {
          video = file;
        });
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('O vídeo deve ter no máximo 30 segundos.')),
        );
      }
      controller.dispose();
    }
  }

  void _removerVideo() {
    setState(() {
      video = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(wizard.isEditing ? 'Editar - Coleta em Campo' : 'Coleta em Campo')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Coordenada',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ListTile(
                            title: Text(
                              coordenada == null
                                  ? 'Coordenada não capturada'
                                  : 'Coordenada: $coordenada',
                            ),
                            trailing: ElevatedButton(
                              onPressed: _capturandoCoordenada ? null : _capturarCoordenada,
                              child: _capturandoCoordenada
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Text('Capturar'),
                            ),
                          ),
                          if (coordenada != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12.0),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.green.shade200),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.location_on, color: Colors.green.shade700),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Lat/Long: $coordenada',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: Colors.green.shade800,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.refresh),
                                onPressed: _capturandoCoordenada ? null : _capturarCoordenada,
                                tooltip: 'Capturar novamente',
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Fotos (até 4)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ...fotos.asMap().entries.map(
                          (entry) => Stack(
                            alignment: Alignment.topRight,
                            children: [
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  image: DecorationImage(
                                    image: FileImage(entry.value),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.red,
                                ),
                                onPressed: () => _removerFoto(entry.key),
                              ),
                            ],
                          ),
                        ),
                        if (fotos.length < 4)
                          GestureDetector(
                            onTap: _adicionarFoto,
                            child: Container(
                              width: 80,
                              height: 80,
                              color: Colors.blue[100],
                              child: const Icon(Icons.add_a_photo),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Vídeo (até 30s)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (video != null)
                          Expanded(
                            child: ListTile(
                              title: Text(video!.path.split('/').last),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.red,
                                ),
                                onPressed: _removerVideo,
                              ),
                            ),
                          ),
                        if (video == null)
                          ElevatedButton.icon(
                            onPressed: _adicionarVideo,
                            icon: const Icon(Icons.videocam),
                            label: const Text('Adicionar Vídeo'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      value: lembreteRevisita,
                      onChanged: (val) async {
                        setState(() => lembreteRevisita = val);
                        if (val) {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setState(() => dataRevisita = picked);
                          }
                        } else {
                          setState(() => dataRevisita = null);
                        }
                      },
                      title: const Text('Lembrete de revisita'),
                      subtitle: lembreteRevisita && dataRevisita != null
                          ? Text(
                              'Próxima visita: ${dataRevisita!.day}/${dataRevisita!.month}/${dataRevisita!.year}',
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
                ],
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
                      onPressed: () {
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
                    child: ElevatedButton.icon(
                      onPressed: () {
                        wizard.coordenada = coordenada;
                        wizard.fotosFiles = fotos.toList();
                        wizard.videoFile = video;
                        wizard.lembreteRevisita = lembreteRevisita;
                        wizard.dataRevisita = dataRevisita;
                        Navigator.pushNamed(context, '/form3');
                      },
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Próximo'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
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
