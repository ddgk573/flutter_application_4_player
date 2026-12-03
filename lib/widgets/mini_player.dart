import 'package:flutter/material.dart';
import 'package:flutter_application_4_player/core/app_state.dart';
import 'package:flutter_application_4_player/features/player/player.dart';
import 'package:flutter_application_4_player/widgets/song_cover.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final c = PlayerController.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final song = c.current;
        if (song == null) return const SizedBox.shrink();

        final scheme = Theme.of(context).colorScheme;
        return Material(
          color: scheme.surfaceContainerHighest,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v < -200) {
                c.next();
              } else if (v > 200) {
                c.prev();
              }
            },
            child: InkWell(
              onTap: () => currentTab.value = kPlayerTab,
              child: SizedBox(
                height: 60,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      SongCover(path: song.coverPath, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AutoScrollText(
                              song.songName,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            AutoScrollText(
                              song.authorName,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        iconSize: 32,
                        tooltip: c.isPlaying ? 'Пауза' : 'Играть',
                        icon: Icon(
                          c.isPlaying ? Icons.pause : Icons.play_arrow,
                        ),
                        onPressed: c.toggle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class AutoScrollText extends StatefulWidget {
  final String text;
  final TextStyle? style;

  const AutoScrollText(this.text, {super.key, this.style});

  @override
  State<AutoScrollText> createState() => _AutoScrollTextState();
}

class _AutoScrollTextState extends State<AutoScrollText> {
  final _controller = ScrollController();
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _loop();
  }

  @override
  void didUpdateWidget(AutoScrollText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      if (_controller.hasClients) _controller.jumpTo(0);
      _loop();
    }
  }

  Future<void> _loop() async {
    final id = ++_run;
    bool alive() => mounted && id == _run;

    while (alive()) {
      await Future.delayed(const Duration(milliseconds: 1500));
      if (!alive()) return;
      if (!_controller.hasClients) continue;

      final max = _controller.position.maxScrollExtent;
      if (max <= 0) continue;

      await _controller.animateTo(
        max,
        duration: Duration(milliseconds: (max * 25).round()),
        curve: Curves.linear,
      );
      if (!alive()) return;
      await Future.delayed(const Duration(milliseconds: 1500));
      if (!alive()) return;
      _controller.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _run++;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Text(
        widget.text,
        style: widget.style,
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}
