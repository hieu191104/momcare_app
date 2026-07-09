import 'package:shared_preferences/shared_preferences.dart';

/// Quan ly luu tru token va thong tin phien dang nhap
/// Su dung SharedPreferences de persist qua cac lan khoi dong app
class TokenStorage {
  static const _keyAccessToken = 'access_token';
  static const _keyRefreshToken = 'refresh_token';
  static const _keyBabyId = 'baby_id';
  static const _keyUserId = 'user_id';
  static const _keyUserName = 'user_name';
  static const _keyFirstName = 'first_name';
  static const _keyLastName = 'last_name';
  static const _keyOnboardingDone = 'onboarding_done';
  static const _keyCurrentStage = 'current_stage';
  static const _keyIsGoogleLogin = 'is_google_login';

  static const _keyIsFamilySession = 'is_family_session';
  static const _keyFamilyDisplayName = 'family_display_name';
  static const _keyMotherFullName = 'mother_full_name';
  static const _keyFamilyRelationship = 'family_relationship';
  static const _keyFamilyPermissions = 'family_permissions';

  static const _keyFamilyAccessToken = 'family_access_token';
  static const _keyFamilyRefreshToken = 'family_refresh_token';
  static const _keyLinkedFamilyDisplayName = 'linked_family_display_name';
  static const _keyLinkedMotherFullName = 'linked_mother_full_name';
  static const _keyLinkedFamilyRelationship = 'linked_family_relationship';
  static const _keyLinkedFamilyPermissions = 'linked_family_permissions';

  final SharedPreferences _prefs;

  TokenStorage(this._prefs);

  // ── Tokens ──────────────────────────────────────────────

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _prefs.setString(_keyAccessToken, accessToken);
    await _prefs.setString(_keyRefreshToken, refreshToken);
  }

  String? get accessToken => _prefs.getString(_keyAccessToken);
  String? get refreshToken => _prefs.getString(_keyRefreshToken);

  // ── User Info ────────────────────────────────────────────

  Future<void> saveUserInfo({
    required String userId,
    required String userName,
    required String firstName,
    required String lastName,
  }) async {
    await _prefs.setString(_keyUserId, userId);
    await _prefs.setString(_keyUserName, userName);
    await _prefs.setString(_keyFirstName, firstName);
    await _prefs.setString(_keyLastName, lastName);
  }

  String? get userId => _prefs.getString(_keyUserId);
  String? get userName => _prefs.getString(_keyUserName);
  String? get firstName => _prefs.getString(_keyFirstName);
  String? get lastName => _prefs.getString(_keyLastName);
  String get fullName =>
      '${_prefs.getString(_keyFirstName) ?? ''} ${_prefs.getString(_keyLastName) ?? ''}'
          .trim();

  // ── Baby Info ────────────────────────────────────────────

  Future<void> saveBabyId(String babyId) async =>
      _prefs.setString(_keyBabyId, babyId);

  Future<void> saveBabyName(String name) async =>
      _prefs.setString('baby_name', name);

  String? get babyId => _prefs.getString(_keyBabyId);
  String? get babyName => _prefs.getString('baby_name');

  // ── Onboarding ───────────────────────────────────────────

  Future<void> saveOnboardingStatus({
    required bool isCompleted,
    String? currentStage,
  }) async {
    await _prefs.setBool(_keyOnboardingDone, isCompleted);
    if (currentStage != null) {
      await _prefs.setString(_keyCurrentStage, currentStage);
    }
  }

  bool get isOnboardingDone => _prefs.getBool(_keyOnboardingDone) ?? false;
  String? get currentStage => _prefs.getString(_keyCurrentStage);

  /// Cap nhat thong tin profile sau khi goi API thanh cong
  Future<void> updateProfile({
    String? firstName,
    String? lastName,
    String? phoneNumber,
    String? currentStage,
  }) async {
    if (firstName != null) await _prefs.setString(_keyFirstName, firstName);
    if (lastName != null) await _prefs.setString(_keyLastName, lastName);
    if (phoneNumber != null) await _prefs.setString('phone_number', phoneNumber);
    if (currentStage != null) await _prefs.setString(_keyCurrentStage, currentStage);
  }

  String? get phoneNumber => _prefs.getString('phone_number');

  // ── Session ──────────────────────────────────────────────

  bool get isLoggedIn =>
      accessToken != null && accessToken!.isNotEmpty;

  Future<void> saveIsGoogleLogin(bool isGoogle) async {
    await _prefs.setBool(_keyIsGoogleLogin, isGoogle);
  }

  bool get isGoogleLogin => _prefs.getBool(_keyIsGoogleLogin) ?? false;

  // ── Family Session ───────────────────────────────────────

  Future<void> saveFamilySession({
    required String accessToken,
    required String refreshToken,
    required String familyDisplayName,
    required String motherFullName,
    required String relationship,
    required List<String> permissions,
  }) async {
    await _prefs.setString(_keyAccessToken, accessToken);
    await _prefs.setString(_keyRefreshToken, refreshToken);
    await _prefs.setBool(_keyIsFamilySession, true);
    await _prefs.setString(_keyFamilyDisplayName, familyDisplayName);
    await _prefs.setString(_keyMotherFullName, motherFullName);
    await _prefs.setString(_keyFamilyRelationship, relationship);
    await _prefs.setStringList(_keyFamilyPermissions, permissions);
  }

  bool get isFamilySession => _prefs.getBool(_keyIsFamilySession) ?? false;
  String? get familyDisplayName => _prefs.getString(_keyFamilyDisplayName);
  String? get motherFullName => _prefs.getString(_keyMotherFullName);
  String? get familyRelationship => _prefs.getString(_keyFamilyRelationship);
  List<String> get familyPermissions => _prefs.getStringList(_keyFamilyPermissions) ?? [];

  Future<void> clearFamilySession() async {
    await _prefs.remove(_keyAccessToken);
    await _prefs.remove(_keyRefreshToken);
    await _prefs.remove(_keyIsFamilySession);
    await _prefs.remove(_keyFamilyDisplayName);
    await _prefs.remove(_keyMotherFullName);
    await _prefs.remove(_keyFamilyRelationship);
    await _prefs.remove(_keyFamilyPermissions);
  }

  // ── Linked Family Session (for logged-in users) ──────────

  Future<void> saveLinkedFamilySession({
    required String accessToken,
    required String refreshToken,
    required String familyDisplayName,
    required String motherFullName,
    required String relationship,
    required List<String> permissions,
  }) async {
    await _prefs.setString(_keyFamilyAccessToken, accessToken);
    await _prefs.setString(_keyFamilyRefreshToken, refreshToken);
    await _prefs.setString(_keyLinkedFamilyDisplayName, familyDisplayName);
    await _prefs.setString(_keyLinkedMotherFullName, motherFullName);
    await _prefs.setString(_keyLinkedFamilyRelationship, relationship);
    await _prefs.setStringList(_keyLinkedFamilyPermissions, permissions);
  }

  String? get familyAccessToken => _prefs.getString(_keyFamilyAccessToken);
  String? get familyRefreshToken => _prefs.getString(_keyFamilyRefreshToken);
  String? get linkedFamilyDisplayName => _prefs.getString(_keyLinkedFamilyDisplayName);
  String? get linkedMotherFullName => _prefs.getString(_keyLinkedMotherFullName);
  String? get linkedFamilyRelationship => _prefs.getString(_keyLinkedFamilyRelationship);
  List<String> get linkedFamilyPermissions => _prefs.getStringList(_keyLinkedFamilyPermissions) ?? [];
  bool get hasLinkedFamilySession => familyAccessToken != null && familyAccessToken!.isNotEmpty;

  Future<void> clearLinkedFamilySession() async {
    await _prefs.remove(_keyFamilyAccessToken);
    await _prefs.remove(_keyFamilyRefreshToken);
    await _prefs.remove(_keyLinkedFamilyDisplayName);
    await _prefs.remove(_keyLinkedMotherFullName);
    await _prefs.remove(_keyLinkedFamilyRelationship);
    await _prefs.remove(_keyLinkedFamilyPermissions);
  }

  /// Xoa thong tin phien cua user dang nhap, nhung giu lai thong tin lien ket nguoi than
  Future<void> clearUserSession() async {
    await _prefs.remove(_keyAccessToken);
    await _prefs.remove(_keyRefreshToken);
    await _prefs.remove(_keyBabyId);
    await _prefs.remove(_keyUserId);
    await _prefs.remove(_keyUserName);
    await _prefs.remove(_keyFirstName);
    await _prefs.remove(_keyLastName);
    await _prefs.remove(_keyOnboardingDone);
    await _prefs.remove(_keyCurrentStage);
    await _prefs.remove(_keyIsGoogleLogin);
    await _prefs.remove('baby_name');
    await _prefs.remove('phone_number');
    
    // Xoa phien family nac danh neu co
    await _prefs.remove(_keyIsFamilySession);
    await _prefs.remove(_keyFamilyDisplayName);
    await _prefs.remove(_keyMotherFullName);
    await _prefs.remove(_keyFamilyRelationship);
    await _prefs.remove(_keyFamilyPermissions);

    // Xoa phien family lien ket de tranh dinh cache khi doi tai khoan
    await clearLinkedFamilySession();
  }

  /// Xoa tat ca du lieu khi logout hoan toan
  Future<void> clearAll() async => _prefs.clear();
}
