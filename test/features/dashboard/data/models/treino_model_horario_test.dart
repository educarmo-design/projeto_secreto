import 'package:atleta_gamificacao/features/dashboard/data/models/treino_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Trava a convenção atual: o banco guarda a hora LOCAL do treino rotulada
/// como UTC, e o histórico exibe os componentes sem converter. Se alguém
/// passar a converter um lado só, o horário da tela anda 3 horas.
void main() {
  test('o histórico mostra a hora de parede gravada, sem conversão de fuso', () {
    final treino = TreinoModel.fromJson(const {
      'id': '1',
      'tipo_atividade_codigo': 'RUNNING',
      'inicio_atividade': '2026-12-30T07:10:00+00:00',
      'fim_atividade': '2026-12-30T08:00:00+00:00',
    });

    expect(treino.inicioAtividade.hour, 7);
    expect(treino.inicioAtividade.minute, 10);
    expect(treino.duracao, const Duration(minutes: 50));
  });
}
