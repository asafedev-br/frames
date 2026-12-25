/// Tema Quadrinhos: o app é uma página de gibi. Quadros de tamanhos diferentes
/// com calhas, legendas de narrador, balões que são botões, onomatopeias só em
/// acontecimento, menu de lombadas na estante (no telefone, marcadores de
/// página) e a capa que abre pela lombada. Ver `../COMO.md`.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../acervo/acervo.dart';
import '../../apoio.dart';
import '../../atualizacao.dart';
import '../../aparencia.dart';
import '../../aparencia/painel.dart' show EsbocoDoTema;
import '../../biblioteca/icones_novos.dart';
import '../../tema.dart';
import '../comum.dart';
import '../controle.dart';
import '../estilo.dart';
import '../perfil.dart';
import '../textos.dart';
import 'cores_quadrinhos.dart';

part 'ajustes.dart';
part 'capa.dart';
part 'casca.dart';
part 'ficha.dart';
part 'movimento.dart';
part 'pecas.dart';
part 'telas.dart';
part 'tinta.dart';

class EstiloQuadrinhos extends EstiloDoApp {
  const EstiloQuadrinhos();

  @override
  bool get ajustesEmTela => true;

  @override
  Widget casca(BuildContext context, Controle c, Size tela) => _Casca(c, tela);

  @override
  Widget inicio(BuildContext context, Controle c) => _Inicio(c);

  @override
  Widget biblioteca(BuildContext context, Controle c) => _Biblioteca(c);

  @override
  Widget serie(BuildContext context, Controle c, String nome) =>
      _Serie(c, nome);

  @override
  Widget ajustes(BuildContext context, Controle c) => _Ajustes(c);

  @override
  Widget vazio(BuildContext context, Controle c) => _Vazio(c);

  @override
  Future<void> folha(BuildContext context, String titulo, List<Acao> acoes) =>
      _folhaGibi(context, titulo, acoes);
}
