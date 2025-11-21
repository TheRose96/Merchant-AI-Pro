// lib/realtime.dart
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class RealtimeService {
  static WebSocketChannel? _channel;
  static void Function(String)? onProposalUpdate;

  /// Connect to PocketBase realtime and listen for proposal updates
  static void connect(String statementId) {
    _channel?.sink.close();

    final Uri uri = Uri.parse('wss://pb.redimere.cloud/api/collections/proposals/subscribe');
    _channel = WebSocketChannel.connect(uri);

    final Map<String, dynamic> subscribeMessage = <String, dynamic>{
      'event': 'subscribe',
      'collection': 'proposals',
      'filter': 'statement = "$statementId"'
    };

    _channel!.sink.add(jsonEncode(subscribeMessage));

    _channel!.stream.listen(
      (dynamic rawMessage) {
        try {
          // Explicitly cast jsonDecode to Map<String, dynamic>
          final Map<String, dynamic> json = jsonDecode(rawMessage as String) as Map<String, dynamic>;
          final Map<String, dynamic>? record = json['record'] as Map<String, dynamic>?;

          if (record != null) {
            final String text = (record['proposal_text'] as String?) ?? '';
            onProposalUpdate?.call(text);
          }
        } catch (e) {
          debugPrint('WebSocket parse error: $e');
        }
      },
      onError: (Object error) {
        debugPrint('WebSocket error: $error');
      },
      onDone: () {
        debugPrint('WebSocket closed');
      },
    );
  }

  static void disconnect() {
    _channel?.sink.close();
    _channel = null;
  }
}
