import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/archive_entry.dart';
import '../../../../domain/use_cases/archive_query.dart';
import '../../../core/widgets/app_frame.dart' show bottomSafeInset;
import '../../../core/catalog/record_labels.dart';
import 'star_rating_picker.dart';

/// 별점 시트에서 사용자가 고른 동작.
sealed class WatchedSheetResult {
  const WatchedSheetResult();
}

class WatchedSave extends WatchedSheetResult {
  const WatchedSave({required this.stars, required this.memo});

  final double stars;
  final String memo;
}

class WatchedDelete extends WatchedSheetResult {
  const WatchedDelete();
}

/// "봤어요 · 평가하기" 시트(별점 + 한줄 메모). [existing]이 있으면 수정, 없으면 새로 저장합니다.
Future<WatchedSheetResult?> showWatchedSheet(
  BuildContext context, {
  required String title,
  ArchiveEntry? existing,
}) {
  return showModalBottomSheet<WatchedSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (BuildContext context) => _WatchedSheet(title: title, existing: existing),
  );
}

class _WatchedSheet extends StatefulWidget {
  const _WatchedSheet({required this.title, this.existing});

  final String title;
  final ArchiveEntry? existing;

  @override
  State<_WatchedSheet> createState() => _WatchedSheetState();
}

class _WatchedSheetState extends State<_WatchedSheet> {
  late double _stars = widget.existing?.stars ?? 0;
  late final TextEditingController _memo = TextEditingController(text: widget.existing?.memo ?? '');

  @override
  void dispose() {
    _memo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final editing = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomSafeInset(context)),
      child: SingleChildScrollView(
        child: Column(
          key: const Key('watched_sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              editing ? '내 평가 수정' : watchedActionLabel,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              widget.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: StarRatingPicker(
                value: _stars,
                onChanged: (double value) => setState(() => _stars = value),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _stars <= 0 ? '별을 눌러 점수를 주세요 (반 개 단위)' : '${formatStars(_stars)}점',
              key: const Key('watched_sheet_value'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: _stars <= 0
                    ? theme.colorScheme.onSurfaceVariant
                    : theme.colorScheme.tertiary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('watched_memo'),
              controller: _memo,
              maxLength: ArchiveEntry.memoMaxLength,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(labelText: '한줄 메모 (선택)'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('watched_save'),
              onPressed: _stars <= 0
                  ? null
                  : () => Navigator.of(context).pop(WatchedSave(stars: _stars, memo: _memo.text)),
              child: Text(editing ? '저장' : '평가 저장'),
            ),
            if (editing) ...<Widget>[
              const SizedBox(height: 8),
              TextButton(
                key: const Key('watched_delete'),
                style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                onPressed: () => _confirmDelete(context),
                child: const Text('기록 삭제'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('삭제할까요?'),
        content: Text('"${widget.title}"의 평가와 메모를 "봤어요"에서 지웁니다.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('취소')),
          TextButton(
            key: const Key('watched_delete_confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      navigator.pop(const WatchedDelete());
    }
  }
}
