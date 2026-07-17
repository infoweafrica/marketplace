class ChatRepository {
  Future<List<dynamic>> getChats() async => [];
  Future<List<dynamic>> getMessages(String roomId) async => [];
  Future<void> sendMessage(String roomId, String text) async {}
}