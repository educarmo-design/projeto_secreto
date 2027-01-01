/// Uma descoberta já publicada (`descobertas_publicadas`). O texto vem pronto
/// do banco nos 3 idiomas; o app só escolhe o idioma e exibe (Parte 0, regra 5).
class Descoberta {
  final Map<String, dynamic> textos;
  final DateTime publicadoEm;

  const Descoberta({required this.textos, required this.publicadoEm});

  factory Descoberta.fromRow(Map<String, dynamic> row) => Descoberta(
        textos: Map<String, dynamic>.from(row['texto_renderizado'] as Map),
        publicadoEm: DateTime.parse(row['publicado_em'] as String).toLocal(),
      );

  /// As 4 camadas (Parte 8.5) no idioma pedido; `pt` é a fonte. Falta de
  /// título, corpo ou contexto é erro visível, nunca cartão pela metade.
  CamadasDescoberta camadas(String idioma) {
    final bruto = textos[idioma] ?? textos['pt'];
    if (bruto is! Map ||
        bruto['titulo'] is! String ||
        bruto['corpo'] is! String ||
        bruto['contexto'] is! String) {
      throw const FormatException('descoberta sem as camadas obrigatórias');
    }
    return (
      titulo: bruto['titulo'] as String,
      corpo: bruto['corpo'] as String,
      contexto: bruto['contexto'] as String,
      procedencia: bruto['procedencia'] as String?,
    );
  }
}

typedef CamadasDescoberta = ({String titulo, String corpo, String contexto, String? procedencia});
