import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/core/di/injection_container.dart';
import 'package:app/core/theme/tokens/spacing_tokens.dart';
import 'package:app/design_system/templates/page_gutter.dart';
import 'package:app/features/agent/domain/entities/llm_settings.dart';
import 'package:app/features/agent/presentation/bloc/ai_settings_cubit.dart';

class AiSettingsPage extends StatelessWidget {
  const AiSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AiSettingsCubit>()..load(),
      child: const _AiSettingsView(),
    );
  }
}

class _AiSettingsView extends StatefulWidget {
  const _AiSettingsView();

  @override
  State<_AiSettingsView> createState() => _AiSettingsViewState();
}

class _AiSettingsViewState extends State<_AiSettingsView> {
  final _model = TextEditingController();
  final _apiKey = TextEditingController();
  final _baseUrl = TextEditingController();
  LlmProvider _provider = LlmProvider.anthropic;
  bool _showKey = false;

  @override
  void dispose() {
    _model.dispose();
    _apiKey.dispose();
    _baseUrl.dispose();
    super.dispose();
  }

  void _fill(LlmSettings settings) {
    _provider = settings.provider;
    _model.text = settings.model;
    _apiKey.text = settings.apiKey;
    _baseUrl.text = settings.baseUrl;
  }

  void _save() {
    context.read<AiSettingsCubit>().save(
          LlmSettings(
            provider: _provider,
            model: _model.text.trim().isEmpty
                ? _provider.defaultModel
                : _model.text.trim(),
            apiKey: _apiKey.text.trim(),
            baseUrl: _baseUrl.text.trim(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AiSettingsCubit, AiSettingsState>(
      listenWhen: (previous, current) =>
          previous.settings != current.settings ||
          previous.savedAt != current.savedAt,
      listener: (context, state) {
        final settings = state.settings;
        if (settings != null && !state.saving) setState(() => _fill(settings));
        if (state.savedAt != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Saved')),
          );
        }
      },
      builder: (context, state) {
        final textTheme = Theme.of(context).textTheme;
        final scheme = Theme.of(context).colorScheme;
        if (state.settings == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('AI model')),
          body: PageGutter(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              children: [
                Text('Provider', style: textTheme.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                SegmentedButton<LlmProvider>(
                  segments: [
                    for (final provider in LlmProvider.values)
                      ButtonSegment(
                        value: provider,
                        label: Text(provider.shortLabel),
                        tooltip: provider.label,
                      ),
                  ],
                  selected: {_provider},
                  onSelectionChanged: (selection) => context
                      .read<AiSettingsCubit>()
                      .selectProvider(selection.first),
                ),
                const SizedBox(height: AppSpacing.xl),
                TextField(
                  controller: _apiKey,
                  obscureText: !_showKey,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'API key',
                    border: const OutlineInputBorder(),
                    helperText: 'Canvas keeps the key in secure storage on '
                        'this device. It sends the key only to the provider.',
                    helperMaxLines: 2,
                    suffixIcon: IconButton(
                      tooltip: _showKey ? 'Hide key' : 'Show key',
                      onPressed: () => setState(() => _showKey = !_showKey),
                      icon: Icon(
                        _showKey ? Icons.visibility_off : Icons.visibility,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _model,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Model',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final model in _provider.suggestedModels)
                      ActionChip(
                        label: Text(model),
                        onPressed: () => setState(() => _model.text = model),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _baseUrl,
                  autocorrect: false,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: 'Base URL (optional)',
                    hintText: _provider.defaultBaseUrl,
                    border: const OutlineInputBorder(),
                    helperText: switch (_provider) {
                      LlmProvider.openai =>
                        'Any endpoint that is compatible with the OpenAI '
                            'Chat Completions API works.',
                      LlmProvider.anthropic =>
                        'Leave empty to use the Claude API.',
                      LlmProvider.gemini =>
                        'Leave empty to use the Gemini API. Get a key in '
                            'Google AI Studio.',
                    },
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: state.saving ? null : _save,
                  child: const Text('Save'),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'The agent sends your request, a summary of your mini apps '
                  'and the data that it reads to the provider.',
                  style: textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
