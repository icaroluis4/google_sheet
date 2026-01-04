# Vistorias - App Flutter

Aplicativo Flutter para cadastro e gerenciamento de vistorias técnicas, integrado com Google Sheets como backend de dados.

## Funcionalidades Principais

### Dashboard
* Visão geral com cards de estatísticas (Total, Concluídas, Rascunhos, Pendências, Revisitas)
* Gráfico de vistorias por mês
* Barra de proporção de status
* **Filtros funcionais**: por status, busca textual (SEI, empreendedor, matrícula) e período de datas
* Lista de vistorias com layout em cards otimizado para visualização

### Cadastro de Vistorias (Wizard 4 etapas)
* **Etapa 1**: Dados do imóvel (SEI, empreendedor, CPF/CNPJ, matrículas)
* **Etapa 2**: Coleta em campo (coordenadas GPS, fotos, vídeo, lembrete revisita)
* **Etapa 3**: Suspeita de fraude e pendências comerciais
* **Etapa 4**: Finalização e salvamento

### Exportação
* Exportação para Excel (.xlsx) com compartilhamento nativo do dispositivo
* Permite salvar no Downloads, enviar por WhatsApp/Email, Google Drive, etc.

### Integração Google
* Login com Google (OAuth)
* Leitura e escrita na Google Sheets API
* Upload de fotos/vídeos para Google Drive

## Pré-requisitos
* Flutter SDK ^3.9.2
* Android Studio ou VS Code
* Conta Google com acesso à planilha

## Dependências

| Pacote | Versão | Finalidade |
|--------|--------|------------|
| `google_sign_in` | ^6.2.1 | Autenticação Google OAuth |
| `googleapis` | ^13.2.0 | APIs do Google (Sheets, Drive) |
| `extension_google_sign_in_as_googleapis_auth` | ^2.0.13 | Integração OAuth + googleapis |
| `fl_chart` | ^0.68.0 | Gráficos no dashboard |
| `intl` | ^0.19.0 | Formatação de datas/números |
| `google_maps_flutter` | ^2.7.0 | Mapas (coordenadas) |
| `geolocator` | ^10.1.0 | Captura de localização GPS |
| `image_picker` | ^1.1.0 | Captura de fotos |
| `video_player` | ^2.9.1 | Reprodução de vídeo |
| `url_launcher` | ^6.3.0 | Abrir URLs externas |
| `path_provider` | ^2.1.3 | Acesso a diretórios do sistema |
| `excel` | ^4.0.6 | Exportação para Excel (.xlsx) |
| `share_plus` | ^12.0.1 | Compartilhamento de arquivos |
| `cupertino_icons` | ^1.0.8 | Ícones estilo iOS |

## Configuração Google Cloud

### 1. Criar projeto
1. Acesse https://console.cloud.google.com/
2. Crie ou selecione um projeto
3. Em "APIs & Services" > "Library", habilite:
   - Google Sheets API
   - Google Drive API

### 2. Tela de consentimento OAuth
1. "APIs & Services" > "OAuth consent screen"
2. Tipo: External (ou Internal se Workspace)
3. Adicione escopos: `spreadsheets`, `drive`
4. Adicione usuários de teste

### 3. Criar credenciais OAuth
1. "Credentials" > "+ CREATE CREDENTIALS" > "OAuth client ID"
2. Escolha "Android"
3. Informe package name e SHA-1:
```bash
keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android
```

## Executar em desenvolvimento
```bash
flutter run
```

## Gerar APK para distribuição interna
```bash
# APK universal (compatível com todos os dispositivos)
flutter build apk --release
```
O APK será gerado em: `build/app/outputs/flutter-apk/app-release.apk`

## Estrutura do Projeto

```
lib/
├── main.dart                    # Entrada e rotas
├── models/
│   └── vistoria.dart           # Modelo de dados da vistoria
├── services/
│   ├── sheets_service.dart     # Integração Google Sheets
│   ├── drive_service.dart      # Upload para Google Drive
│   ├── inspection_service.dart # Busca de vistorias
│   └── export_service.dart     # Exportação Excel
├── integrate/
│   ├── dashboard_screen.dart   # Tela principal com dashboard
│   ├── form_screen_step1.dart  # Wizard etapa 1
│   ├── form_screen_step2.dart  # Wizard etapa 2
│   ├── form_screen_step3.dart  # Wizard etapa 3
│   └── form_screen_step4.dart  # Wizard etapa 4
└── wizard/
    └── vistoria_wizard.dart    # Estado do wizard
```

## Colunas da Planilha (35 colunas)

A planilha deve ter os seguintes cabeçalhos na ordem:

`Número do SEI, Empreendedor solicitante, CPF/CNPJ, Status da Construção, Viabilidade de água, Viabilidade de esgoto, Data da visita, Matricula 1, Matricula 1 -Tem débito?, Valor do débito matricula 1, Matricula 2, Matricula 2 -Tem débito?, Valor do débito matricula 2, Matricula 3, Matricula 3-Tem débito?, Valor do débito matricula 3, Matricula 4, Matricula 4-Tem débito?, Valor do débito matricula 4, Matricula 5, Matricula 5 -Tem débito?, Valor do débito matricula 5, Coordenada, Caminhos das fotos, video, Lembrete de revisita, lembrete de revisita, Suspeita de fraude, Fotos da fraude, Existe pendência comercial, Observação, Pendecia comercial foi sanada, Observação, Status Final, ID da Vistoria`

## Regras de Validação

* **Campos obrigatórios**: SEI, Empreendedor, CPF/CNPJ, Status Construção, Viabilidades, Data, Matrícula 1, Coordenada, Status Final
* **Observação**: obrigatória apenas quando `Existe pendência comercial = Sim` E `Pendência sanada = Sim`
* **Matrículas 2-5**: opcionais

## Erros Comuns

| Erro | Causa | Solução |
|------|-------|---------|
| sign_in_failed | SHA-1 não cadastrado | Verificar credenciais OAuth |
| 403 PERMISSION_DENIED | Sem acesso à planilha | Compartilhar planilha com usuário |
| 404 notFound | ID incorreto | Verificar Spreadsheet ID |

## Limitações Conhecidas
* Não há edição/exclusão de vistorias (apenas criação)
* Lista carrega todas as vistorias em memória
* Validação de formato (data, moeda, coordenada) é básica

---

**Versão**: 1.0.0  
**Última atualização**: Janeiro 2026
