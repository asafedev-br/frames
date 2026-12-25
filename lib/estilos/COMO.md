# Como plugar um tema

Tema é um estilo completo: casca (navegação), telas, folhas e transições.
Claro/escuro e cor de destaque são escolhas separadas e valem em qualquer tema.
O leitor não faz parte do tema.

## Peças

| Arquivo | Papel |
|---|---|
| `controle.dart` | `Controle`: dados, navegação e funções que todo tema recebe. |
| `estilo.dart` | `EstiloDoApp`: o que cada tema implementa, e o registro `estiloDe`. |
| `comum.dart` | Grade, fileira (com roda do mouse), pilha de telas, avisos, menu. |
| `perfil.dart` | Avatar e a janelinha de perfil. Use em todo tema. |
| `textos.dart` | Textos novos, juntos para a tradução. |
| `frames/`, `ios/`, `pixel/`, `quadrinhos/` | Um tema por pasta. |

## O tema Quadrinhos

`EstiloQuadrinhos` (em `quadrinhos/quadrinhos.dart`) é um tema completo, com
casca e telas próprias: estante de lombadas no computador, marcadores no
telefone e páginas montadas em quadros. Serve de exemplo para um tema com
desenho muito diferente.

| Arquivo | Papel |
|---|---|
| `casca.dart` | Lombadas, marcadores e o papel do fundo. |
| `telas.dart`, `ficha.dart` | Início, biblioteca, série e a ficha da edição. |
| `ajustes.dart` | Configurações em tela (`ajustesEmTela`). |
| `cores_quadrinhos.dart` | As tintas (`Gibi`) e o `ThemeData`, chamado em `Aparencia.temaDe`. |
| `capa.dart`, `pecas.dart` | Capas e peças desenhadas. |
| `movimento.dart`, `tinta.dart` | Transições e efeitos de tinta. |

## Regras da casca

- Leia tudo do `Controle`; não guarde cópia de dados. A tela é redesenhada
  quando eles mudam.
- `c.secao` pode ser `estante` ou `recentes`, vindos de outro tema: trate como
  biblioteca se o seu não os tiver.
- Sem biblioteca (`c.acervo.bibliotecas` vazia) mostre `vazio`, mas deixe
  Configurações alcançável. Com biblioteca e sem obras, avise (ver `semNada`).
- A série aberta é `c.serie`. Com `Pilha` ela entra por cima da aba, com o
  gesto de voltar. Voltar do sistema e Esc já são tratados fora.
- Mostre o perfil (`PerfilFlutuante`), a troca de biblioteca, a busca
  (`c.busca`, `c.focoDaBusca`, `c.buscar`), os filtros, a ordem e marcar lida
  (`c.acoesDaEdicao`, `c.acoesDaSerie`).

## Um tema novo

Acrescente o valor em `Jeito` (`lib/aparencia.dart`), o caso em `estiloDe`, o
caso em `Aparencia.temaDe` e a miniatura em `EsbocoDoTema`
(`lib/aparencia/painel.dart`). O analisador aponta os quatro.
