import 'dart:io';

import 'package:flutter/services.dart';
import 'package:storypad/core/services/logger/app_logger.dart';

/// Where iOS draws the status bar, in its scene. Native side: `ios/Runner/services/StatusBarFrameService.swift`.
class StatusBarFrame {
  const StatusBarFrame({
    required this.rect,
    required this.sceneSize,
  });

  final Rect rect;
  final Size sceneSize;

  /// Distance from the right edge to the status bar's center line, when it sits on the right half (iPhone Duo's rail).
  double? get centerFromRight => rect.center.dx > sceneSize.width / 2 ? sceneSize.width - rect.center.dx : null;

  /// Distance from the left edge to the status bar's center line, when it sits on the left half.
  double? get centerFromLeft => rect.center.dx < sceneSize.width / 2 ? rect.center.dx : null;

  @override
  bool operator ==(Object other) => other is StatusBarFrame && other.rect == rect && other.sceneSize == sceneSize;

  @override
  int get hashCode => Object.hash(rect, sceneSize);

  @override
  String toString() => 'StatusBarFrame(rect: $rect, sceneSize: $sceneSize)';
}

class StatusBarFrameService {
  static const _channel = MethodChannel('default_platform_channel');

  static bool get isSupported => Platform.isIOS;

  /// The status bar's frame now, or null where it's unknown (hidden, not iOS, or the call failed).
  static Future<StatusBarFrame?> fetch() async {
    if (!isSupported) return null;

    try {
      final result = await _channel.invokeMapMethod<String, double>('StatusBarFrameService.fetch');
      if (result == null) return null;

      return StatusBarFrame(
        rect: Rect.fromLTWH(result['left']!, result['top']!, result['width']!, result['height']!),
        sceneSize: Size(result['sceneWidth']!, result['sceneHeight']!),
      );
    } catch (e) {
      AppLogger.error('StatusBarFrameService#fetch failed: $e', tag: 'StatusBarFrameService');
      return null;
    }
  }
}
