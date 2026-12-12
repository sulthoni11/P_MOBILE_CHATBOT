import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: CleanIphoneChatScreen(),
  ));
}

class ChatMessage {
  final String text;
  final bool isUser;
  final String timestamp;
  final bool isError;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isError = false,
  });
}

class CleanIphoneChatScreen extends StatefulWidget {
  const CleanIphoneChatScreen({super.key});

  @override
  State<CleanIphoneChatScreen> createState() => _CleanIphoneChatScreenState();
}

class _CleanIphoneChatScreenState extends State<CleanIphoneChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final TextEditingController _urlController;

  final String _apiKey = 'qna-st407';
  bool _isTyping = false;
  bool _hasText = false;

  final List<ChatMessage> _messages = [
    ChatMessage(
      text: 'Halo! Silakan ketik pertanyaan apa saja di bawah.',
      isUser: false,
      timestamp: _formatTimeNow(),
    ),
  ];

  static String _formatTimeNow() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  static String _extractShortTime(String? apiTimestamp) {
    if (apiTimestamp != null && apiTimestamp.length >= 16) {
      return apiTimestamp.substring(11, 16); // Ambil HH:mm dari "2026-12-02 02:19:33"
    }
    return _formatTimeNow();
  }

  @override
  void initState() {
    super.initState();
    String defaultUrl = 'http://127.0.0.1:8080/index.php';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      defaultUrl = 'http://10.0.2.2:8080/index.php';
    }
    _urlController = TextEditingController(text: defaultUrl);

    _msgController.addListener(() {
      setState(() {
        _hasText = _msgController.text.trim().isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final query = _msgController.text.trim();
    if (query.isEmpty || _isTyping) return;

    _msgController.clear();
    setState(() {
      _messages.add(ChatMessage(
        text: query,
        isUser: true,
        timestamp: _formatTimeNow(),
      ));
      _isTyping = true;
    });
    _scrollToBottom();

    try {
      final baseUrl = _urlController.text.trim();
      final uri = Uri.parse(baseUrl).replace(queryParameters: {
        'key': _apiKey,
        'input': query,
      });

      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final bool isOk = decoded['message'] == 'OK';

      setState(() {
        _messages.add(ChatMessage(
          text: isOk
              ? (decoded['response']?.toString() ?? 'Tidak ada jawaban.')
              : 'Error (${decoded['message']})',
          isUser: false,
          timestamp: _extractShortTime(decoded['timestamp']?.toString()),
          isError: !isOk,
        ));
      });
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          text: 'Gagal terhubung ke server:\n$e',
          isUser: false,
          timestamp: _formatTimeNow(),
          isError: true,
        ));
      });
    } finally {
      setState(() => _isTyping = false);
      _scrollToBottom();
    }
  }

  void _showUrlSettings() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Pengaturan Server API',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Colors.black87),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _urlController,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF2F2F7),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '• Chrome/Windows: http://127.0.0.1:8080/index.php\n'
              '• Emulator Android: http://10.0.2.2:8080/index.php\n'
              '• HP Fisik: http://IP_LAPTOP:8080/index.php',
              style: TextStyle(color: Colors.black54, fontSize: 11, height: 1.5),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Selesai',
              style: TextStyle(color: Color(0xFF007AFF), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7), // iOS Grouped Background
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.95),
        elevation: 0.4,
        shadowColor: Colors.black26,
        centerTitle: false,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFF34C759), Color(0xFF30B0C7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Center(
                child: Icon(Icons.smart_toy_rounded, color: Colors.white, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'QnA Assistant',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  _isTyping ? 'mengetik...' : 'online',
                  style: TextStyle(
                    color: _isTyping ? const Color(0xFF007AFF) : const Color(0xFF34C759),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Bersihkan Chat',
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFF007AFF), size: 22),
            onPressed: () {
              setState(() {
                _messages.clear();
              });
            },
          ),
          IconButton(
            tooltip: 'Atur Server',
            icon: const Icon(Icons.tune_rounded, color: Color(0xFF007AFF), size: 22),
            onPressed: _showUrlSettings,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Area Daftar Chat (Kanan & Kiri)
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isTyping && index == _messages.length) {
                  return _buildTypingBubble();
                }
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),

          // Input Bar Ala iPhone (Otomatis naik di atas keyboard)
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE5E5EA), width: 0.8)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFE5E5EA)),
                        ),
                        child: TextField(
                          controller: _msgController,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                          style: const TextStyle(
                            fontSize: 15.5,
                            color: Colors.black87,
                            height: 1.3,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Ketik pesan...',
                            hintStyle: TextStyle(color: Color(0xFF8E8E93), fontSize: 15.5),
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Tombol Kirim Bulat Ala iMessage / WA iOS
                    GestureDetector(
                      onTap: _hasText && !_isTyping ? _sendMessage : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 38,
                        height: 38,
                        margin: const EdgeInsets.only(bottom: 2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _hasText && !_isTyping
                              ? const Color(0xFF007AFF) // iOS System Blue
                              : const Color(0xFFD1D1D6),
                        ),
                        child: const Icon(
                          Icons.arrow_upward_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    final bool isUser = msg.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () {
          Clipboard.setData(ClipboardData(text: msg.text));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pesan disalin'),
              duration: Duration(seconds: 1),
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: isUser
                ? const Color(0xFF007AFF) // Gelembung Kanan (Biru iOS)
                : (msg.isError ? const Color(0xFFFFEBEB) : Colors.white), // Gelembung Kiri (Putih Bersih)
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isUser ? 18 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 18),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                msg.text,
                style: TextStyle(
                  color: isUser
                      ? Colors.white
                      : (msg.isError ? const Color(0xFFD70015) : Colors.black87),
                  fontSize: 15.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    msg.timestamp,
                    style: TextStyle(
                      color: isUser ? Colors.white70 : const Color(0xFF8E8E93),
                      fontSize: 10.5,
                    ),
                  ),
                  if (isUser) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.done_all_rounded, size: 14, color: Colors.white70),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Text(
          '•••',
          style: TextStyle(
            color: Color(0xFF8E8E93),
            fontSize: 16,
            letterSpacing: 3,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}