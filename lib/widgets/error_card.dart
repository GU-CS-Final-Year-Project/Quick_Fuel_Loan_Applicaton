import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Reusable error/empty state card.
///
/// Usage examples:
///
/// // Full page error with retry
/// ErrorCard(message: e.toString(), onRetry: _fetchData)
///
/// // Network error
/// ErrorCard.network(onRetry: _fetchData)
///
/// // Empty state
/// ErrorCard.empty(message: 'No riders found', icon: LucideIcons.users)
///
/// // Inline (inside a list/card, not full page)
/// ErrorCard(message: 'Failed to load', inline: true)
class ErrorCard extends StatelessWidget {
  final String message;
  final String? title;
  final IconData? icon;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool inline;
  final _ErrorType _type;

  const ErrorCard({
    super.key,
    required this.message,
    this.title,
    this.icon,
    this.onRetry,
    this.retryLabel = 'Try Again',
    this.inline = false,
  }) : _type = _ErrorType.generic;

  const ErrorCard._typed({
    super.key,
    required this.message,
    this.title,
    this.icon,
    this.onRetry,
    this.retryLabel = 'Try Again',
    this.inline = false,
    required _ErrorType type,
  }) : _type = type;

  /// Network / connection error
  factory ErrorCard.network({
    Key? key,
    String message = 'Unable to connect to server.\nCheck your internet connection.',
    VoidCallback? onRetry,
    bool inline = false,
  }) =>
      ErrorCard._typed(
        key: key,
        message: message,
        title: 'Connection Error',
        icon: LucideIcons.wifiOff,
        onRetry: onRetry,
        retryLabel: 'Retry',
        inline: inline,
        type: _ErrorType.network,
      );

  /// Empty state — no data found
  factory ErrorCard.empty({
    Key? key,
    String message = 'Nothing here yet.',
    String? title,
    IconData? icon,
    VoidCallback? onRetry,
    String retryLabel = 'Refresh',
    bool inline = false,
  }) =>
      ErrorCard._typed(
        key: key,
        message: message,
        title: title,
        icon: icon ?? LucideIcons.inbox,
        onRetry: onRetry,
        retryLabel: retryLabel,
        inline: inline,
        type: _ErrorType.empty,
      );

  /// Server / API error
  factory ErrorCard.server({
    Key? key,
    String message = 'Something went wrong on the server.',
    VoidCallback? onRetry,
    bool inline = false,
  }) =>
      ErrorCard._typed(
        key: key,
        message: message,
        title: 'Server Error',
        icon: LucideIcons.serverCrash,
        onRetry: onRetry,
        retryLabel: 'Try Again',
        inline: inline,
        type: _ErrorType.server,
      );

  // ── Resolve display properties ──────────────────────────────────────────
  _ErrorConfig get _config {
    switch (_type) {
      case _ErrorType.network:
        return _ErrorConfig(
          icon: icon ?? LucideIcons.wifiOff,
          iconColor: const Color(0xFFEF4444),
          iconBg: const Color(0xFFFEF2F2),
          title: title ?? 'Connection Error',
          borderColor: const Color(0xFFFECACA),
          bg: const Color(0xFFFFF5F5),
        );
      case _ErrorType.empty:
        return _ErrorConfig(
          icon: icon ?? LucideIcons.inbox,
          iconColor: const Color(0xFF6B7280),
          iconBg: const Color(0xFFF3F4F6),
          title: title ?? 'Nothing Found',
          borderColor: const Color(0xFFE5E7EB),
          bg: Colors.white,
        );
      case _ErrorType.server:
        return _ErrorConfig(
          icon: icon ?? LucideIcons.serverCrash,
          iconColor: const Color(0xFFEF4444),
          iconBg: const Color(0xFFFEF2F2),
          title: title ?? 'Server Error',
          borderColor: const Color(0xFFFECACA),
          bg: const Color(0xFFFFF5F5),
        );
      case _ErrorType.generic:
      default:
        return _ErrorConfig(
          icon: icon ?? LucideIcons.alertCircle,
          iconColor: const Color(0xFFEF4444),
          iconBg: const Color(0xFFFEF2F2),
          title: title ?? 'Something Went Wrong',
          borderColor: const Color(0xFFFECACA),
          bg: const Color(0xFFFFF5F5),
        );
    }
  }

  // ── Clean up error message ──────────────────────────────────────────────
  String get _cleanMessage {
    String msg = message
        .replaceAll('Exception: ', '')
        .replaceAll('exception: ', '')
        .replaceAll('Failed to connect to server: Exception: ', '')
        .replaceAll('Failed to connect to server: ', '')
        .trim();

    // Truncate very long messages
    if (msg.length > 200) msg = '${msg.substring(0, 200)}...';
    return msg;
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _config;

    if (inline) return _buildInline(cfg);
    return _buildFull(cfg);
  }

  // ── Full-page / centered version ────────────────────────────────────────
  Widget _buildFull(_ErrorConfig cfg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon circle
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: cfg.iconBg,
                shape: BoxShape.circle,
                border: Border.all(color: cfg.borderColor, width: 1.5),
              ),
              child: Icon(cfg.icon, color: cfg.iconColor, size: 36),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              cfg.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 8),

            // Message
            Text(
              _cleanMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF6B7280),
                height: 1.5,
              ),
            ),

            if (onRetry != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(LucideIcons.refreshCw, size: 16),
                label: Text(retryLabel),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF111827),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Inline / compact version ────────────────────────────────────────────
  Widget _buildInline(_ErrorConfig cfg) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cfg.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cfg.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: cfg.iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(cfg.icon, color: cfg.iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cfg.title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _cleanMessage,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                    height: 1.4,
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onRetry,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.refreshCw, size: 12, color: cfg.iconColor),
                        const SizedBox(width: 4),
                        Text(
                          retryLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: cfg.iconColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Internal types ──────────────────────────────────────────────────────────
enum _ErrorType { generic, network, empty, server }

class _ErrorConfig {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final Color borderColor;
  final Color bg;

  const _ErrorConfig({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.borderColor,
    required this.bg,
  });
}
