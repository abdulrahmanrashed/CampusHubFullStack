import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_gemini/flutter_gemini.dart';

class Chatbot extends StatefulWidget {
  const Chatbot({super.key});

  @override
  State<Chatbot> createState() => _ChatbotState();
}

class _ChatbotState extends State<Chatbot> {
  final TextEditingController _controller = TextEditingController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  late final Gemini gemini;

  @override
  void initState() {
    super.initState();
    Gemini.init(apiKey: dotenv.env['GEMINI_API_KEY'] ?? '');
    gemini = Gemini.instance;
    _addBotMessage('مرحباً! كيف يمكنني مساعدتك اليوم؟');
  }

  void _addBotMessage(String text) {
    setState(() {
      _messages.insert(0, ChatMessage(
        text: text,
        isUser: false,
        sentTime: DateTime.now(),
      ));
    });
  }

  void _addUserMessage(String text) {
    setState(() {
      _messages.insert(0, ChatMessage(
        text: text,
        isUser: true,
        sentTime: DateTime.now(),
      ));
    });
  }

  Future<void> _processInput() async {
    if (_controller.text.isEmpty || _isLoading) return;

    final userInput = _controller.text;
    _controller.clear();
    _addUserMessage(userInput);

    setState(() => _isLoading = true);

    try {
      final response = await gemini.chat([
        Content(parts: [Part.text(userInput)], role: 'user'),
      ]);

      if (response?.output != null) {
        _addBotMessage(response!.output!);
      }
    } catch (e) {
      _addBotMessage('حدث خطأ أثناء معالجة طلبك: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ai'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];
                  return ChatBubble(
                    message: message.text,
                    isUser: message.isUser,
                    time: message.sentTime,
                  );
                }),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: '...اكتب سؤالك هنا',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onSubmitted: (_) => _processInput(),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: Theme.of(context).primaryColor,
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: _processInput,
            ),
          ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime sentTime;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.sentTime,
  });
}

class ChatBubble extends StatelessWidget {
  final String message;
  final bool isUser;
  final DateTime time;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isUser,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment:
        isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isUser
                    ? Theme.of(context).primaryColor
                    : Colors.grey[200],
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 0),
                  bottomRight: Radius.circular(isUser ? 0 : 16),
                ),
              ),
              child: Text(
                message,
                style: TextStyle(
                  color: isUser ? Colors.white : Colors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
