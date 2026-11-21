import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/gemini_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/pet_labels.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/pet.dart';
import '../../../data/models/pet_recommendation.dart';
import '../../../data/services/pet_recommendation_service.dart';
import '../../widgets/common.dart';

/// Búsqueda de mascotas describiendo con palabras lo que se busca.
class AiSearchScreen extends StatefulWidget {
  const AiSearchScreen({super.key});

  @override
  State<AiSearchScreen> createState() => _AiSearchScreenState();
}

class _AiSearchScreenState extends State<AiSearchScreen> {
  static const _examples = [
    'Un perro tranquilo para un departamento pequeño',
    'Gato cariñoso que se lleve bien con niños',
    'Cachorro juguetón para salir a correr',
    'Una mascota adulta y de bajo mantenimiento',
  ];

  late final _service = PetRecommendationService();
  final _queryCtrl = TextEditingController();

  bool _loading = false;
  String? _error;
  PetSearchResult? _result;
  String _lastQuery = '';

  @override
  void dispose() {
    _queryCtrl.dispose();
    _service.dispose();
    super.dispose();
  }

  Future<void> _search([String? query]) async {
    final text = (query ?? _queryCtrl.text).trim();
    if (text.isEmpty) {
      setState(() => _error = 'Escribe qué tipo de mascota buscas');
      return;
    }

    if (query != null) _queryCtrl.text = text;
    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
      _result = null;
      _lastQuery = text;
    });

    try {
      final result = await _service.search(text);
      if (!mounted) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo completar la búsqueda: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.c.surface,
      appBar: AppBar(
        title: const Text('Buscar con IA'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Búsqueda con filtros',
            onPressed: () => context.go('/pets'),
          ),
        ],
      ),
      body: R.constrain(
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [
            _searchCard(),
            if (!GeminiConfig.isConfigured) ...[
              const SizedBox(height: 12),
              const _Notice(
                icon: Icons.info_outline,
                text: PetRecommendationService.noAiNotice,
              ),
            ],
            const SizedBox(height: 20),
            ..._results(),
          ],
        ),
      ),
    );
  }

  Widget _searchCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.c.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: context.c.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.auto_awesome,
                    color: context.c.primary, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Describe a tu futura mascota',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Cuenta cómo es tu casa, tu rutina y qué compañía buscas. '
            'Se revisan las mascotas disponibles y se explican las que encajan.',
            style: TextStyle(color: context.c.textSub, fontSize: 13),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _queryCtrl,
            minLines: 3,
            maxLines: 5,
            maxLength: 500,
            textInputAction: TextInputAction.newline,
            decoration: const InputDecoration(
              hintText: 'Ej: vivo solo en un departamento y busco un perro '
                  'pequeño y tranquilo que no necesite mucho ejercicio',
              alignLabelWithHint: true,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(_error!,
                style: TextStyle(color: context.c.danger, fontSize: 13)),
            const SizedBox(height: 8),
          ],
          ElevatedButton.icon(
            onPressed: _loading ? null : () => _search(),
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.search),
            label: Text(_loading ? 'Buscando...' : 'Buscar mascotas'),
          ),
          const SizedBox(height: 14),
          Text('Ideas para empezar',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.c.textSub)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final example in _examples)
                _ExampleChip(
                  label: example,
                  onTap: _loading ? null : () => _search(example),
                ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _results() {
    if (_loading) {
      return [
        const SizedBox(height: 40),
        Center(child: CircularProgressIndicator(color: context.c.primary)),
        const SizedBox(height: 12),
        Center(
          child: Text('Revisando las mascotas disponibles...',
              style: TextStyle(color: context.c.textSub, fontSize: 13)),
        ),
      ];
    }

    final result = _result;
    if (result == null) return const [];

    return [
      if (result.notice != null) ...[
        _Notice(icon: Icons.warning_amber_rounded, text: result.notice!),
        const SizedBox(height: 12),
      ],
      if (result.summary.isNotEmpty) ...[
        _SummaryCard(summary: result.summary, usedAi: result.usedAi),
        const SizedBox(height: 16),
      ],
      if (result.isEmpty)
        _EmptyResults(query: _lastQuery, onFilters: () => context.go('/pets'))
      else
        for (final recommendation in result.recommendations) ...[
          _RecommendationCard(
            recommendation: recommendation,
            onTap: () => context.push('/pets/detail', extra: recommendation.pet),
          ),
          const SizedBox(height: 10),
        ],
    ];
  }
}

// Tarjeta de cada sugerencia

class _RecommendationCard extends StatelessWidget {
  final PetRecommendation recommendation;
  final VoidCallback onTap;

  const _RecommendationCard({
    required this.recommendation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pet = recommendation.pet;

    return Material(
      color: context.c.bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.c.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 88,
                  height: 88,
                  child: pet.imageUrl != null && pet.imageUrl!.isNotEmpty
                      ? RemoteImage(url: pet.imageUrl, width: 88, height: 88)
                      : _placeholder(context, pet),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            pet.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                        ),
                        _ScoreBadge(score: recommendation.score),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        PetRecommendationService.speciesLabel(pet.species),
                        pet.ageLabel,
                        if (pet.gender != null)
                          PetRecommendationService.genderLabel(pet.gender),
                        if (pet.breed != null && pet.breed!.isNotEmpty)
                          pet.breed!,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: context.c.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      recommendation.reason,
                      style: const TextStyle(fontSize: 13, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder(BuildContext context, Pet pet) => Container(
        color: context.c.surface,
        alignment: Alignment.center,
        child: Icon(PetLabels.speciesIcon(pet.species),
            size: 30, color: context.c.textSub),
      );
}

class _ScoreBadge extends StatelessWidget {
  final int score;
  const _ScoreBadge({required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 70
        ? context.c.ink
        : score >= 40
            ? context.c.primary
            : context.c.textSub;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$score% afín',
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

// Resumen, avisos y vacío

class _SummaryCard extends StatelessWidget {
  final String summary;
  final bool usedAi;

  const _SummaryCard({required this.summary, required this.usedAi});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.c.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.c.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(usedAi ? Icons.auto_awesome : Icons.search,
              color: context.c.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(summary,
                style: const TextStyle(fontSize: 13, height: 1.35)),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Notice({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.c.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: context.c.textSub),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    color: context.c.textSub, fontSize: 12, height: 1.35)),
          ),
        ],
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  final String query;
  final VoidCallback onFilters;

  const _EmptyResults({required this.query, required this.onFilters});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 56, color: context.c.textSub),
          const SizedBox(height: 12),
          const Text('Sin coincidencias',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            'Ninguna mascota disponible encaja con "$query". '
            'Prueba con una descripción más amplia.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.c.textSub, fontSize: 13),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: onFilters,
            icon: const Icon(Icons.tune),
            label: const Text('Ver todas con filtros'),
          ),
        ],
      ),
    );
  }
}

class _ExampleChip extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _ExampleChip({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.c.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}
