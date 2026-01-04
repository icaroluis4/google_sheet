import 'dart:io';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

/// Serviço responsável por upload de arquivos para o Google Drive.
/// Cria uma pasta por vistoria (usando número SEI) e retorna links públicos.
class DriveService {
  DriveService._internal();
  static final DriveService instance = DriveService._internal();

  final _googleSignIn = GoogleSignIn(
    scopes: <String>[
      drive.DriveApi.driveFileScope, // Permite criar/editar arquivos
    ],
  );

  drive.DriveApi? _driveApi;
  
  /// ID da pasta raiz "Vistorias" no Drive do usuário
  String? _vistoriasFolderId;

  /// Inicializa a API do Drive usando a conta já logada
  Future<void> initialize(GoogleSignIn googleSignIn) async {
    final client = await googleSignIn.authenticatedClient();
    if (client == null) {
      throw Exception('Falha ao obter cliente autenticado para Drive');
    }
    _driveApi = drive.DriveApi(client);
  }

  /// Garante que a API está inicializada
  drive.DriveApi get _api {
    if (_driveApi == null) {
      throw Exception('DriveApi não inicializada. Chame initialize() primeiro.');
    }
    return _driveApi!;
  }

  /// Obtém ou cria a pasta raiz "Vistorias" no Drive
  Future<String> _getOrCreateVistoriasFolder() async {
    if (_vistoriasFolderId != null) return _vistoriasFolderId!;

    // Procura pasta existente
    final query = "name = 'Vistorias' and mimeType = 'application/vnd.google-apps.folder' and trashed = false";
    final result = await _api.files.list(q: query, spaces: 'drive');
    
    if (result.files != null && result.files!.isNotEmpty) {
      _vistoriasFolderId = result.files!.first.id;
      return _vistoriasFolderId!;
    }

    // Cria a pasta se não existir
    final folderMetadata = drive.File()
      ..name = 'Vistorias'
      ..mimeType = 'application/vnd.google-apps.folder';
    
    final folder = await _api.files.create(folderMetadata);
    _vistoriasFolderId = folder.id;
    return _vistoriasFolderId!;
  }

  /// Obtém ou cria a pasta específica da vistoria (ex: SEI_2025120206001)
  Future<String> _getOrCreateSeiFolder(String numeroSei) async {
    final parentId = await _getOrCreateVistoriasFolder();
    final folderName = 'SEI_$numeroSei';

    // Procura pasta existente
    final query = "name = '$folderName' and '$parentId' in parents and mimeType = 'application/vnd.google-apps.folder' and trashed = false";
    final result = await _api.files.list(q: query, spaces: 'drive');
    
    if (result.files != null && result.files!.isNotEmpty) {
      return result.files!.first.id!;
    }

    // Cria a pasta se não existir
    final folderMetadata = drive.File()
      ..name = folderName
      ..parents = [parentId]
      ..mimeType = 'application/vnd.google-apps.folder';
    
    final folder = await _api.files.create(folderMetadata);
    return folder.id!;
  }

  /// Faz upload de um arquivo para a pasta da vistoria
  /// Retorna o link público do arquivo
  Future<String> uploadFile({
    required String numeroSei,
    required File file,
    required String fileName,
  }) async {
    final folderId = await _getOrCreateSeiFolder(numeroSei);

    // Determina o tipo MIME
    String mimeType = 'application/octet-stream';
    final ext = fileName.toLowerCase().split('.').last;
    if (['jpg', 'jpeg'].contains(ext)) {
      mimeType = 'image/jpeg';
    } else if (ext == 'png') {
      mimeType = 'image/png';
    } else if (ext == 'mp4') {
      mimeType = 'video/mp4';
    } else if (ext == 'mov') {
      mimeType = 'video/quicktime';
    }

    // Metadata do arquivo
    final fileMetadata = drive.File()
      ..name = fileName
      ..parents = [folderId];

    // Upload do arquivo
    final media = drive.Media(file.openRead(), file.lengthSync());
    final uploadedFile = await _api.files.create(
      fileMetadata,
      uploadMedia: media,
    );

    // Torna o arquivo público (qualquer pessoa com link pode ver)
    await _api.permissions.create(
      drive.Permission()
        ..type = 'anyone'
        ..role = 'reader',
      uploadedFile.id!,
    );

    // Retorna o link direto do arquivo
    return 'https://drive.google.com/file/d/${uploadedFile.id}/view';
  }

  /// Faz upload de múltiplas fotos e retorna os links separados por "; "
  Future<String> uploadFotos({
    required String numeroSei,
    required List<File> fotos,
  }) async {
    if (fotos.isEmpty) return '';

    final links = <String>[];
    for (int i = 0; i < fotos.length; i++) {
      final foto = fotos[i];
      final ext = foto.path.split('.').last;
      final fileName = 'foto_${i + 1}.$ext';
      
      final link = await uploadFile(
        numeroSei: numeroSei,
        file: foto,
        fileName: fileName,
      );
      links.add(link);
    }
    
    return links.join('; ');
  }

  /// Faz upload de um vídeo e retorna o link
  Future<String?> uploadVideo({
    required String numeroSei,
    required File? video,
  }) async {
    if (video == null) return null;

    final ext = video.path.split('.').last;
    final fileName = 'video.$ext';
    
    return await uploadFile(
      numeroSei: numeroSei,
      file: video,
      fileName: fileName,
    );
  }

  /// Faz upload de fotos de fraude e retorna os links separados por ":"
  Future<String?> uploadFotosFraude({
    required String numeroSei,
    required List<File> fotos,
  }) async {
    if (fotos.isEmpty) return null;

    final links = <String>[];
    for (int i = 0; i < fotos.length; i++) {
      final foto = fotos[i];
      final ext = foto.path.split('.').last;
      final fileName = 'fraude_${i + 1}.$ext';
      
      final link = await uploadFile(
        numeroSei: numeroSei,
        file: foto,
        fileName: fileName,
      );
      links.add(link);
    }
    
    return links.join(':');
  }

  /// Limpa o cache de IDs de pastas (útil ao trocar de conta)
  void clearCache() {
    _vistoriasFolderId = null;
    _driveApi = null;
  }
}
