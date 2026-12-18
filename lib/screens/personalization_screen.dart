import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import '../core/widgets/animated_backdrop.dart';
import '../theme/accent.dart';
import '../theme/theme_controller.dart';
import '../theme/theme_presets.dart';
import 'theme_preview.dart';

/// Todo lo que cambia cómo se ve la app, en un solo lugar: temas completos,
/// modo claro/oscuro, color de acento y efectos. Lo que se agregue de
/// personalización va acá.
class PersonalizationScreen extends StatefulWidget {
  const PersonalizationScreen({super.key});

  @override
  State<PersonalizationScreen> createState() => _PersonalizationScreenState();
}

class _PersonalizationScreenState extends State<PersonalizationScreen> {
  final AppSettings _settings = AppSettings.instance;
  late bool _dynamicColors = _settings.dynamicColors;
  late bool _introAnimation = _settings.introAnimation;

  Widget _sectionTitle(String text) => Text(
    text,
    style: TextStyle(
      fontWeight: FontWeight.bold,
      color: context.accent,
      fontSize: 13,
    ),
  );

  /// Todos los temas como miniaturas (la "carátula" de cada uno), de a dos.
  Widget _themeGrid(AppThemeController theme) {
    final mode = theme.mode;
    final dark =
        mode == 'dark' ||
        mode == 'amoled' ||
        (mode == 'system' &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    final classic = classicPreviewPreset(
      accent: AppThemeController.accents[theme.accentIndex].color,
      dark: dark,
      amoled: mode == 'amoled',
    );
    final width = (MediaQuery.sizeOf(context).width - 32 - 12) / 2;
    final all = <ThemePreset>[classic, ...themePresets];
    return Wrap(
      spacing: 12,
      runSpacing: 14,
      children: [
        for (final preset in all)
          SizedBox(
            width: width,
            child: ThemePreview(
              preset: preset,
              selected: (theme.preset?.id ?? classicThemeId) == preset.id,
              onTap: () => theme.setPreset(preset.id),
            ),
          ),
      ],
    );
  }

  Widget _modeCard(AppThemeController theme) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Modo', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final entry in AppThemeController.modeLabels.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: theme.mode == entry.key,
                  onSelected: (_) => theme.setMode(entry.key),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _accentCard(AppThemeController theme) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Color de acento',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          const Text(
            'El color principal: botones, íconos elegidos y barra de arriba.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < AppThemeController.accents.length; i++)
                Semantics(
                  label: AppThemeController.accents[i].name,
                  button: true,
                  child: GestureDetector(
                    onTap: () => theme.setAccent(i),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppThemeController.accents[i].color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.accentIndex == i
                              ? Theme.of(context).colorScheme.onSurface
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: theme.accentIndex == i
                          ? Icon(
                              Icons.check,
                              color: Theme.of(context).colorScheme.onPrimary,
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _presetNote() => const Card(
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Text(
        'Este tema trae sus propios colores y su propio modo. Para elegir '
        'modo claro, oscuro o AMOLED y un color de acento, volvé al tema '
        '"Clásico".',
        style: TextStyle(fontSize: 12, color: Colors.grey),
      ),
    ),
  );

  Widget _effectsCard() => Card(
    child: Column(
      children: [
        SwitchListTile(
          title: const Text('Colores de la carátula'),
          subtitle: const Text(
            'En "Sonando", el fondo y los botones toman el color de la '
            'canción que suena.',
          ),
          value: _dynamicColors,
          onChanged: (value) {
            _settings.setDynamicColors(value);
            setState(() => _dynamicColors = value);
          },
        ),
        SwitchListTile(
          title: const Text('Animación de inicio'),
          subtitle: const Text(
            'Al abrir la app, el logo se anima con los colores de tu tema. '
            'Tocá la pantalla para saltearla.',
          ),
          value: _introAnimation,
          onChanged: (value) {
            _settings.setIntroAnimation(value);
            setState(() => _introAnimation = value);
          },
        ),
        ValueListenableBuilder<bool>(
          valueListenable: BackdropSetting.enabled,
          builder: (context, enabled, _) => SwitchListTile(
            title: const Text('Fondo animado'),
            subtitle: const Text(
              'En la Biblioteca, un fondo que se mueve despacio con los '
              'colores del tema.',
            ),
            value: enabled,
            onChanged: BackdropSetting.set,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Personalización')),
      body: ListenableBuilder(
        listenable: theme,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionTitle('TEMA'),
            const SizedBox(height: 8),
            _themeGrid(theme),
            const SizedBox(height: 16),
            if (theme.preset == null) ...[
              _sectionTitle('MODO'),
              const SizedBox(height: 8),
              _modeCard(theme),
              const SizedBox(height: 16),
              _sectionTitle('ACENTO'),
              const SizedBox(height: 8),
              _accentCard(theme),
            ] else
              _presetNote(),
            const SizedBox(height: 16),
            _sectionTitle('EFECTOS'),
            const SizedBox(height: 8),
            _effectsCard(),
          ],
        ),
      ),
    );
  }
}
