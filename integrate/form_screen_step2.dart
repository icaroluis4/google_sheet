
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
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

  void _capturarCoordenada() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      return;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permissão de localização negada.')),
        );
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permissão de localização permanentemente negada.')),
      );
      return;
    }
    final pos = await Geolocator.getCurrentPosition();
    setState(() {
      coordenada = '${pos.latitude},${pos.longitude}';
    });
  }

  // GoogleMapController? _mapController;
  LatLng? get _coordenadaLatLng {
    if (coordenada == null) return null;
    final parts = coordenada!.split(',');
    return LatLng(double.parse(parts[0]), double.parse(parts[1]));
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
      appBar: AppBar(title: const Text('Coleta em Campo')),
      body: SingleChildScrollView(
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
                        onPressed: _capturarCoordenada,
                        child: const Text('Capturar'),
                      ),
                    ),
                    if (coordenada != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: SizedBox(
                          height: 220,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: GoogleMap(
                              mapType: MapType.satellite,
                              initialCameraPosition: CameraPosition(
                                target: _coordenadaLatLng!,
                                zoom: 18,
                              ),
                              markers: {
                                Marker(
                                  markerId: const MarkerId('coordenada'),
                                  position: _coordenadaLatLng!,
                                ),
                              },
                              onMapCreated: (controller) {},
                              myLocationButtonEnabled: false,
                              zoomControlsEnabled: false,
                            ),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Voltar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    // Persistir no wizard antes de avançar
                    wizard.coordenada = coordenada;
                    wizard.fotos = fotos.map((f) => f.path).toList();
                    wizard.video = video?.path;
                    wizard.lembreteRevisita = lembreteRevisita;
                    wizard.dataRevisita = dataRevisita;
                    Navigator.pushNamed(context, '/form3');
                  },
                  child: const Text('Próximo'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
