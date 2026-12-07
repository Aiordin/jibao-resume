import 'package:flutter/widgets.dart';

import 'state/app_state.dart';

/// 向组件树暴露 [AppState]；[of] 会订阅变更，[read] 只读取状态。
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 未找到，请检查 MaterialApp 的包裹位置。');
    return scope!.notifier!;
  }

  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 未找到，请检查 MaterialApp 的包裹位置。');
    return scope!.notifier!;
  }
}
