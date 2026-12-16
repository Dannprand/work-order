import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../request/request_page_shell.dart';
import '../request/request_widgets.dart' show PersonAvatar;
import '../shared/helpdesk_controller.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';
import 'admin_model.dart';

Widget _roleTag(UserRole role) =>
    Tag(role.label, color: role.color, tint: role.tint);

/// Galat hapus 409 dari server berbahasa Inggris; diganti penjelasan.
String _deleteError(ApiException error, String whenInUse) =>
    error.statusCode == 409 ? whenInUse : error.message;

// ---------------------------------------------------------------------------
// Pengguna
// ---------------------------------------------------------------------------

/// Kelola pengguna (Super Admin): cari, saring per peran dan status,
/// tambah, ubah, nonaktifkan, hapus.
class UsersPage extends StatefulWidget {
  const UsersPage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final _search = TextEditingController();
  UserRole? _role;
  UserStatusFilter _status = UserStatusFilter.all;
  List<AdminUser> _rows = const [];
  Map<UserRole, int> _roleCounts = const {};
  int _page = 1;
  int _total = 0;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  HelpdeskController get _controller => widget.controller;

  UserFilter get _filter {
    final query = _search.text.trim();
    return (query: query.isEmpty ? null : query, role: _role, status: _status);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _controller.loadUsers(_filter);
      if (!mounted) return;
      setState(() {
        _rows = result.rows;
        _page = 1;
        _hasMore = result.hasMore;
        _total = result.total;
        _roleCounts = result.roleCounts;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final result = await _controller.loadUsers(_filter, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _rows = [..._rows, ...result.rows];
        _page++;
        _hasMore = result.hasMore;
      });
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _openForm([AdminUser? user]) async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => UserFormPage(controller: _controller, user: user),
      ),
    );
    if (message == null || !mounted) return;
    showMessage(context, message);
    await _load();
  }

  String _roleLabel(UserRole role) => switch (_roleCounts[role]) {
    final count? => '${role.label} ($count)',
    null => role.label,
  };

  int get _activeFilters =>
      (_role == null ? 0 : 1) + (_status == UserStatusFilter.all ? 0 : 1);

  Future<void> _openFilter() async {
    var role = _role;
    var status = _status;
    final applied = await showSheet<bool>(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) => SheetFrame(
          title: 'Filter pengguna',
          children: [
            FilterGroup<UserRole>(
              title: 'Peran',
              options: UserRole.values,
              selected: role,
              label: _roleLabel,
              onSelect: (value) => setSheetState(() => role = value),
            ),
            FilterGroup<UserStatusFilter>(
              title: 'Status',
              options: UserStatusFilter.values,
              selected: status,
              allLabel: null,
              label: (value) => value.label,
              onSelect: (value) =>
                  setSheetState(() => status = value ?? UserStatusFilter.all),
            ),
            FilterSheetActions(
              onReset: () => setSheetState(() {
                role = null;
                status = UserStatusFilter.all;
              }),
              onApply: () => Navigator.pop(sheetContext, true),
            ),
          ],
        ),
      ),
    );
    if (applied != true || !mounted) return;
    _role = role;
    _status = status;
    await _load();
  }

  List<Widget> _results() {
    if (_loading) return const [ListSkeleton()];
    if (_error != null) {
      return [
        EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Pengguna gagal dimuat',
          message: _error!,
          actionLabel: 'Coba lagi',
          onAction: _load,
        ),
      ];
    }
    if (_rows.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.person_search_outlined,
          title: 'Tidak ditemukan',
          message: 'Coba kata kunci atau filter lain.',
        ),
      ];
    }
    return [
      Text(
        'Menampilkan ${_rows.length} dari $_total pengguna',
        style: AppText.meta,
      ),
      const SizedBox(height: 8),
      for (final (index, user) in _rows.indexed) ...[
        if (index > 0) const SizedBox(height: 8),
        RecordCard(
          cardKey: ValueKey('admin-user-${user.id}'),
          leading: PersonAvatar(name: user.name, color: user.role.color),
          title: user.name,
          subtitle: user.username,
          status: user.isActive
              ? _roleTag(user.role)
              : const Tag('Nonaktif', color: danger, tint: dangerTint),
          details: [
            if (!user.isActive) _roleTag(user.role),
            if (user.email != null) Text(user.email!, style: AppText.meta),
          ],
          footer: user.department ?? 'Tanpa departemen',
          stubColor: user.isActive ? user.role.tint : dangerTint,
          onTap: () => _openForm(user),
        ),
      ],
      if (_hasMore) ...[
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _loadingMore ? null : _loadMore,
          style: secondaryButton(),
          child: Text(_loadingMore ? 'Memuat…' : 'Muat lagi'),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Kelola pengguna',
    body: Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: pagePadding,
              children: [
                SearchFilterBar(
                  controller: _search,
                  hint: 'Cari nama, NIK, email, departemen',
                  onSubmitted: (_) => _load(),
                  onCleared: _load,
                  onFilter: _openFilter,
                  filterTooltip: 'Filter peran dan status',
                  activeFilters: _activeFilters,
                ),
                StatusChipRow<UserRole>(
                  options: UserRole.values,
                  selected: _role,
                  allLabel: 'Semua peran',
                  label: _roleLabel,
                  optionKey: (value) => ValueKey('user-role-${value.name}'),
                  onSelect: (value) {
                    _role = value;
                    _load();
                  },
                ),
                StatusChipRow<UserStatusFilter>(
                  optionKey: (value) => ValueKey('user-status-${value.name}'),
                  options: UserStatusFilter.values,
                  selected: _status,
                  allLabel: null,
                  label: (value) => value.label,
                  onSelect: (value) {
                    _status = value ?? UserStatusFilter.all;
                    _load();
                  },
                ),
                const SizedBox(height: 14),
                ..._results(),
              ],
            ),
          ),
        ),
        BottomBar(
          children: [
            FilledButton.icon(
              onPressed: _openForm,
              style: primaryButton(),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 20),
              label: const Text('Tambah pengguna'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Tambah atau ubah pengguna. Kembali dengan pesan hasil bila tersimpan
/// atau terhapus.
class UserFormPage extends StatefulWidget {
  const UserFormPage({super.key, required this.controller, this.user});

  final HelpdeskController controller;
  final AdminUser? user;

  @override
  State<UserFormPage> createState() => _UserFormPageState();
}

class _UserFormPageState extends State<UserFormPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user?.name);
  late final _username = TextEditingController(text: widget.user?.username);
  late final _email = TextEditingController(text: widget.user?.email);
  final _password = TextEditingController();
  late UserRole _role = widget.user?.role ?? UserRole.requester;
  late int? _departmentId = widget.user?.departmentId;
  late bool _isActive = widget.user?.isActive ?? true;
  late bool _notify = widget.user?.notifyRequests ?? false;

  List<Department>? _departments;
  String? _departmentsError;
  ApiException? _error;

  bool get _isNew => widget.user == null;

  /// Server melarang menurunkan peran atau menonaktifkan akun sendiri.
  bool get _isSelf => widget.user?.id == widget.controller.userId;

  @override
  void initState() {
    super.initState();
    _loadDepartments();
  }

  @override
  void dispose() {
    for (final controller in [_name, _username, _email, _password]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadDepartments() async {
    setState(() => _departmentsError = null);
    try {
      final departments = await widget.controller.allDepartments();
      if (mounted) setState(() => _departments = departments);
    } on ApiException catch (e) {
      if (mounted) setState(() => _departmentsError = e.message);
    }
  }

  /// Staf hanya boleh di ICT, Building & Facility, atau unit yang menerima
  /// tiket (aturan server).
  List<Department> get _departmentOptions {
    final protected = widget.controller.protectedDepartmentIds;
    return [
      for (final department in _departments ?? const <Department>[])
        if (_role != UserRole.staff ||
            department.acceptsTickets ||
            protected.contains(department.id))
          department,
    ];
  }

  void _setRole(UserRole role) => setState(() {
    _role = role;
    if (!_departmentOptions.any((d) => d.id == _departmentId)) {
      _departmentId = null;
    }
  });

  String? _text(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    final draft = (
      name: _text(_name)!,
      username: _text(_username)!,
      email: _text(_email),
      departmentId: _departmentId,
      role: _role,
      password: _password.text.isEmpty ? null : _password.text,
      isActive: _isActive,
      notifyRequests: _notify,
    );
    var saved = false;
    await ProcessingActions.run(context, () async {
      try {
        await widget.controller.saveUser(widget.user, draft);
        saved = true;
      } on ApiException catch (e) {
        _error = e;
      }
    });
    if (!mounted) return;
    if (saved) {
      Navigator.pop(
        context,
        _isNew ? 'Pengguna ${draft.name} ditambahkan.' : 'Perubahan disimpan.',
      );
      return;
    }
    setState(() => _form.currentState?.validate());
    if (_error case final error? when !error.isValidation) {
      showMessage(context, error.message);
    }
  }

  Future<void> _delete() async {
    final user = widget.user!;
    final confirmed = await showSheet<bool>(
      context,
      SheetFrame(
        title: 'Hapus ${user.name}?',
        subtitle:
            'Hanya untuk akun tanpa riwayat tiket atau peminjaman. '
            'Akun lain cukup dinonaktifkan.',
        children: [
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: primaryButton(danger),
            child: const Text('Hapus pengguna'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    String? error;
    await ProcessingActions.run(context, () async {
      try {
        await widget.controller.deleteUser(user);
      } on ApiException catch (e) {
        error = _deleteError(
          e,
          'Pengguna ini punya riwayat tiket atau peminjaman, jadi tidak '
          'bisa dihapus. Nonaktifkan saja.',
        );
      }
    });
    if (!mounted) return;
    if (error != null) {
      showMessage(context, error!);
    } else {
      Navigator.pop(context, 'Pengguna ${user.name} dihapus.');
    }
  }

  Widget _field(
    TextEditingController controller,
    String key,
    String label, {
    String? Function(String text)? validate,
    TextInputType? keyboard,
    bool obscure = false,
    String? helper,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      obscureText: obscure,
      style: AppText.field,
      decoration: fieldStyle(label).copyWith(
        errorText: _error?.firstError(key),
        helperText: helper,
        helperMaxLines: 2,
      ),
      validator: (value) => validate?.call(value?.trim() ?? ''),
    ),
  );

  Widget _departmentField() {
    if (_departmentsError != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Departemen gagal dimuat. $_departmentsError',
                style: AppText.meta.copyWith(color: danger),
              ),
            ),
            TextButton(
              onPressed: _loadDepartments,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }
    if (_departments == null) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: LinearProgressIndicator(),
      );
    }
    final options = _departmentOptions;
    final selected = options.where((d) => d.id == _departmentId).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppDropdownField<Department>(
        // Pilihan berubah mengikuti peran; bangun ulang dengan nilai baru.
        key: ValueKey('user-department-${_role.name}-${selected?.id}'),
        label: _role == UserRole.staff ? 'Departemen' : 'Departemen (opsional)',
        items: options,
        initialValue: selected,
        itemLabel: (department) => department.name,
        onChanged: (department) =>
            setState(() => _departmentId = department?.id),
        validator: (department) {
          if (_error?.firstError('department_id') case final error?) {
            return error;
          }
          return _role == UserRole.staff && department == null
              ? 'Staf harus punya departemen.'
              : null;
        },
      ),
    );
  }

  Widget _roleField() {
    if (_isSelf) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            _roleTag(_role),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Peran dan status akun sendiri tidak bisa diubah.',
                style: AppText.meta,
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final role in UserRole.values)
            FilterChoiceChip(
              key: ValueKey('user-form-role-${role.name}'),
              label: role.label,
              selected: _role == role,
              onSelected: () => _setRole(role),
            ),
        ],
      ),
    );
  }

  Widget _switch(
    String label,
    bool value,
    ValueChanged<bool>? onChanged, {
    String? subtitle,
    Key? key,
  }) => Material(
    // FormSection berlatar putih; efek sentuh perlu Material sendiri.
    type: MaterialType.transparency,
    child: SwitchListTile(
      key: key,
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: AppText.bodySmall),
      subtitle: subtitle == null ? null : Text(subtitle, style: AppText.meta),
      value: value,
      activeThumbColor: Colors.white,
      activeTrackColor: blue,
      onChanged: onChanged,
    ),
  );

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: _isNew ? 'Tambah pengguna' : 'Ubah pengguna',
    body: Column(
      children: [
        Expanded(
          child: Form(
            key: _form,
            child: ListView(
              padding: pagePadding,
              children: [
                FormSection(
                  step: 1,
                  title: 'Identitas',
                  children: [
                    _field(
                      _name,
                      'name',
                      'Nama lengkap',
                      validate: (text) =>
                          text.isEmpty ? 'Bagian ini wajib diisi.' : null,
                    ),
                    _field(
                      _username,
                      'username',
                      'NIK',
                      keyboard: TextInputType.visiblePassword,
                      helper:
                          'Huruf kecil, angka, titik, garis bawah, '
                          'atau tanda hubung.',
                      validate: (text) =>
                          RegExp(r'^[a-z0-9._-]+$').hasMatch(text)
                          ? null
                          : 'NIK hanya huruf kecil, angka, ".", "_" atau "-".',
                    ),
                    _field(
                      _email,
                      'email',
                      'Email (opsional)',
                      keyboard: TextInputType.emailAddress,
                      helper: 'Tanpa email, pengguna tidak menerima email.',
                      validate: (text) =>
                          text.isEmpty ||
                              RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(text)
                          ? null
                          : 'Isi email yang valid.',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FormSection(
                  step: 2,
                  title: 'Akses',
                  children: [
                    _roleField(),
                    _departmentField(),
                    _switch(
                      'Akun aktif',
                      _isActive,
                      _isSelf
                          ? null
                          : (value) => setState(() => _isActive = value),
                      key: const ValueKey('user-form-active'),
                      subtitle: _isActive
                          ? null
                          : 'Akun nonaktif tidak bisa masuk; sesinya dicabut.',
                    ),
                    if (_role.handlesTickets)
                      _switch(
                        'Email permintaan baru',
                        _notify,
                        (value) => setState(() => _notify = value),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                FormSection(
                  step: 3,
                  title: 'Kata sandi',
                  children: [
                    _field(
                      _password,
                      'password',
                      _isNew ? 'Kata sandi awal' : 'Kata sandi baru (opsional)',
                      obscure: true,
                      helper: _isNew
                          ? 'Berikan kepada pengguna; ia bisa menggantinya nanti.'
                          : 'Kosongkan bila tidak diganti.',
                      validate: (_) {
                        final text = _password.text;
                        if (_isNew && text.isEmpty) {
                          return 'Bagian ini wajib diisi.';
                        }
                        return text.isNotEmpty && text.length < 8
                            ? 'Minimal 8 karakter.'
                            : null;
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!_isNew && !_isSelf)
                  OutlinedButton.icon(
                    onPressed: _delete,
                    style: secondaryButton(danger),
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    label: const Text('Hapus pengguna'),
                  ),
              ],
            ),
          ),
        ),
        BottomBar(
          children: [
            FilledButton(
              onPressed: _save,
              style: primaryButton(),
              child: Text(_isNew ? 'Tambah pengguna' : 'Simpan perubahan'),
            ),
          ],
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Departemen
// ---------------------------------------------------------------------------

/// Kelola departemen (Super Admin): cari, tambah, ganti nama, hapus.
class DepartmentsPage extends StatefulWidget {
  const DepartmentsPage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  State<DepartmentsPage> createState() => _DepartmentsPageState();
}

class _DepartmentsPageState extends State<DepartmentsPage> {
  final _search = TextEditingController();
  List<Department> _rows = const [];
  int _page = 1;
  int _total = 0;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  HelpdeskController get _controller => widget.controller;

  String? get _query {
    final value = _search.text.trim();
    return value.isEmpty ? null : value;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _controller.loadDepartments(query: _query);
      if (!mounted) return;
      setState(() {
        _rows = result.rows;
        _page = 1;
        _hasMore = result.hasMore;
        _total = result.total;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final result = await _controller.loadDepartments(
        query: _query,
        page: _page + 1,
      );
      if (!mounted) return;
      setState(() {
        _rows = [..._rows, ...result.rows];
        _page++;
        _hasMore = result.hasMore;
      });
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _open([Department? department]) async {
    final message = await showSheet<String>(
      context,
      _DepartmentSheet(controller: _controller, department: department),
    );
    if (message == null || !mounted) return;
    showMessage(context, message);
    await _load();
  }

  String _counts(Department department) => [
    if (department.userCount case final users?) '$users pengguna',
    if (department.ticketCount case final tickets?) '$tickets tiket',
  ].join(' · ');

  List<Widget> _results() {
    if (_loading) return const [ListSkeleton()];
    if (_error != null) {
      return [
        EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Departemen gagal dimuat',
          message: _error!,
          actionLabel: 'Coba lagi',
          onAction: _load,
        ),
      ];
    }
    if (_rows.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.apartment_outlined,
          title: 'Tidak ditemukan',
          message: 'Coba kata kunci lain.',
        ),
      ];
    }
    return [
      Text(
        'Menampilkan ${_rows.length} dari $_total departemen',
        style: AppText.meta,
      ),
      const SizedBox(height: 8),
      for (final (index, department) in _rows.indexed) ...[
        if (index > 0) const SizedBox(height: 8),
        RecordCard(
          cardKey: ValueKey('admin-department-${department.id}'),
          leading: PersonAvatar(
            name: department.name,
            color: department.acceptsTickets ? success : blue,
          ),
          title: department.name,
          status: department.acceptsTickets
              ? const Tag('Menerima tiket', color: success, tint: successTint)
              : null,
          footer: _counts(department).isEmpty ? null : _counts(department),
          stubColor: department.acceptsTickets ? successTint : softBlue,
          onTap: () => _open(department),
        ),
      ],
      if (_hasMore) ...[
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _loadingMore ? null : _loadMore,
          style: secondaryButton(),
          child: Text(_loadingMore ? 'Memuat…' : 'Muat lagi'),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Kelola departemen',
    body: Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: pagePadding,
              children: [
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _load(),
                  style: AppText.field,
                  decoration: searchFieldStyle('Cari departemen'),
                ),
                const SizedBox(height: 14),
                ..._results(),
              ],
            ),
          ),
        ),
        BottomBar(
          children: [
            FilledButton.icon(
              onPressed: _open,
              style: primaryButton(),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('Tambah departemen'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Tambah, ganti nama, atau hapus satu departemen. Kembali dengan pesan
/// hasil.
class _DepartmentSheet extends StatefulWidget {
  const _DepartmentSheet({required this.controller, this.department});

  final HelpdeskController controller;
  final Department? department;

  @override
  State<_DepartmentSheet> createState() => _DepartmentSheetState();
}

class _DepartmentSheetState extends State<_DepartmentSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.department?.name);
  String? _error;

  bool get _isNew => widget.department == null;

  /// ICT dan Building & Facility tidak bisa diganti namanya (aturan server).
  bool get _locked =>
      widget.department != null &&
      widget.controller.protectedDepartmentIds.contains(widget.department!.id);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    final name = _name.text.trim();
    String? error;
    await ProcessingActions.run(context, () async {
      try {
        await widget.controller.saveDepartment(widget.department, name);
      } on ApiException catch (e) {
        error = e.firstError('name') ?? e.message;
      }
    });
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else {
      Navigator.pop(
        context,
        _isNew ? 'Departemen $name ditambahkan.' : 'Nama departemen diubah.',
      );
    }
  }

  Future<void> _delete() async {
    final department = widget.department!;
    String? error;
    await ProcessingActions.run(context, () async {
      try {
        await widget.controller.deleteDepartment(department);
      } on ApiException catch (e) {
        error = e.isValidation || e.statusCode == 409
            ? 'Departemen ini masih punya pengguna atau riwayat tiket, jadi '
                  'tidak bisa dihapus.'
            : e.message;
      }
    });
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else {
      Navigator.pop(context, 'Departemen ${department.name} dihapus.');
    }
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: _isNew ? 'Tambah departemen' : widget.department!.name,
    subtitle: _locked ? 'Unit inti aplikasi: namanya tidak bisa diubah.' : null,
    surfaceKey: const ValueKey('department-sheet'),
    children: [
      if (!_locked)
        Form(
          key: _form,
          child: TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            style: AppText.field,
            decoration: fieldStyle('Nama departemen'),
            validator: (value) => (value?.trim().isEmpty ?? true)
                ? 'Bagian ini wajib diisi.'
                : null,
          ),
        ),
      if (_error != null) ...[
        const SizedBox(height: 10),
        Text(_error!, style: AppText.meta.copyWith(color: danger)),
      ],
      const SizedBox(height: 16),
      if (!_locked)
        FilledButton(
          onPressed: _save,
          style: primaryButton(),
          child: Text(_isNew ? 'Tambah departemen' : 'Simpan nama'),
        ),
      if (!_isNew) ...[
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _delete,
          style: secondaryButton(danger),
          child: const Text('Hapus departemen'),
        ),
      ],
    ],
  );
}
