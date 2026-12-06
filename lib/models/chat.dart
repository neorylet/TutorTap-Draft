import '../core/utils/firestore_value.dart';

class Chat {
  const Chat({
    required this.chatId,
    required this.participants,
    required this.names,
    required this.avatars,
    required this.lastMessage,
    required this.lastSenderId,
    required this.updatedAt,
    required this.lastReadAt,
  });

  factory Chat.fromMap(Map<String, dynamic> map) {
    final Map<String, dynamic> rawNames = mapFrom(map['names']);
    final Map<String, dynamic> rawAvatars = mapFrom(map['avatars']);
    final Map<String, dynamic> rawLastReadAt = mapFrom(map['lastReadAt']);
    final Map<String, String> names = <String, String>{};
    for (final MapEntry<String, dynamic> entry in rawNames.entries) {
      names[entry.key] = stringFrom(entry.value);
    }
    final Map<String, String> avatars = <String, String>{};
    for (final MapEntry<String, dynamic> entry in rawAvatars.entries) {
      final String value = stringFrom(entry.value);
      if (value.isNotEmpty) {
        avatars[entry.key] = value;
      }
    }
    final Map<String, DateTime> lastReadAt = <String, DateTime>{};
    for (final MapEntry<String, dynamic> entry in rawLastReadAt.entries) {
      final DateTime? value = dateTimeFromFirestore(entry.value);
      if (value != null) {
        lastReadAt[entry.key] = value;
      }
    }
    return Chat(
      chatId: stringFrom(map['chatId']),
      participants: stringListFrom(map['participants']),
      names: names,
      avatars: avatars,
      lastMessage: stringFrom(map['lastMessage']),
      lastSenderId: stringFrom(map['lastSenderId']),
      updatedAt: dateTimeFromFirestore(map['updatedAt']),
      lastReadAt: lastReadAt,
    );
  }

  final String chatId;
  final List<String> participants;
  final Map<String, String> names;
  final Map<String, String> avatars;
  final String lastMessage;
  final String lastSenderId;
  final DateTime? updatedAt;
  final Map<String, DateTime> lastReadAt;

  static String idFor(String a, String b) {
    final List<String> ids = <String>[a, b]..sort();
    return ids.join('_');
  }

  String otherUid(String me) {
    for (final String uid in participants) {
      if (uid != me) return uid;
    }
    return me;
  }

  String nameFor(String uid) => names[uid] ?? 'User';

  String? avatarFor(String uid) {
    final String? value = avatars[uid];
    if (value == null || value.isEmpty) return null;
    return value;
  }

  DateTime? lastReadOf(String uid) => lastReadAt[uid];

  bool hasUnreadFor(String me) {
    if (lastSenderId.isEmpty || lastSenderId == me || updatedAt == null) {
      return false;
    }
    final DateTime? lastRead = lastReadOf(me);
    return lastRead == null || updatedAt!.isAfter(lastRead);
  }
}
