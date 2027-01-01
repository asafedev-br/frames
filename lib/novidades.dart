/// A telinha de novidades: aparece uma vez depois de cada atualização.
///
/// A cada versão nova, troque [_itens]. Vem dentro do app, sem rede.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'atualizacao.dart' show versao;
import 'estilos/textos.dart';

const _chave = 'novidades_vistas';

/// Quem já usava o app tem ao menos uma destas guardada.
const _jaUsava = ['bibliotecas', 'pastas', 'atualizar_sozinho', 'visual'];

List<(String, String)> get _itens => [
  (tr('Três temas novos'), tr('Banca, Cinema e Prancheta, em Configurações.')),
  (
    tr('Leitura mais confortável'),
    tr(
      'Segure o dedo para usar a lupa. Há quadro a quadro, corte de margens, '
      'cor da página e virada automática.',
    ),
  ),
  (
    tr('Organize sem mexer nos arquivos'),
    tr('Coleções, séries juntas, cópias repetidas e edições que faltam.'),
  ),
  (tr('Seu histórico'), tr('Favoritas, calendário de leitura e conquistas.')),
  (
    tr('Mais rápido'),
    tr('As capas carregam antes e a virada de página engasga menos.'),
  ),
];

/// Mostra as novidades se a versão mudou desde a última abertura. Na primeira
/// instalação não há o que comparar: só anota a versão.
Future<void> mostrarNovidades(BuildContext context) async {
  final guardado = await SharedPreferences.getInstance();
  if (guardado.getString(_chave) == versao) return;
  if (!_jaUsava.any(guardado.containsKey)) {
    await guardado.setString(_chave, versao);
    return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) {
      final letras = Theme.of(context).textTheme;
      return AlertDialog(
        title: Text(tr('Novidades da versão {0}', [versao])),
        scrollable: true,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (titulo, texto) in _itens)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: letras.titleSmall),
                      const SizedBox(height: 2),
                      Text(texto, style: letras.bodyMedium),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Entendi')),
          ),
        ],
      );
    },
  );
  // Só conta como vista depois de fechada.
  await guardado.setString(_chave, versao);
}
