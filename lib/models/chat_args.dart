class ChatArgs {
  const ChatArgs({
    required this.peerUid,
    required this.peerName,
    this.peerAvatarUrl,
  });

  final String peerUid;
  final String peerName;
  final String? peerAvatarUrl;
}
