import 'dart:async';

import 'package:flutter/material.dart';

class FlashSaleCountdown extends StatefulWidget {
  final DateTime? endsAt;
  final Color color;
  final VoidCallback? onExpired;

  const FlashSaleCountdown({
    super.key,
    required this.endsAt,
    required this.color,
    this.onExpired,
  });

  @override
  State<FlashSaleCountdown> createState() =>
      _FlashSaleCountdownState();
}

class _FlashSaleCountdownState extends State<FlashSaleCountdown> {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _expired = false;

  @override
  void initState() {
    super.initState();

    final endsAt = widget.endsAt;

    if (endsAt == null) return;

    _remaining = endsAt.difference(DateTime.now());

    if (_remaining <= Duration.zero) {
      _remaining = Duration.zero;
      _expired = true;

      _notifyExpired();
    } else {
      _startTimer();
    }
  }

  @override
  void didUpdateWidget(covariant FlashSaleCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.endsAt == widget.endsAt) return;

    _timer?.cancel();
    _expired = false;
    _remaining = Duration.zero;

    final endsAt = widget.endsAt;

    if (endsAt == null) return;

    _remaining = endsAt.difference(DateTime.now());

    if (_remaining <= Duration.zero) {
      _remaining = Duration.zero;
      _expired = true;
      _notifyExpired();
    } else {
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (_) => _updateRemaining(),
    );
  }

  void _notifyExpired() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onExpired?.call();
    });
  }


  void _updateRemaining() {
    final endsAt = widget.endsAt;

    if (!mounted || endsAt == null || _expired) return;

    final remaining = endsAt.difference(DateTime.now());

    if (remaining <= Duration.zero) {
      _timer?.cancel();

      setState(() {
        _remaining = Duration.zero;
        _expired = true;
      });

      _notifyExpired();
      return;
    }

    setState(() {
      _remaining = remaining;
    });
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    String twoDigits(int value) =>
        value.toString().padLeft(2, '0');

    if (hours > 0) {
      return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }

    return '${twoDigits(duration.inMinutes)}:${twoDigits(seconds)}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.endsAt == null) {
      return const SizedBox.shrink();
    }

    return Text(
        _expired ? 'Expired' : _formatDuration(_remaining),
        style: TextStyle(
          fontSize : 11,
          fontWeight: FontWeight.w600,
          color: widget.color,
        ));
  }
}