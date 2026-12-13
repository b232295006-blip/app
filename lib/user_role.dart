import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum AppUserRole {
  student,
  teacher,
  admin;

  bool get canCreateContent => this == AppUserRole.admin || this == AppUserRole.teacher;

  static AppUserRole fromString(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'admin':
        return AppUserRole.admin;
      case 'teacher':
      case 'faci':
      case 'facilitator':
      case 'bagsh':
        return AppUserRole.teacher;
      default:
        return AppUserRole.student;
    }
  }
}

class UserRoleController {
  UserRoleController._();

  static final ValueNotifier<AppUserRole> currentRole =
      ValueNotifier<AppUserRole>(AppUserRole.student);

  static Future<AppUserRole> loadCurrentRole() async {
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) {
        currentRole.value = AppUserRole.student;
        return AppUserRole.student;
      }

      // 1) Эхлээд auth userMetadata дотор role байгаа эсэхийг шалгана
      final metaRole = user.userMetadata?['role']?.toString();
      if (metaRole != null && metaRole.isNotEmpty) {
        final parsed = AppUserRole.fromString(metaRole);
        currentRole.value = parsed;
        return parsed;
      }

      // 2) Байхгүй бол profiles хүснэгтээс id-аар нь уншина
      final data = await client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();

      final parsed = AppUserRole.fromString(data?['role']?.toString());
      currentRole.value = parsed;
      return parsed;
    } catch (_) {
      currentRole.value = AppUserRole.student;
      return AppUserRole.student;
    }
  }

  static void setRole(AppUserRole role) {
    currentRole.value = role;
  }
}