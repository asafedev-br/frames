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
| `kit.dart` | Peças sem cara de Banca, Cinema e Prancheta: `Tocavel`, `Fita`, `partesDosAjustes`, `mostrarAcoes`. Comece por ele num tema novo. |
| `cores_novas.dart` | As cores desses três, em claro, escuro e preto. |
| `frames/`, `ios/`, `pixel/`, `quadrinhos/`, `banca/`, `cinema/`, `prancheta/` | Um tema por pasta. |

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

## Banca, Cinema e Prancheta

Cada um em três arquivos: `<tema>.dart` (casca), `pecas.dart` (botões, folha,
capas e a classe `Pecas` que desenha Configurações) e `telas.dart`.

| Tema | Navegação | Biblioteca | Série |
|---|---|---|---|
| Banca | Placas penduradas no toldo | Estantes com etiqueta | Capa, andamento e as edições na estante |
| Cinema | Palavras no alto | Uma película por série | Folha de contato |
| Prancheta | Régua com cursor | Folha de provas | Quadro em três colunas |

## Regras da casca

- Leia tudo do `Controle`; não guarde cópia de dados. A tela é redesenhada
  quando eles mudam.
- `c.secao` pode ser `estante` ou `recentes`, vindos de outro tema: trate como
  biblioteca se o seu não os tiver.
- Sem biblioteca (`c.acervo.bibliotecas` vazia) mostre `vazio`, mas deixe
  Configurações alcançável. Com biblioteca e sem obras, avise (ver `semNada`).
- Ponha `Avisos` na biblioteca: ele traz a pasta sumida e a faixa das coleções.
- A série aberta é `c.serie`. Com `Pilha` ela entra por cima da aba, com o
  gesto de voltar. Voltar do sistema e Esc já são tratados fora.
- Mostre o perfil (`PerfilFlutuante`), a troca de biblioteca, a busca
  (`c.busca`, `c.focoDaBusca`, `c.buscar`), os filtros, a ordem e marcar lida
  (`c.acoesDaEdicao`, `c.acoesDaSerie`).

## Um tema novo

Acrescente o valor em `Jeito` (`lib/aparencia.dart`), o caso em `estiloDe`, o
caso em `Aparencia.temaDe` e a miniatura em `EsbocoDoTema`
(`lib/aparencia/painel.dart`). O analisador aponta os quatro.
