/// 'ml' ou 'g', decidido só pelos dados do catálogo (regra 16).
String unidadeDeMedida({String? unidadeMedidaPadrao, String? categoriaConsumo}) {
  if (unidadeMedidaPadrao == 'ml') return 'ml';
  if (categoriaConsumo == 'liquido_frio' || categoriaConsumo == 'liquido_quente') return 'ml';
  return 'g';
}
