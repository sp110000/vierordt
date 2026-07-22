// lib/widgets/message_bubble.dart
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';
import '../app_colors.dart';
import '../models/message.dart';
import 'streaming_dots.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  const MessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == MessageRole.user;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) _avatar(),
          if (!isUser) const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.78),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.userBubble : AppColors.aiBubble,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                    border:
                        isUser ? null : Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (message.content.isNotEmpty)
                        MarkdownBody(
                          data: message.content,
                          styleSheet: MarkdownStyleSheet(
                            p: TextStyle(
                              color: isUser ? Colors.black : AppColors.text,
                              fontSize: 14,
                              height: 1.5,
                            ),
                            strong: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isUser ? Colors.black87 : AppColors.teal,
                            ),
                            listBullet: TextStyle(
                              color: isUser ? Colors.black54 : AppColors.teal,
                            ),
                            h3: TextStyle(
                              color: isUser ? Colors.black : AppColors.text,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              height: 2,
                            ),
                          ),
                        ),
                      if (message.isStreaming) ...[
                        const SizedBox(height: 6),
                        const StreamingDots(),
                      ],
                    ],
                  ),
                ),
                if (message.sources != null && message.sources!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, left: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.menu_book_rounded,
                            size: 11, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            message.sources!.join(', '),
                            style: const TextStyle(
                                color: AppColors.textMuted, fontSize: 10),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('HH:mm').format(message.timestamp),
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 10),
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser) _userAvatar(),
        ],
      ),
    );
  }

  Widget _avatar() => Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.tealDark,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.medical_services_rounded,
            size: 16, color: AppColors.teal),
      );

  Widget _userAvatar() => Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.userBubble.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.person_rounded, size: 16, color: Colors.white),
      );
}
