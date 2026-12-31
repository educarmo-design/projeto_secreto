import 'package:flutter/material.dart';

import '../../../../core/i18n/i18n_manager.dart';
import '../../data/models/descoberta_model.dart';
import '../../data/repositories/descobertas_repository.dart';

/// "Sua descoberta mais recente" (Parte 8.5): título, corpo, contexto e
/// procedência, com a data. Sem descoberta, não ocupa espaço e não anuncia o
/// silêncio (R13); com erro, avisa e deixa tentar de novo (regra 23).
class DescobertaCard extends StatefulWidget {
  const DescobertaCard({super.key, this.carregar});

  /// Injetável em teste; por padrão, o repositório real.
  final Future<Descoberta?> Function()? carregar;

  @override
  State<DescobertaCard> createState() => _DescobertaCardState();
}

class _DescobertaCardState extends State<DescobertaCard> {
  Descoberta? _descoberta;
  bool _falhou = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final carregar = widget.carregar ?? DescobertasRepository().carregarMaisRecente;
      final descoberta = await carregar();
      // valida as camadas antes de desenhar
      descoberta?.camadas(i18n.currentLanguage);
      if (!mounted) return;
      setState(() {
        _descoberta = descoberta;
        _falhou = false;
      });
    } catch (erro) {
      debugPrint('[DescobertaCard] falha ao carregar: $erro');
      if (mounted) setState(() => _falhou = true);
    }
  }

  String _data(DateTime d) {
    final dia = d.day.toString().padLeft(2, '0');
    final mes = d.month.toString().padLeft(2, '0');
    return i18n.currentLanguage == 'en' ? '$mes/$dia/${d.year}' : '$dia/$mes/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    if (_falhou) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.error_outline),
          title: Text(i18n.tr('descoberta.erro')),
          trailing: TextButton(
            onPressed: _carregar,
            child: Text(i18n.tr('descoberta.tentar_novamente')),
          ),
        ),
      );
    }

    final descoberta = _descoberta;
    if (descoberta == null) return const SizedBox.shrink();
    final camadas = descoberta.camadas(i18n.currentLanguage);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              i18n.tr('descoberta.rotulo', params: {'data': _data(descoberta.publicadoEm)}),
              style: tema.labelSmall,
            ),
            const SizedBox(height: 8),
            Text(camadas.titulo, style: tema.titleMedium),
            const SizedBox(height: 8),
            Text(camadas.corpo, style: tema.bodyMedium),
            const SizedBox(height: 8),
            Text(camadas.contexto, style: tema.bodySmall),
            if (camadas.procedencia != null) ...[
              const SizedBox(height: 8),
              Text(
                camadas.procedencia!,
                style: tema.bodySmall?.copyWith(fontStyle: FontStyle.italic),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
