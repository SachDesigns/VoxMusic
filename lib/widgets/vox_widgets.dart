import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:flutter/services.dart';
import '../services/music_controller.dart';
import '../models/song_model.dart';


class VoxCard extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color borderColor;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Offset shadowOffset;
  final double borderRadius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const VoxCard({
    super.key,
    required this.child,
    required this.color,
    this.borderColor = const Color(0xFF111111),
    this.padding,
    this.margin,
    this.shadowOffset = const Offset(4, 4),
    this.borderRadius = 16.0,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = Container(
      margin: margin,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 3),
        boxShadow: [
          BoxShadow(
            color: borderColor,
            offset: shadowOffset,
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );

    if (onTap != null || onLongPress != null) {
      return GestureDetector(
        onTapDown: (_) {
          if (MusicController.globalHapticsEnabled) {
            HapticFeedback.mediumImpact();
          }
        },
        onTap: onTap,
        onLongPress: onLongPress,
        child: content,
      );
    }
    return content;
  }
}

class VoxIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final Color iconColor;
  final Color borderColor;
  final double size;
  final double iconSize;
  final bool isSquare;

  const VoxIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color = const Color(0xFFFFFFFF),
    this.iconColor = const Color(0xFF111111),
    this.borderColor = const Color(0xFF111111),
    this.size = 44,
    this.iconSize = 24,
    this.isSquare = false,
  });

  @override
  State<VoxIconButton> createState() => _VoxIconButtonState();
}

class _VoxIconButtonState extends State<VoxIconButton> {
  bool isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        if (MusicController.globalHapticsEnabled) {
          HapticFeedback.mediumImpact();
        }
        setState(() => isPressed = true);
      },
      onTapUp: (_) {
        setState(() => isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(
          isPressed ? 3 : 0,
          isPressed ? 3 : 0,
          0,
        ),
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: widget.color,
          shape: widget.isSquare ? BoxShape.rectangle : BoxShape.circle,
          borderRadius: widget.isSquare ? BorderRadius.circular(12) : null,
          border: Border.all(color: widget.borderColor, width: 3),
          boxShadow: isPressed
              ? []
              : [
                  BoxShadow(
                    color: widget.borderColor,
                    offset: const Offset(3, 3),
                  ),
                ],
        ),
        child: Icon(widget.icon, color: widget.iconColor, size: widget.iconSize),
      ),
    );
  }
}

class VoxButton extends StatefulWidget {
  final String text;
  final VoidCallback onTap;
  final Color color;
  final Color textColor;
  final Color borderColor;
  final IconData? icon;
  final double height;

  const VoxButton({
    super.key,
    required this.text,
    required this.onTap,
    required this.color,
    this.textColor = const Color(0xFF111111),
    this.borderColor = const Color(0xFF111111),
    this.icon,
    this.height = 48,
  });

  @override
  State<VoxButton> createState() => _VoxButtonState();
}

class _VoxButtonState extends State<VoxButton> {
  bool isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        if (MusicController.globalHapticsEnabled) {
          HapticFeedback.lightImpact();
        }
        setState(() => isPressed = true);
      },
      onTapUp: (_) {
        setState(() => isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(
          isPressed ? 3 : 0,
          isPressed ? 3 : 0,
          0,
        ),
        height: widget.height,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.borderColor, width: 3),
          boxShadow: isPressed
              ? []
              : [
                  BoxShadow(
                    color: widget.borderColor,
                    offset: const Offset(4, 4),
                  ),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, color: widget.textColor, size: 20),
              const SizedBox(width: 8),
            ],
            Text(
              widget.text.toUpperCase(),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                letterSpacing: 1.2,
                color: widget.textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VoxBadge extends StatelessWidget {
  final String text;
  final Color color;
  final Color textColor;
  final Color borderColor;

  const VoxBadge({
    super.key,
    required this.text,
    required this.color,
    this.textColor = const Color(0xFF111111),
    this.borderColor = const Color(0xFF111111),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 10,
          letterSpacing: 1.0,
          color: textColor,
        ),
      ),
    );
  }
}

class VoxSlider extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final Color thumbColor;
  final Color borderColor;
  final bool isSquareThumb;

  const VoxSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.thumbColor,
    this.borderColor = const Color(0xFF111111),
    this.isSquareThumb = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double thumbSize = isSquareThumb ? 18 : 24;
        final double trackHeight = 10;
        final double thumbLeft = value * (width - thumbSize);

        return GestureDetector(
          onPanUpdate: (details) {
            double localX = details.localPosition.dx;
            double newValue = (localX - thumbSize / 2) / (width - thumbSize);
            onChanged(newValue.clamp(0.0, 1.0));
          },
          onTapDown: (details) {
            double localX = details.localPosition.dx;
            double newValue = (localX - thumbSize / 2) / (width - thumbSize);
            onChanged(newValue.clamp(0.0, 1.0));
          },
          child: Container(
            height: 32,
            color: Colors.transparent,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  width: double.infinity,
                  height: trackHeight,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(isSquareThumb ? 0 : 6),
                    border: Border.all(color: borderColor, width: 2.5),
                  ),
                ),
                Container(
                  width: (width * value).clamp(0.0, width),
                  height: trackHeight,
                  decoration: BoxDecoration(
                    color: thumbColor.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(isSquareThumb ? 0 : 6),
                  ),
                ),
                Positioned(
                  left: thumbLeft.clamp(0.0, width - thumbSize),
                  child: Container(
                    width: thumbSize,
                    height: thumbSize + (isSquareThumb ? 6 : 0),
                    decoration: BoxDecoration(
                      color: thumbColor,
                      shape: isSquareThumb ? BoxShape.rectangle : BoxShape.circle,
                      border: Border.all(color: borderColor, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: borderColor,
                          offset: const Offset(2, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class VoxSongCover extends StatelessWidget {
  final Song song;
  final double size;
  final double borderRadius;
  final bool isPlaying;

  const VoxSongCover({
    super.key,
    required this.song,
    this.size = 54,
    this.borderRadius = 12,
    this.isPlaying = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: song.coverColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: const Color(0xFF1E1E24), width: 2.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E1E24),
            offset: const Offset(2, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 2.5),
        child: song.deviceId != null
            ? CachedArtworkWidget(
                key: ValueKey('${song.deviceId}_${song.artVersion}'),
                id: song.deviceId!,
                width: size,
                height: size,
                decodeSize: (size * 3).toInt().clamp(200, 800),
                decodeQuality: 90,
                nullArtworkWidget: _buildVoxArt(),
              )
            : _buildVoxArt(),
      ),
    );
  }

  Widget _buildVoxArt() {
    return Container(
      width: size,
      height: size,
      color: song.coverColor,
      child: Center(
        child: Icon(
          isPlaying ? Icons.graphic_eq : Icons.music_note,
          color: const Color(0xFF1E1E24),
          size: size * 0.5,
        ),
      ),
    );
  }
}

class CachedArtworkWidget extends StatefulWidget {
  final int id;
  final double width;
  final double height;
  final Widget nullArtworkWidget;
  final int decodeSize;
  final int decodeQuality;

  const CachedArtworkWidget({
    super.key,
    required this.id,
    required this.width,
    required this.height,
    required this.nullArtworkWidget,
    this.decodeSize = 500,
    this.decodeQuality = 90,
  });

  static final Map<String, Uint8List?> cache = {};
  static final Map<String, Future<Uint8List?>> _inFlight = {};

  @override
  State<CachedArtworkWidget> createState() => _CachedArtworkWidgetState();
}

class _CachedArtworkWidgetState extends State<CachedArtworkWidget> {
  Uint8List? _bytes;
  bool _loaded = false;

  String get _cacheKey => '${widget.id}_${widget.decodeSize}';

  @override
  void initState() {
    super.initState();
    _loadArtwork();
  }

  @override
  void didUpdateWidget(covariant CachedArtworkWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.decodeSize != widget.decodeSize) {
      _loadArtwork();
    }
  }

  Future<void> _loadArtwork() async {
    if (CachedArtworkWidget.cache.containsKey(_cacheKey)) {
      if (mounted && (_bytes == null || !_loaded)) {
        setState(() {
          _bytes = CachedArtworkWidget.cache[_cacheKey];
          _loaded = true;
        });
      }
      return;
    }

    try {
      final Future<Uint8List?> future = CachedArtworkWidget._inFlight.putIfAbsent(
        _cacheKey,
        () => OnAudioQuery().queryArtwork(
          widget.id,
          ArtworkType.AUDIO,
          format: ArtworkFormat.JPEG,
          size: widget.decodeSize,
          quality: widget.decodeQuality,
        ),
      );

      final bytes = await future;
      CachedArtworkWidget._inFlight.remove(_cacheKey);
      CachedArtworkWidget.cache[_cacheKey] = bytes;
      if (mounted) {
        setState(() {
          _bytes = bytes;
          _loaded = true;
        });
      }
    } catch (_) {
      CachedArtworkWidget._inFlight.remove(_cacheKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded && !CachedArtworkWidget.cache.containsKey(_cacheKey)) {
      return widget.nullArtworkWidget;
    }
    final data = _bytes ?? CachedArtworkWidget.cache[_cacheKey];
    if (data == null || data.isEmpty) {
      return widget.nullArtworkWidget;
    }
    return Image.memory(
      data,
      width: widget.width,
      height: widget.height,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      filterQuality: FilterQuality.high,
    );
  }
}

class VoxSongRow extends StatelessWidget {
  final Song song;
  final dynamic pal;
  final bool isCurrent;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onMoreTap;
  final Widget? trailing;

  const VoxSongRow({
    super.key,
    required this.song,
    required this.pal,
    required this.isCurrent,
    required this.isSelected,
    required this.isSelectionMode,
    required this.onTap,
    required this.onLongPress,
    required this.onMoreTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final rowTextColor = isCurrent ? pal.dark : pal.text;
    return VoxCard(
      color: isCurrent ? pal.yellow : pal.cardBg,
      borderColor: isSelected ? pal.pink : pal.dark,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      onLongPress: onLongPress,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (isSelectionMode) ...[
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? pal.pink : Colors.transparent,
                border: Border.all(
                  color: isSelected ? pal.pink : pal.dark.withValues(alpha: 0.3),
                  width: 2.5,
                ),
              ),
              child: isSelected 
                  ? const Icon(Icons.check, color: Colors.white, size: 16)
                  : null,
            ),
          ],
          VoxSongCover(
            song: song,
            size: 48,
            borderRadius: 10,
            isPlaying: isCurrent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  style: TextStyle(fontWeight: FontWeight.w900, color: rowTextColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  song.artist,
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: rowTextColor.withValues(alpha: 0.7)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          ?trailing,
          IconButton(
            icon: Icon(Icons.more_vert, color: rowTextColor),
            onPressed: onMoreTap,
          ),
        ],
      ),
    );
  }
}


