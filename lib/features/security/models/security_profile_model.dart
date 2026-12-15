import '../../../shared/profile_photo/profile_photo_ref.dart';

// Profilo arricchito con i ruoli assegnati — usato nella schermata utenti.
class SecurityProfileModel {
  final String id;
  final String authUserId;
  final String email;
  final String nome;
  final String cognome;
  final bool passwordChanged;
  final DateTime createdAt;
  final String? pathPhoto;

  /// Zona della foto mostrata negli avatar (profiles.photo_crop).
  final PhotoCrop? photoCrop;
  final String? pswFirstTime;
  final List<String> roleIds;

  SecurityProfileModel({
    required this.id,
    required this.authUserId,
    required this.email,
    required this.nome,
    required this.cognome,
    required this.passwordChanged,
    required this.createdAt,
    this.pathPhoto,
    this.photoCrop,
    this.pswFirstTime,
    this.roleIds = const [],
  });

  String get fullName => '$cognome $nome';

  /// Foto profilo con il ritaglio dell'avatar; null se non c'è.
  ProfilePhotoRef? get photo =>
      ProfilePhotoRef.fromColumns(pathPhoto, photoCrop?.toJson());

  factory SecurityProfileModel.fromMap(Map<String, dynamic> map) {
    return SecurityProfileModel(
      id: map['id'] as String,
      authUserId: map['auth_user_id'] as String,
      email: map['email'] as String,
      nome: map['nome'] as String,
      cognome: map['cognome'] as String,
      passwordChanged: map['password_changed'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at'] as String),
      pathPhoto: map['path_photo'] as String?,
      photoCrop: PhotoCrop.fromJson(map['photo_crop']),
      pswFirstTime: map['psw_first_time'] as String?,
    );
  }
}