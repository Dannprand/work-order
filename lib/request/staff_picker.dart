import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_model.dart';
import 'request_widgets.dart';

/// Daftar petugas ke bawah untuk memilih satu orang. Dengan [searchable],
/// ada kolom cari nama di atasnya.
class StaffPicker extends StatefulWidget {
  const StaffPicker({
    super.key,
    required this.people,
    required this.selected,
    required this.onSelected,
    required this.keyPrefix,
    this.searchable = false,
    this.ownId,
  });

  final List<StaffMember> people;
  final StaffMember? selected;
  final ValueChanged<StaffMember> onSelected;

  /// Awalan kunci tiap baris: `$keyPrefix-{id}`.
  final String keyPrefix;
  final bool searchable;

  /// Baris orang ini diberi tanda "(saya)".
  final int? ownId;

  @override
  State<StaffPicker> createState() => _StaffPickerState();
}

class _StaffPickerState extends State<StaffPicker> {
  static const _rowHeight = 56.0;

  /// Lebih dari ini, daftar bergulir di bidang setinggi 4,5 baris; baris yang
  /// terpotong menandakan masih ada isinya.
  static const _maxPlainRows = 4;

  final _search = TextEditingController();
  late final List<StaffMember> _sorted = [...widget.people]
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _row(StaffMember person) {
    final selected = widget.selected?.id == person.id;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      child: ListTile(
        key: ValueKey('${widget.keyPrefix}-${person.id}'),
        selected: selected,
        selectedTileColor: softBlue,
        minTileHeight: _rowHeight,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        leading: PersonAvatar(name: person.name, color: accentBlue, radius: 18),
        title: Text(
          person.id == widget.ownId ? '${person.name} (saya)' : person.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.bodySmall.copyWith(
            color: ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Icon(
          selected
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 22,
          color: selected ? accentBlue : muted,
        ),
        onTap: () => widget.onSelected(person),
      ),
    );
  }

  Widget _list() {
    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final person in _sorted)
        if (person.name.toLowerCase().contains(query)) person,
    ];
    final empty = Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Tidak ada petugas dengan nama itu.',
          textAlign: TextAlign.center,
          style: AppText.meta,
        ),
      ),
    );
    if (_sorted.length <= _maxPlainRows) {
      return Panel(
        children: shown.isEmpty
            ? [empty]
            : [for (final person in shown) _row(person)],
      );
    }
    // Tingginya tetap selama mencari, agar kolom cari tidak bergeser.
    return SizedBox(
      height: _rowHeight * (_maxPlainRows + 0.5),
      child: Material(
        color: fieldFill,
        shape: cardShape,
        elevation: cardElevation,
        shadowColor: cardShadow,
        clipBehavior: Clip.antiAlias,
        child: shown.isEmpty
            ? empty
            : ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: shown.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                  color: ticketLine,
                ),
                itemBuilder: (_, index) => _row(shown[index]),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.searchable) ...[
        TextField(
          key: const ValueKey('staff-search'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          style: AppText.field,
          textInputAction: TextInputAction.search,
          decoration: searchFieldStyle(
            'Cari nama petugas',
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
          ),
        ),
        const SizedBox(height: 10),
      ],
      _list(),
    ],
  );
}
