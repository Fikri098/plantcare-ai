import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'error_view.dart';

/// Renders loading / error / data for an [AsyncValue] consistently.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.loadingMessage = 'Memuat…',
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final String loadingMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: data,
      loading: () => LoadingView(message: loadingMessage),
      error: (error, stack) => ErrorView(
        message: error is Exception ? error.toString() : 'Kesalahan tidak terduga.',
        details: null,
        onRetry: onRetry,
      ),
    );
  }
}
