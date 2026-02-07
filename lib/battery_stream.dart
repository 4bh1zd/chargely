import 'dart:async';
import 'package:flutter/services.dart';

class BatteryStream {
  static const EventChannel _channel =
      EventChannel('battery_stream');

  static Stream<Map<String, dynamic>> get stream =>
      _channel.receiveBroadcastStream().map(
            (event) => Map<String, dynamic>.from(event),
          );
}
