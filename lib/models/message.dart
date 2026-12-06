import 'package:intl/intl.dart';

import '../core/utils/firestore_value.dart';

class Message {
  const Message({
    required this.id,
    required this.chatId,
    required this.participants,
    required this.senderId,
    required this.text,
    required this.createdAt,
  });

  factory Message.fromMap(Map<String, dynamic> map) {
    return Message(
      id: stringFrom(map['id']),
      chatId: stringFrom(map['chatId']),
      participants: stringListFrom(map['participants']),
      senderId: stringFrom(map['senderId']),
      text: stringFrom(map['text']),
      createdAt: dateTimeFromFirestore(map['createdAt']),
    );
  }

  final String id;
  final String chatId;
  final List<String> participants;
  final String senderId;
  final String text;
  final DateTime? createdAt;

  String get bubbleTime {
    final DateTime? value = createdAt;
    if (value == null) return '';
    final DateTime local = value.toLocal();
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime day = DateTime(local.year, local.month, local.day);
    if (day == today) {
      return DateFormat('h:mm a').format(local);
    }
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    }
    return DateFormat('d MMM').format(local);
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'chatId': chatId,
        'participants': participants,
        'senderId': senderId,
        'text': text,
        'createdAt': dateTimeToFirestore(createdAt),
      };
}
