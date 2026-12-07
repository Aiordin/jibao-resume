import 'dart:async';

import 'package:flutter/material.dart';

import '../models/resume_models.dart';
import '../services/storage_service.dart';

/// 应用全局状态：简历库、外观设置、持久化。
class AppState extends ChangeNotifier {
  AppState(this.storage);

  final StorageService storage;
  final List<ResumeDoc> resumes = <ResumeDoc>[];

  ThemeMode themeMode = ThemeMode.system;
  Color seedColor = const Color(0xFF3B5BFF);

  /// 主题变化时通知 MaterialApp 重新构建，避免每次编辑都重建整棵组件树。
  final ValueNotifier<int> settingsTick = ValueNotifier<int>(0);

  bool ready = false;
  Timer? _persistTimer;

  Future<void> load() async {
    final data = await storage.readLibrary();
    if (data != null) {
      final settings = data['settings'];
      if (settings is Map) {
        final Object? mode = settings['themeMode'];
        if (mode == 'light') {
          themeMode = ThemeMode.light;
        } else if (mode == 'dark') {
          themeMode = ThemeMode.dark;
        } else {
          themeMode = ThemeMode.system;
        }
        final Object? seed = settings['seedColor'];
        if (seed is int) seedColor = Color(seed);
      }
      final list = data['resumes'];
      if (list is List) {
        for (final item in list) {
          if (item is Map) {
            try {
              resumes.add(ResumeDoc.fromJson(item.cast<String, dynamic>()));
            } catch (_) {
              // 跳过损坏的记录。
            }
          }
        }
      }
    }
    _sortResumes();
    ready = true;
    notifyListeners();
  }

  void add(ResumeDoc doc) {
    resumes.insert(0, doc);
    notifyListeners();
    schedulePersist();
  }

  /// 编辑后调用：刷新更新时间并触发自动保存。
  void touch(ResumeDoc doc) {
    doc.updatedAt = DateTime.now();
    _sortResumes();
    notifyListeners();
    schedulePersist();
  }

  void delete(String id) {
    resumes.removeWhere((doc) => doc.id == id);
    notifyListeners();
    schedulePersist();
  }

  ResumeDoc? byId(String id) {
    for (final doc in resumes) {
      if (doc.id == id) return doc;
    }
    return null;
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    settingsTick.value++;
    notifyListeners();
    schedulePersist();
  }

  void setSeedColor(Color color) {
    seedColor = color;
    settingsTick.value++;
    notifyListeners();
    schedulePersist();
  }

  Future<String> saveAvatar(ResumeDoc doc, List<int> bytes, String extension) {
    return storage.saveAvatar(doc.id, bytes, extension);
  }

  Future<String> saveAsset(List<int> bytes, String extension) {
    return storage.saveAsset(bytes, extension);
  }

  void _sortResumes() {
    resumes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  void schedulePersist() {
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 400), () {
      persist();
    });
  }

  Future<void> persist() async {
    try {
      await storage.writeLibrary(<String, dynamic>{
        'version': 1,
        'settings': <String, dynamic>{
          'themeMode': themeMode.name,
          'seedColor': seedColor.toARGB32(),
        },
        'resumes': resumes.map((doc) => doc.toJson()).toList(),
      });
    } catch (_) {
      // 静默失败，下一次编辑会再次尝试保存。
    }
  }

  Future<void> flush() async {
    _persistTimer?.cancel();
    await persist();
  }

  @override
  void dispose() {
    _persistTimer?.cancel();
    settingsTick.dispose();
    super.dispose();
  }
}
