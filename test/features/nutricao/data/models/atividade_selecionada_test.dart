import 'package:flutter_test/flutter_test.dart';

import 'package:atleta_gamificacao/features/nutricao/data/models/anamnese_models.dart';

/// Causa raiz do `duplicate key ... "anamneses_atividades_dias_pkey"`: a PK é
/// (anamnese_id, atividade_id, dia_semana), mas a igualdade por valor de
/// [AtividadeSelecionada] inclui minutos/intensidade — então duas linhas da
/// mesma atividade+dia com minutos diferentes eram "diferentes" para o app e
/// "iguais" para o banco.
void main() {
  AtividadeSelecionada ativ({int id = 30, int dia = 1, int minutos = 30, String intensidade = 'moderada'}) =>
      AtividadeSelecionada(
        atividadeId: id,
        nomeExibicao: 'Atividade $id',
        minutos: minutos,
        diaSemana: dia,
        intensidade: intensidade,
      );

  test('reproduz o bug: mesma atividade+dia com minutos diferentes são != por valor, mas têm a MESMA chave', () {
    final manual = ativ(minutos: 30);
    final smartwatch = ativ(minutos: 45);
    expect(manual == smartwatch, isFalse); // por isso o antigo `contains` deixava passar
    expect(manual.chave, smartwatch.chave); // e o banco rejeita
  });

  group('incorporarAtividade', () {
    test('chave nova: adiciona e devolve false', () {
      final lista = [ativ()];
      expect(incorporarAtividade(lista, ativ(dia: 2)), isFalse);
      expect(lista, hasLength(2));
    });

    test('mesma atividade+dia com minutos/intensidade diferentes: SUBSTITUI, nunca duplica', () {
      final lista = [ativ(minutos: 30, intensidade: 'moderada'), ativ(id: 31)];
      final substituiu = incorporarAtividade(lista, ativ(minutos: 45, intensidade: 'alta'));

      expect(substituiu, isTrue);
      expect(lista, hasLength(2));
      expect(lista.first.minutos, 45);
      expect(lista.first.intensidade, 'alta');
      expect(chavesDuplicadasDeAtividades(lista), isEmpty);
    });

    test('importar duas vezes a mesma revisão não acumula linhas', () {
      final lista = <AtividadeSelecionada>[];
      for (var vez = 0; vez < 2; vez++) {
        for (final a in [ativ(dia: 1), ativ(dia: 3), ativ(id: 31, dia: 1)]) {
          incorporarAtividade(lista, a);
        }
      }
      expect(lista, hasLength(3));
      expect(chavesDuplicadasDeAtividades(lista), isEmpty);
    });

    test('várias atividades no mesmo dia e a mesma atividade em dias diferentes são válidas', () {
      final lista = <AtividadeSelecionada>[];
      incorporarAtividade(lista, ativ(id: 30, dia: 1));
      incorporarAtividade(lista, ativ(id: 31, dia: 1));
      incorporarAtividade(lista, ativ(id: 30, dia: 2));
      expect(lista, hasLength(3));
    });
  });

  group('chavesDuplicadasDeAtividades', () {
    test('lista as chaves repetidas (uma vez cada)', () {
      final duplicadas = chavesDuplicadasDeAtividades([
        ativ(minutos: 30),
        ativ(minutos: 45),
        ativ(minutos: 60),
        ativ(id: 31),
      ]);
      expect(duplicadas, [(30, 1)]);
    });

    test('lista vazia ou sem repetição: sem duplicidade', () {
      expect(chavesDuplicadasDeAtividades(const []), isEmpty);
      expect(chavesDuplicadasDeAtividades([ativ(), ativ(dia: 2)]), isEmpty);
    });
  });
}
