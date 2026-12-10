import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/person.dart';
import '../../../app_providers.dart';
import '../view_models/filter_view_model.dart';

class PersonSearchField extends ConsumerStatefulWidget {
  const PersonSearchField({
    super.key,
    required this.role,
    required this.selected,
    required this.label,
    required this.hint,
    required this.onSelected,
    required this.onClear,
  });

  final PersonRole role;
  final SelectedPerson? selected;
  final String label;
  final String hint;
  final ValueChanged<SelectedPerson> onSelected;
  final VoidCallback onClear;

  @override
  ConsumerState<PersonSearchField> createState() => _PersonSearchFieldState();
}

class _PersonSearchFieldState extends ConsumerState<PersonSearchField> {
  late final TextEditingController _controller;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(personSearchProvider(widget.role).notifier).search(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final search = ref.watch(personSearchProvider(widget.role));
    final theme = Theme.of(context);
    final selected = widget.selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(widget.label, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        if (selected != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InputChip(
              label: Text(selected.name),
              onDeleted: () {
                _controller.clear();
                ref.read(personSearchProvider(widget.role).notifier).clear();
                widget.onClear();
              },
            ),
          ),
        TextField(
          controller: _controller,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: widget.hint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            isDense: true,
          ),
        ),
        if (search.loading)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(),
          ),
        if (search.error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(search.error!, style: TextStyle(color: theme.colorScheme.error)),
          ),
        if (!search.loading &&
            search.error == null &&
            _controller.text.trim().length >= 2 &&
            search.results.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '일치하는 사람이 없습니다.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final person in search.results)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(person.name),
            subtitle: person.knownFor == null ? null : Text(person.knownFor!),
            onTap: () {
              _controller.clear();
              ref.read(personSearchProvider(widget.role).notifier).clear();
              widget.onSelected(SelectedPerson(id: person.id, name: person.name));
            },
          ),
      ],
    );
  }
}
