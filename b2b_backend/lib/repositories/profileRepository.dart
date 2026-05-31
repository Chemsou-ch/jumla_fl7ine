import 'package:supabase/supabase.dart';

class ProfileRepository {
  const ProfileRepository(this._supabase);
  final SupabaseClient _supabase;

  // use admin API to avoid polluting the current session — returns the new user's ID
  Future<String?> signUpUser({
    required String email,
    required String password,
    Map<String, dynamic>? userMetadata,
  }) async {
    final userResponse = await _supabase.auth.admin.createUser(
      AdminUserAttributes(
        email: email,
        password: password,
        userMetadata: userMetadata,
        emailConfirm: true,
      ),
    );

    return userResponse.user?.id;
  }

  // upsert so re-registrations don't blow up
  Future<void> createProfile(
      String newId, String newFullName, String newPhoneNumber, String userRole,
      [String? avatarUrl]) async {
    await _supabase.from('profiles').upsert({
      'id': newId,
      'full_name': newFullName,
      'phone_number': newPhoneNumber,
      'role': userRole,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
    }, onConflict: 'id');
  }

  // inserts the business row linked to the user id
  Future<void> createBusiness(
      String newId,
      String newStoreName,
      String newWilaya,
      String newCategory,
      String? full_address,
      String? business_number,
      [String? imageUrl]) async {
    await _supabase.from('businesses').insert({
      'id': newId,
      'store_name': newStoreName,
      'wilaya': newWilaya,
      'category': newCategory,
      'full_address': full_address,
      'business_number': business_number,
      if (imageUrl != null) 'imageUrl': imageUrl,
    });
  }

  // driver sign-up — stores license + vehicle info
  Future<void> createDeliveryProfile(
      {required String id,
      required String drivingLicenseNum,
      required String carId,
      String? carType,
      String? wilaya,
      String? carModel}) async {
    await _supabase.from('delivery_profiles').insert({
      'id': id,
      'driving_license_num': drivingLicenseNum,
      'car_id': carId,
      'car_type': carType,
      'wilaya': wilaya,
      if (carModel != null) 'car_model': carModel,
    });
  }

  // quick role check, returns null if id is empty or user not found
  Future<String?> userRole(String id) async {
    if (id.isEmpty) return null;
    final data = await _supabase
        .from('profiles')
        .select('role')
        .eq('id', id)
        .maybeSingle();
    return data?['role'] as String?;
  }

  // fetches full profile row for a given user
  Future<Map<String, dynamic>?> fetchProfileDetail(
      {required String userId}) async {
    return await _supabase
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
  }

  // fetches the business record for a wholesaler
  Future<Map<String, dynamic>?> fetchWholesalerDetail(
      {required String userId}) async {
    return await _supabase
        .from('businesses')
        .select()
        .eq('id', userId)
        .maybeSingle();
  }

  // fetches the delivery profile (license, car, etc.) for a driver
  Future<Map<String, dynamic>?> fetchDeliveryDetail(
      {required String userId}) async {
    return await _supabase
        .from('delivery_profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
  }

  // patch any subset of profile fields — no-ops if nothing to update
  Future<Map<String, dynamic>?> updateProfile({
    required String userId,
    String? fullName,
    String? phoneNumber,
    String? avatarUrl,
  }) async {
    final updates = {
      if (fullName != null) 'full_name': fullName,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
    };
    if (updates.isEmpty) return null;

    final data = await _supabase
        .from('profiles')
        .update(updates)
        .eq('id', userId)
        .select()
        .maybeSingle();

    if (data == null) {
      throw Exception('Profile for user $userId not found.');
    }
    return data;
  }

  // same pattern as updateProfile but for the businesses table
  Future<Map<String, dynamic>?> updateBusiness({
    required String userId,
    String? storeName,
    String? wilaya,
    String? imageUrl,
    String? category,
    String? fullAddress,
    String? businessNumber,
  }) async {
    final updates = {
      if (storeName != null) 'store_name': storeName,
      if (wilaya != null) 'wilaya': wilaya,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (category != null) 'category': category,
      if (fullAddress != null) 'full_address': fullAddress,
      if (businessNumber != null) 'business_number': businessNumber,
    };
    if (updates.isEmpty) return null;

    final data = await _supabase
        .from('businesses')
        .update(updates)
        .eq('id', userId)
        .select()
        .maybeSingle();

    if (data == null) {
      throw Exception('Business profile for user $userId not found.');
    }
    return data;
  }

  // update whichever delivery fields were passed
  Future<void> updateDelivery({
    required String userId,
    String? drivingLicenseNum,
    String? carModel,
    String? carId,
  }) async {
    final updates = {
      if (drivingLicenseNum != null) 'driving_license_num': drivingLicenseNum,
      if (carModel != null) 'car_model': carModel,
      if (carId != null) 'car_id': carId,
    };
    if (updates.isNotEmpty) {
      await _supabase
          .from('delivery_profiles')
          .update(updates)
          .eq('id', userId);
    }
  }

  // hard delete via admin API — also cascades auth user
  Future<void> deleteAccount({required String userId}) async {
    await _supabase.auth.admin.deleteUser(userId);
  }

  // submits a rating by calling the Postgres transaction-safe RPC
  Future<void> submitRating({
    required String orderId,
    required String targetProfileId,
    required double ratingValue,
    required String ratingFlagColumn,
  }) async {
    await _supabase.rpc<void>('submit_rating', params: {
      'p_order_id': orderId,
      'p_target_profile_id': targetProfileId,
      'p_rating_value': ratingValue,
      'p_rating_flag_column': ratingFlagColumn,
    });
  }
}
