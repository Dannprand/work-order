import 'package:flutter/material.dart';

import '../shared/design_system.dart';

/// Peran akun di server (`role`).
enum UserRole {
  superAdmin('Super Admin'),
  staff('Staf'),
  requester('Pemohon');

  const UserRole(this.label);

  final String label;
  Color get color => switch (this) {
    superAdmin => navy,
    staff => blue,
    requester => muted,
  };
  Color get tint => switch (this) {
    superAdmin => softBlue,
    staff => mist,
    requester => paperRaised,
  };

  /// Staf dan Super Admin menangani tiket dan boleh menerima email
  /// permintaan.
  bool get handlesTickets => this != requester;
}

/// Pengguna di halaman Super Admin.
class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
    required this.isActive,
    this.email,
    this.departmentId,
    this.department,
    this.notifyRequests = false,
  });

  final int id;
  final String name;

  /// NIK.
  final String username;
  final String? email;
  final int? departmentId;
  final String? department;
  final UserRole role;
  final bool isActive;

  /// Email permintaan baru; hanya berlaku untuk staf dan Super Admin.
  final bool notifyRequests;
}

/// Isian form pengguna. [password] null saat mengubah berarti tidak diganti.
typedef UserDraft = ({
  String name,
  String username,
  String? email,
  int? departmentId,
  UserRole role,
  String? password,
  bool isActive,
  bool notifyRequests,
});

enum UserStatusFilter {
  all('Semua status'),
  active('Aktif'),
  inactive('Nonaktif');

  const UserStatusFilter(this.label);

  final String label;
}

typedef UserFilter = ({String? query, UserRole? role, UserStatusFilter status});

typedef UserPage = ({
  List<AdminUser> rows,
  bool hasMore,
  int total,

  /// Jumlah per peran dari `tabs`; kosong bila server tidak mengirimnya.
  Map<UserRole, int> roleCounts,
});

class Department {
  const Department({
    required this.id,
    required this.name,
    this.acceptsTickets = false,
    this.userCount,
    this.ticketCount,
  });

  final int id;
  final String name;
  final bool acceptsTickets;
  final int? userCount;
  final int? ticketCount;
}

typedef DepartmentPage = ({List<Department> rows, bool hasMore, int total});
