class ClientConfig {
  final String clientId;
  final String description;
  final String supabaseUrl;
  final String supabaseAnonKey;

  /// clienti.fl_test: cliente di test (banner "Ambiente di test").
  final bool flTest;

  const ClientConfig({
    required this.clientId,
    required this.description,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    this.flTest = false,
  });
}
