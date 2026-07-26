import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';

class EqualizerScreen extends StatefulWidget {
  final MusicController controller;

  const EqualizerScreen({super.key, required this.controller});

  @override
  State<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends State<EqualizerScreen> {
  final List<String> frequencies = [
    '60 Hz',
    '150 Hz',
    '400 Hz',
    '1 kHz',
    '2.5 kHz',
    '6 kHz',
    '16 kHz'
  ];

  final Map<String, List<double>> presets = {
    'Vox Bass Boost': [4.5, 3.0, 0.5, 0.0, 1.0, 2.5, 3.5],
    '80s Retro Synth': [3.0, 1.5, -1.0, 2.0, 3.5, 4.0, 4.5],
    'Vocal Clarity': [-1.5, 0.0, 2.5, 4.0, 3.5, 2.0, 0.5],
    'Party Punch': [5.0, 3.5, 1.0, -1.0, 2.0, 4.0, 5.0],
    'Acoustic Warmth': [2.0, 2.5, 1.5, 0.5, 1.0, 2.0, 1.5],
    'Flat Studio': [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
  };

  @override
  Widget build(BuildContext context) {
    final pal = widget.controller.currentPalette;
    final bands = widget.controller.eqBands;

    return Scaffold(
      backgroundColor: pal.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  VoxIconButton(
                    icon: Icons.arrow_back,
                    color: pal.cardBg,
                    borderColor: pal.dark,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: pal.yellow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: pal.dark, width: 3),
                      boxShadow: [
                        BoxShadow(color: pal.dark, offset: const Offset(3, 3)),
                      ],
                    ),
                    child: Text(
                      'STUDIO EQUALIZER',
                      style: GoogleFonts.epilogue(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                        fontSize: 13,
                        color: pal.dark,
                      ),
                    ),
                  ),
                  VoxIconButton(
                    icon: Icons.refresh,
                    color: pal.cyan,
                    borderColor: pal.dark,
                    onTap: () => widget.controller.resetEq(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SELECT EQ PRESET',
                      style: GoogleFonts.epilogue(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: pal.text,
                      ),
                    ),
                    const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: presets.keys.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final presetName = presets.keys.elementAt(index);
                final isSelected = widget.controller.activeEqPresetName == presetName;
                return GestureDetector(
                  onTap: () {
                    widget.controller.applyEqPreset(presetName, presets[presetName]!);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? pal.yellow : pal.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: pal.dark, width: 2.5),
                      boxShadow: isSelected
                          ? []
                          : [
                              BoxShadow(color: pal.dark, offset: const Offset(3, 3)),
                            ],
                    ),
                    child: Center(
                      child: Text(
                        presetName.toUpperCase(),
                        style: GoogleFonts.epilogue(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          color: isSelected ? pal.dark : pal.text,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          VoxCard(
            color: pal.cardBg,
            borderColor: pal.dark,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '7-BAND EQUALIZER',
                        style: GoogleFonts.epilogue(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: pal.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    VoxBadge(
                      text: widget.controller.activeEqPresetName,
                      color: pal.pink,
                      textColor: Colors.white,
                      borderColor: pal.dark,
                    ),
                    const SizedBox(width: 8),
                    Switch(
                      value: widget.controller.isEqEnabled,
                      onChanged: (val) => widget.controller.toggleEq(),
                      activeThumbColor: pal.yellow,
                      activeTrackColor: pal.dark,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: pal.dark.withValues(alpha: 0.5),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: List.generate(7, (index) {
                      final double val = bands[index]; // -12 to +12
                      final double norm = ((val + 12.0) / 24.0).clamp(0.0, 1.0);

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${val >= 0 ? '+' : ''}${val.toInt()}',
                              style: GoogleFonts.epilogue(
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                                color: pal.text,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 160,
                              width: 32,
                              child: RotatedBox(
                                quarterTurns: 3,
                                child: VoxSlider(
                                  value: norm,
                                  thumbColor: index % 2 == 0 ? pal.pink : pal.yellow,
                                  borderColor: pal.dark,
                                  isSquareThumb: true,
                                  onChanged: (newNorm) {
                                    double newGain = (newNorm * 24.0) - 12.0;
                                    widget.controller.setEqBand(index, newGain);
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              frequencies[index].replaceAll(' ', '\n'),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.epilogue(
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                                height: 1.2,
                                color: pal.text,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Text(
            'SPACE & SPATIAL AUDIO FX',
            style: GoogleFonts.epilogue(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: pal.text,
            ),
          ),
          const SizedBox(height: 12),
          VoxCard(
            color: pal.purple,
            borderColor: pal.dark,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '3D VIRTUAL SURROUND SOUND',
                        style: GoogleFonts.epilogue(
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      '${(widget.controller.surroundLevel * 100).toInt()}%',
                      style: GoogleFonts.epilogue(
                        fontWeight: FontWeight.w900,
                        color: pal.yellow,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                VoxSlider(
                  value: widget.controller.surroundLevel,
                  thumbColor: pal.yellow,
                  borderColor: pal.dark,
                  onChanged: (val) => widget.controller.setSurround(val),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'CONCERT HALL REVERB',
                        style: GoogleFonts.epilogue(
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      '${(widget.controller.reverbLevel * 100).toInt()}%',
                      style: GoogleFonts.epilogue(
                        fontWeight: FontWeight.w900,
                        color: pal.cyan,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                VoxSlider(
                  value: widget.controller.reverbLevel,
                  thumbColor: pal.cyan,
                  borderColor: pal.dark,
                  onChanged: (val) => widget.controller.setReverb(val),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
],
        ),
      ),
    );
  }
}
