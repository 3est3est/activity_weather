import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileRepository {
  ProfileRepository(this.client);

  final SupabaseClient client;

  Future<Map<String, dynamic>?> readProfile() async {
    final uid = client.auth.currentUser?.id;
    if (uid == null) return null;

    return await client
        .from('profiles')
        .select('display_name, preferred_city')
        .eq('user_id', uid)
        .maybeSingle();
  }

  Future<void> saveProfile({
    required String name,
    required String? city,
  }) async {
    final uid = client.auth.currentUser?.id;
    if (uid == null) {
      throw StateError('กรุณาเข้าสู่ระบบก่อนบันทึก');
    }

    await client.from('profiles').upsert({
      'user_id': uid,
      'display_name': name,
      'preferred_city': city,
    });
  }
}
