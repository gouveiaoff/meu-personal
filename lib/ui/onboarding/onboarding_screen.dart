import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/day_plan.dart';
import '../../domain/profile.dart';
import '../theme.dart';
import '../widgets/cards.dart';

const foodOptions = <String, String>{
  'peixe': 'Peixe',
  'frutos_do_mar': 'Frutos do mar',
  'carne_vermelha': 'Carne vermelha',
  'porco': 'Carne de porco',
  'ovo': 'Ovo',
  'lactose': 'Leite e derivados',
  'gluten': 'Glúten',
  'amendoim': 'Amendoim',
};

const _weekdayShort = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

const _presetDays = <int, Set<int>>{
  3: {1, 3, 5},
  4: {1, 2, 4, 5},
  5: {1, 2, 3, 4, 5},
  6: {1, 2, 3, 4, 5, 6},
};

/// Questionário, um passo por tela. Também abre em Ajustes com [initial].
class OnboardingScreen extends StatefulWidget {
  final Profile? initial;
  const OnboardingScreen({super.key, this.initial});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _steps = 9;
  int _step = 0;
  bool _saving = false;

  final _name = TextEditingController();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  Sex _sex = Sex.masculino;
  Experience _experience = Experience.iniciante;
  Set<int> _days = {1, 2, 3, 4, 5};
  int _minutes = 60;
  final List<Muscle> _focuses = [];
  bool _focusLimitHit = false;
  int _gym = 6 * 60;
  int _work = 9 * 60;
  int _meals = 5;
  final Set<String> _foods = {};
  bool _budget = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    if (p != null) {
      _name.text = p.name;
      _age.text = '${p.age}';
      _height.text = '${p.heightCm}';
      _weight.text = _fmtKg(p.weightKg);
      _sex = p.sex;
      _experience = p.experience;
      _days = {...p.trainingWeekdays};
      _minutes = p.sessionMinutes;
      _focuses.addAll(p.focuses);
      _gym = p.gymMinute;
      _work = p.workMinute;
      _meals = p.mealsPerDay;
      _foods.addAll(p.excludedFoods);
      _budget = p.budget;
    }
    for (final c in [_name, _age, _height, _weight]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _age, _height, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _fmtKg(double kg) => (kg == kg.roundToDouble() ? kg.toInt().toString() : kg.toString()).replaceAll('.', ',');

  int? get _ageValue {
    final v = int.tryParse(_age.text.trim());
    return v != null && v >= 14 && v <= 90 ? v : null;
  }

  int? get _heightValue {
    final v = int.tryParse(_height.text.trim());
    return v != null && v >= 120 && v <= 230 ? v : null;
  }

  double? get _weightValue {
    final v = double.tryParse(_weight.text.trim().replaceAll(',', '.'));
    return v != null && v >= 30 && v <= 250 ? v : null;
  }

  String? get _scheduleError => validateSchedule(gymMinute: _gym, sessionMinutes: _minutes, workMinute: _work);

  bool get _canContinue => switch (_step) {
        0 => _name.text.trim().isNotEmpty,
        1 => _ageValue != null && _heightValue != null && _weightValue != null,
        3 => _days.length >= 3 && _days.length <= 6,
        5 => _focuses.isNotEmpty,
        6 => _scheduleError == null,
        _ => true,
      };

  void _go(int delta) {
    FocusScope.of(context).unfocus();
    setState(() => _step = (_step + delta).clamp(0, _steps - 1));
  }

  Profile _build(DateTime today) => Profile(
        name: _name.text.trim(),
        age: _ageValue!,
        sex: _sex,
        heightCm: _heightValue!,
        weightKg: _weightValue!,
        experience: _experience,
        trainingWeekdays: {..._days},
        sessionMinutes: _minutes,
        focuses: [..._focuses],
        gymMinute: _gym,
        workMinute: _work,
        mealsPerDay: _meals,
        excludedFoods: [for (final k in foodOptions.keys) if (_foods.contains(k)) k],
        budget: _budget,
        startDate: widget.initial?.startDate ?? today,
      );

  Future<void> _finish() async {
    final state = context.read<AppState>();
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    await state.saveProfile(_build(state.todayDate));
    if (!mounted) return;
    setState(() => _saving = false);
    if (widget.initial != null && nav.canPop()) nav.pop();
  }

  void _toggleFocus(Muscle m) {
    setState(() {
      if (_focuses.contains(m)) {
        _focuses.remove(m);
        _focusLimitHit = false;
      } else if (_focuses.length >= 3) {
        _focusLimitHit = true;
      } else {
        _focuses.add(m);
        _focusLimitHit = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final last = _step == _steps - 1;
    return Scaffold(
      key: const Key('onboarding'),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, Gaps.side, 0),
              child: Row(
                children: [
                  SizedBox(
                    width: Gaps.minTouch + 4,
                    child: _step > 0 || widget.initial != null
                        ? IconButton(
                            tooltip: 'Voltar',
                            icon: const Icon(Icons.arrow_back),
                            onPressed: _step > 0 ? () => _go(-1) : () => Navigator.of(context).maybePop(),
                          )
                        : null,
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (_step + 1) / _steps,
                        minHeight: 6,
                        backgroundColor: AppColors.card2,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('${_step + 1}/$_steps', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Gaps.side, 24, Gaps.side, 24),
                children: _stepBody(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 16),
              child: last
                  ? PrimaryButton('Montar meu plano', onPressed: _saving ? null : _finish)
                  : PrimaryButton('Continuar', onPressed: _canContinue ? () => _go(1) : null),
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(String eyebrow, String title, [String? subtitle]) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(eyebrow),
          const SizedBox(height: 8),
          Text(title, style: display(28)),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle, style: const TextStyle(color: AppColors.muted2, fontSize: 15, height: 1.45)),
          ],
          const SizedBox(height: 24),
        ],
      );

  String get _firstName {
    final n = _name.text.trim();
    return n.isEmpty ? '' : n.split(' ').first;
  }

  List<Widget> _stepBody() {
    switch (_step) {
      case 0:
        return [
          _title('Meu Personal', 'Oi! Eu sou o seu personal.', 'Vou montar seu treino, seu dia e te acompanhar. Como você se chama?'),
          TextField(
            key: const Key('name'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Seu nome'),
          ),
        ];
      case 1:
        return [
          _title('Sobre você', 'Prazer, $_firstName!', 'Isso ajuda a calcular sua comida e acompanhar sua evolução.'),
          Row(children: [
            Expanded(child: AppChip(label: 'Masculino', selected: _sex == Sex.masculino, onTap: () => setState(() => _sex = Sex.masculino))),
            const SizedBox(width: 12),
            Expanded(child: AppChip(label: 'Feminino', selected: _sex == Sex.feminino, onTap: () => setState(() => _sex = Sex.feminino))),
          ]),
          const SizedBox(height: 16),
          _numberField('age', _age, 'Idade', 'anos'),
          const SizedBox(height: 12),
          _numberField('height', _height, 'Altura', 'cm'),
          const SizedBox(height: 12),
          _numberField('weight', _weight, 'Peso', 'kg', decimal: true),
        ];
      case 2:
        return [
          _title('Experiência', 'Há quanto tempo você treina?'),
          for (final (e, t, s) in [
            (Experience.iniciante, 'Iniciante', 'Nunca treinei ou treinei menos de 6 meses'),
            (Experience.intermediario, 'Intermediário', 'Treino há 6 meses a 2 anos'),
            (Experience.avancado, 'Avançado', 'Treino há mais de 2 anos, com constância'),
          ]) ...[
            _optionCard(t, s, _experience == e, () => setState(() => _experience = e)),
            const SizedBox(height: 12),
          ],
        ];
      case 3:
        return [
          _title('Dias de treino', 'Quais dias você vai à academia?', 'Escolha de 3 a 6 dias. Se faltar um dia, o treino passa para o próximo.'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final n in _presetDays.keys)
              AppChip(
                label: '$n dias',
                selected: _days.length == n && _days.containsAll(_presetDays[n]!),
                onTap: () => setState(() => _days = {..._presetDays[n]!}),
              ),
          ]),
          const SizedBox(height: 20),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var d = 1; d <= 7; d++)
              AppChip(
                label: _weekdayShort[d - 1],
                selected: _days.contains(d),
                onTap: () => setState(() => _days.contains(d) ? _days.remove(d) : _days.add(d)),
              ),
          ]),
          const SizedBox(height: 16),
          Text(
            _days.length < 3
                ? 'Escolha pelo menos 3 dias.'
                : _days.length > 6
                    ? 'Deixe pelo menos 1 dia de descanso.'
                    : '${_days.length} dias por semana',
            style: TextStyle(color: _days.length >= 3 && _days.length <= 6 ? AppColors.muted2 : AppColors.errorTitle),
          ),
        ];
      case 4:
        return [
          _title('Tempo', 'Quanto tempo por treino?', 'Contando descanso entre as séries. O treino é montado para caber nesse tempo.'),
          for (final m in [45, 60, 90]) ...[
            _optionCard('$m min', m == 45 ? 'Curto e intenso' : m == 60 ? 'O mais comum' : 'Mais exercícios por dia', _minutes == m,
                () => setState(() => _minutes = m)),
            const SizedBox(height: 12),
          ],
        ];
      case 5:
        return [
          _title('Seus focos', 'Qual é o seu foco, $_firstName?',
              'Escolha até 3. Você continua treinando o corpo todo, mas esses ganham mais exercícios e mais dias.'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in Muscle.values)
              AppChip(label: m.label, selected: _focuses.contains(m), onTap: () => _toggleFocus(m)),
          ]),
          const SizedBox(height: 16),
          Text('${_focuses.length} de 3 escolhidos', style: const TextStyle(color: AppColors.muted2)),
          if (_focusLimitHit) ...[
            const SizedBox(height: 8),
            const Text('Máximo de 3 focos', style: TextStyle(color: AppColors.errorTitle, fontWeight: FontWeight.w600)),
          ],
          if (_focuses.contains(Muscle.abdomen)) ...[
            const SizedBox(height: 16),
            const AppCard(
              color: AppColors.card2,
              child: Text(
                'Para trincar, a gordura da barriga precisa baixar. Isso acontece na fase de definição (meses 10–12). '
                'Até lá, o app constrói o músculo.',
                style: TextStyle(color: AppColors.muted2, height: 1.45),
              ),
            ),
          ],
        ];
      case 6:
        final err = _scheduleError;
        final wake = (_gym - 45 + 1440) % 1440;
        final sleep = (wake - 480 + 1440) % 1440;
        return [
          _title('Horários', 'Quando você treina?', 'Com o horário da academia eu monto seu dia: quando acordar, comer e dormir.'),
          _TimeStepper(label: 'Academia', minute: _gym, keyPrefix: 'gym', onChanged: (v) => setState(() => _gym = v)),
          const SizedBox(height: 12),
          _TimeStepper(label: 'Início do trabalho', minute: _work, keyPrefix: 'work', onChanged: (v) => setState(() => _work = v)),
          const SizedBox(height: 16),
          if (err != null)
            AppCard(
              color: AppColors.errorBg,
              child: Text(err, style: const TextStyle(color: AppColors.errorTitle, height: 1.45)),
            )
          else
            AppCard(
              child: Text(
                'Você vai acordar às ${formatMinute(wake)} e dormir às ${formatMinute(sleep)} para ter 8 horas de sono.',
                style: const TextStyle(color: AppColors.muted2, height: 1.45),
              ),
            ),
        ];
      case 7:
        return [
          _title('Comida', 'Como você come?', 'O cardápio sai daqui. Depois você ajusta em Dieta → Meus alimentos.'),
          const Text('Refeições por dia', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final n in [4, 5, 6]) AppChip(label: '$n', selected: _meals == n, onTap: () => setState(() => _meals = n)),
          ]),
          const SizedBox(height: 20),
          const Text('Alimentos que você não come', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in foodOptions.entries)
              AppChip(
                label: e.value,
                selected: _foods.contains(e.key),
                onTap: () => setState(() => _foods.contains(e.key) ? _foods.remove(e.key) : _foods.add(e.key)),
              ),
          ]),
          const SizedBox(height: 20),
          const Text('Orçamento', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            AppChip(label: 'Normal', selected: !_budget, onTap: () => setState(() => _budget = false)),
            AppChip(label: 'Econômico', selected: _budget, onTap: () => setState(() => _budget = true)),
          ]),
        ];
      default:
        final days = [for (var d = 1; d <= 7; d++) if (_days.contains(d)) _weekdayShort[d - 1]].join(', ');
        return [
          _title('Resumo', 'Tudo certo, $_firstName?', 'Você pode mudar tudo isso depois em Ajustes.'),
          AppCard(
            child: Column(children: [
              _row('Corpo', '${_ageValue ?? '-'} anos · ${_heightValue ?? '-'} cm · ${_weightValue == null ? '-' : _fmtKg(_weightValue!)} kg'),
              _row('Experiência', switch (_experience) {
                Experience.iniciante => 'Iniciante',
                Experience.intermediario => 'Intermediário',
                Experience.avancado => 'Avançado',
              }),
              _row('Dias', days),
              _row('Treino', '$_minutes min'),
              _row('Focos', _focuses.map((m) => m.label).join(', ')),
              _row('Academia', formatMinute(_gym)),
              _row('Trabalho', formatMinute(_work)),
              _row('Refeições', '$_meals por dia', last: true),
            ]),
          ),
        ];
    }
  }

  Widget _row(String k, String v, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.line))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 110, child: Text(k, style: const TextStyle(color: AppColors.muted))),
          Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );

  Widget _numberField(String key, TextEditingController c, String label, String suffix, {bool decimal = false}) => TextField(
        key: Key(key),
        controller: c,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(decimal ? r'[0-9.,]' : r'[0-9]'))],
        decoration: InputDecoration(labelText: label, suffixText: suffix),
      );

  Widget _optionCard(String title, String subtitle, bool selected, VoidCallback onTap) => AppCard(
        onTap: onTap,
        color: selected ? AppColors.card2 : AppColors.card,
        border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: 2),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: display(18)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 14)),
            ]),
          ),
          Icon(selected ? Icons.check_circle : Icons.circle_outlined, color: selected ? AppColors.accent : AppColors.line),
        ]),
      );
}

/// Horário com − e + de 15 em 15 min; tocar no número abre o relógio.
class _TimeStepper extends StatelessWidget {
  final String label;
  final int minute;
  final String keyPrefix;
  final ValueChanged<int> onChanged;
  const _TimeStepper({required this.label, required this.minute, required this.keyPrefix, required this.onChanged});

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(children: [
          const SizedBox(width: 4),
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted2, fontWeight: FontWeight.w600))),
          IconButton(
            key: Key('$keyPrefix-minus'),
            tooltip: 'Menos 15 min',
            icon: const Icon(Icons.remove),
            onPressed: () => onChanged((minute - 15 + 1440) % 1440),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () async {
              final t = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
                builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: child!),
              );
              if (t != null) onChanged(t.hour * 60 + t.minute);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text(formatMinute(minute), style: display(24)),
            ),
          ),
          IconButton(
            key: Key('$keyPrefix-plus'),
            tooltip: 'Mais 15 min',
            icon: const Icon(Icons.add),
            onPressed: () => onChanged((minute + 15) % 1440),
          ),
        ]),
      );
}
