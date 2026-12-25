import 'package:flutter/material.dart';
import '../data/api.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'app_parts.dart';

String errorText(Object error) =>
    error is ApiException ? error.message : ApiException.broken.message;

/// 서버에서 불러와 보여준다. 실패하면 이유와 다시 시도 버튼이 나온다.
/// 다시 불러오는 동안에는 이전 내용을 그대로 둔다.
class AppLoader<T> extends StatefulWidget {
  final Future<T> Function(Api api) load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;
  const AppLoader({super.key, required this.load, required this.builder});

  @override
  State<AppLoader<T>> createState() => _AppLoaderState<T>();
}

class _AppLoaderState<T> extends State<AppLoader<T>> {
  (T,)? _data;
  Object? _error;
  int _latest = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _load);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_latest;
    try {
      final data = await widget.load(ApiScope.of(context));
      if (mounted && request == _latest) {
        setState(() {
          _data = (data,);
          _error = null;
        });
      }
    } catch (error) {
      if (!mounted || request != _latest) return;
      if (_data != null) {
        showAppMessage(context, errorText(error));
      } else {
        setState(() => _error = error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data != null) return widget.builder(context, data.$1, _load);
    if (_error == null) return const AppLoading();
    return AppRetry(
      message: errorText(_error!),
      onRetry: () {
        setState(() => _error = null);
        _load();
      },
    );
  }
}

class AppRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const AppRetry({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center, style: AppText.body),
              const SizedBox(height: 14),
              AppButton('다시 시도', onPressed: onRetry),
            ],
          ),
        ),
      );
}

/// 당겨서 새로고침
class AppRefresh extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;
  const AppRefresh({super.key, required this.onRefresh, required this.child});

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.ink,
        backgroundColor: AppColors.panel,
        child: child,
      );
}
