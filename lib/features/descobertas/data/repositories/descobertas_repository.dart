import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/descoberta_model.dart';

/// Motor de Descobertas no cliente: pede a seleção ao servidor (idempotente,
/// com anti-repetição e limite diário lá) e lê a mais recente. Erros sobem
/// para a tela (regra 23), nunca viram "sem descoberta".
class DescobertasRepository {
  DescobertasRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  Future<Descoberta?> carregarMaisRecente() async {
    final client = _client ?? Supabase.instance.client;
    final usuarioId = client.auth.currentUser?.id;
    if (usuarioId == null) return null;

    await client.rpc('motor_selecionar_descoberta');
    final linha = await client
        .from('descobertas_publicadas')
        .select('texto_renderizado, publicado_em')
        .eq('usuario_id', usuarioId)
        .order('publicado_em', ascending: false)
        .limit(1)
        .maybeSingle();
    return linha == null ? null : Descoberta.fromRow(linha);
  }
}
