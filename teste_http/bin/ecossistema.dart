import 'dart:io';
import 'dart:math';

enum Estado {
  procurandoComida,
  fugindo,
  descansando,
  procurandoParceiro,
  acasalando,
}

abstract class Entidade {
  final String simbolo = "-";
  Posicao posicao;
  int energia = 20;
  Estado estado = Estado.descansando;
  int alcanceVisao = 3;
  bool comido = false;

  bool get estaVivo => energia > 0 && !comido;

  Entidade({required this.posicao});

  /// Função main da entidade, que é onde está a lógica para a IA da entidade decidir o que irá fazer
  void acao(Ecossistema eco) {
    _atualizarEstado(eco);
  }

  /// Atualiza o estado da entidade (this)
  void _atualizarEstado(Ecossistema eco) {}

  static const List<List<int>> direcoes = [
    [-1, 0],
    [1, 0],
    [0, -1],
    [0, 1],
  ];

  /// Distância euclidiana entre dois pontos do grid.
  double _distancia(int r1, int c1, int r2, int c2) {
    final dr = r1 - r2;
    final dc = c1 - c2;
    return sqrt((dr * dr + dc * dc).toDouble());
  }

  /// Avalia as 4 direções ortogonais possíveis a partir da posição atual e
  /// retorna a célula vazia que melhor aproxima (ou afasta) a entidade do
  /// [alvo], de acordo com [maximizarDistancia].
  ///
  /// Esse método substitui a antiga lógica de "andar na direção dominante"
  /// (que só olhava para o eixo com maior delta) por uma avaliação real da
  /// distância resultante de cada movimento possível. Isso é usado tanto
  /// para perseguição (lobo) quanto para fuga (coelho), evitando tanto
  /// movimentos aleatórios sem sentido quanto o efeito de "dançar" atrás de
  /// um alvo que está se movendo.
  ({int row, int col})? _melhorDirecao(
    Ecossistema eco,
    ({int row, int col}) alvo, {
    required bool maximizarDistancia,
  }) {
    ({int row, int col})? melhor;
    double melhorDistancia = maximizarDistancia ? -1 : double.infinity;

    for (final d in direcoes) {
      final novoRow = posicao.y + d[0];
      final novoCol = posicao.x + d[1];

      if (eco.isPosicaoInvalida(novoRow, novoCol)) continue;
      if (eco.ecossistema[novoRow][novoCol] != null) continue;

      final distancia = _distancia(novoRow, novoCol, alvo.row, alvo.col);
      final melhorAgora = maximizarDistancia
          ? distancia > melhorDistancia
          : distancia < melhorDistancia;

      if (melhorAgora) {
        melhorDistancia = distancia;
        melhor = (row: novoRow, col: novoCol);
      }
    }

    return melhor;
  }

  /// Move a entidade um passo em direção (ou para longe, se [afastar] for
  /// `true`) de [alvo], escolhendo sempre a melhor célula livre disponível.
  /// Caso não exista nenhuma célula livre que melhore a situação, a
  /// entidade permanece parada nesse turno.
  bool _moverPara(
    Ecossistema eco,
    ({int row, int col}) alvo, {
    required bool afastar,
  }) {
    final destino = _melhorDirecao(eco, alvo, maximizarDistancia: afastar);
    if (destino == null) return false;

    eco.ecossistema[posicao.y][posicao.x] = null;
    posicao.y = destino.row;
    posicao.x = destino.col;
    eco.ecossistema[destino.row][destino.col] = this;
    return true;
  }

  /// Verifica se existe alguma [Entidade] próxima a entidade em si (this).
  /// A função [tipo] descrita por
  /// ```dart
  /// bool Function(Entidade) tipo
  /// ```
  /// é passada como argumento, nela está a condição que é desejada verificar
  bool _estaAdjacenteA(Ecossistema eco, bool Function(Entidade) tipo) {
    for (final d in direcoes) {
      final row = posicao.y + d[0];
      final col = posicao.x + d[1];

      if (eco.isPosicaoInvalida(row, col)) continue;

      final elemento = eco.ecossistema[row][col];
      if (elemento != null && tipo(elemento)) return true;
    }
    return false;
  }

  /// Procura a entidade mais próxima ao ser (this), segundo [tipo].
  ///
  /// A versão anterior buscava em "anéis" quadrados (distância Chebyshev)
  /// crescentes e retornava o primeiro achado. Isso não corresponde à
  /// distância real (euclidiana): um alvo na diagonal pode ser "achado"
  /// num anel menor do que um alvo na mesma linha que na prática está mais
  /// perto. Como consequência, conforme a entidade se movia, o "mais
  /// próximo por anel" podia alternar entre dois candidatos quase
  /// equidistantes de um turno para o outro — fazendo a direção escolhida
  /// oscilar (ida e volta) sem progresso real. Por isso a busca aqui
  /// percorre o grid inteiro (barato: no máximo rows*cols células) e
  /// compara a distância real de cada candidato, garantindo um resultado
  /// estável e verdadeiramente mais próximo.
  ({int row, int col})? _entidadeMaisProxima(
    Ecossistema eco,
    bool Function(Entidade) tipo,
  ) {
    ({int row, int col})? maisProxima;
    double menorDistancia = double.infinity;

    for (int r = 0; r < eco.rows; r++) {
      for (int c = 0; c < eco.cols; c++) {
        if (r == posicao.y && c == posicao.x) continue;

        final elemento = eco.ecossistema[r][c];
        if (elemento == null || !tipo(elemento)) continue;

        final distancia = _distancia(r, c, posicao.y, posicao.x);
        if (distancia < menorDistancia) {
          menorDistancia = distancia;
          maisProxima = (row: r, col: c);
        }
      }
    }

    return maisProxima;
  }

  /// Mantém o mesmo alvo (presa, parceiro, planta) entre turnos enquanto
  /// ele estiver vivo, só escolhendo um novo quando necessário.
  ///
  /// Mesmo com [_entidadeMaisProxima] agora sendo preciso, dois candidatos
  /// podem estar exatamente (ou quase) equidistantes; se recalculássemos
  /// "o mais próximo" a cada turno, a entidade poderia ficar alternando
  /// entre os dois indefinidamente conforme eles se movem. Travar no
  /// mesmo alvo até ele morrer/ser comido/desaparecer resolve isso e, de
  /// quebra, deixa a perseguição mais natural (persegue um indivíduo
  /// específico, não "o mais próximo a cada instante").
  Entidade? _obterOuEscolherAlvo(
    Ecossistema eco,
    Entidade? alvoAtual,
    bool Function(Entidade) tipo,
  ) {
    if (alvoAtual != null && alvoAtual.estaVivo) return alvoAtual;

    final destino = _entidadeMaisProxima(eco, tipo);
    if (destino == null) return null;

    return eco.ecossistema[destino.row][destino.col];
  }
}

class Planta extends Entidade {
  Planta({required super.posicao});

  @override
  String get simbolo => "🌿";
}

class Coelho extends Entidade {
  Coelho({required super.posicao});

  @override
  String get simbolo => "🐇";

  static const int custoAcasalamento = 8;
  static const int ganhoComida = 10;

  /// Quantos turnos, após perder o lobo de vista, o coelho ainda "lembra"
  /// dele e continua se afastando da última posição conhecida.
  static const int _duracaoMemoriaFuga = 4;

  ({int row, int col})? _ultimaPosicaoPredador;
  int _turnosMemoriaFuga = 0;

  Entidade? _comidaAlvo;
  Entidade? _parceiroAlvo;

  @override
  void acao(Ecossistema eco) {
    _atualizarEstado(eco);

    switch (estado) {
      case Estado.fugindo:
        _fugir(eco);
        break;
      case Estado.procurandoComida:
        _procurarComida(eco);
        break;
      case Estado.procurandoParceiro:
        _procurarParceiro(eco);
        break;
      case Estado.acasalando:
        _acasalar(eco);
        break;
      case Estado.descansando:
        break;
    }

    energia -= 1;
  }

  @override
  void _atualizarEstado(Ecossistema eco) {
    final loboProximo = _loboMaisProximo(eco);

    if (loboProximo != null) {
      _ultimaPosicaoPredador = loboProximo;
      _turnosMemoriaFuga = _duracaoMemoriaFuga;
      estado = Estado.fugindo;
      return;
    }

    // Nenhum lobo visível agora, mas a memória recente do perigo ainda
    // está ativa: o coelho continua fugindo da última posição conhecida.
    if (_turnosMemoriaFuga > 0) {
      _turnosMemoriaFuga--;
      estado = Estado.fugindo;
      return;
    }

    if (energia < 15) {
      estado = Estado.procurandoComida;
      return;
    }

    if (estado == Estado.acasalando) return;

    if (energia > 25) {
      estado = Estado.procurandoParceiro;
      return;
    }

    estado = Estado.descansando;
  }

  /// Retorna a posição do lobo mais próximo dentro do [alcanceVisao], ou
  /// `null` caso nenhum esteja visível.
  ({int row, int col})? _loboMaisProximo(Ecossistema eco) {
    ({int row, int col})? maisProximo;
    double menorDistancia = double.infinity;

    for (int r = -alcanceVisao; r <= alcanceVisao; r++) {
      for (int c = -alcanceVisao; c <= alcanceVisao; c++) {
        if (r == 0 && c == 0) continue;

        final nr = posicao.y + r;
        final nc = posicao.x + c;

        if (eco.isPosicaoInvalida(nr, nc)) continue;
        if (eco.ecossistema[nr][nc] is! Lobo) continue;

        final distancia = _distancia(nr, nc, posicao.y, posicao.x);
        if (distancia < menorDistancia) {
          menorDistancia = distancia;
          maisProximo = (row: nr, col: nc);
        }
      }
    }

    return maisProximo;
  }

  /// Foge inteligentemente: a cada turno escolhe, entre as células livres
  /// adjacentes, aquela que maximiza a distância até o predador (visível
  /// ou lembrado). Se a melhor direção estiver bloqueada, o próprio
  /// [_melhorDirecao] já considera apenas as células livres, então a
  /// segunda melhor opção é escolhida naturalmente.
  void _fugir(Ecossistema eco) {
    final alvo = _ultimaPosicaoPredador;
    if (alvo == null) {
      estado = Estado.descansando;
      return;
    }

    _moverPara(eco, alvo, afastar: true);
  }

  void _procurarComida(Ecossistema eco) {
    _comidaAlvo = _obterOuEscolherAlvo(eco, _comidaAlvo, (e) => e is Planta);
    final alvo = _comidaAlvo;
    if (alvo == null) return;

    _moverPara(eco, (row: alvo.posicao.y, col: alvo.posicao.x), afastar: false);

    if (_estaAdjacenteA(eco, (e) => e is Planta)) {
      _comer(eco);
    }
  }

  void _comer(Ecossistema eco) {
    for (final d in Entidade.direcoes) {
      final row = posicao.y + d[0];
      final col = posicao.x + d[1];

      if (eco.isPosicaoInvalida(row, col)) continue;

      final elemento = eco.ecossistema[row][col];
      if (elemento is Planta) {
        elemento.comido = true;
        eco.ecossistema[row][col] = null;
        energia += ganhoComida;
        return;
      }
    }
  }

  void _procurarParceiro(Ecossistema eco) {
    if (_estaAdjacenteA(eco, (e) => e is Coelho)) {
      estado = Estado.acasalando;
      _parceiroAlvo = null;
      return;
    }

    _parceiroAlvo = _obterOuEscolherAlvo(
      eco,
      _parceiroAlvo,
      (e) => e is Coelho,
    );
    final alvo = _parceiroAlvo;
    if (alvo == null) return;

    _moverPara(eco, (row: alvo.posicao.y, col: alvo.posicao.x), afastar: false);
  }

  void _acasalar(Ecossistema eco) {
    for (final d in Entidade.direcoes) {
      final row = posicao.y + d[0];
      final col = posicao.x + d[1];

      if (eco.isPosicaoInvalida(row, col)) continue;

      if (eco.ecossistema[row][col] == null) {
        eco.ecossistema[row][col] = Coelho(posicao: Posicao(col, row));
        energia -= custoAcasalamento;
        estado = Estado.descansando;
        return;
      }
    }

    estado = Estado.descansando;
  }
}

class Lobo extends Entidade {
  Lobo({required super.posicao});

  @override
  String get simbolo => "🐺";

  static const int custoAcasalamento = 12;
  static const int ganhoCaca = 15;

  Entidade? _presaAlvo;
  Entidade? _parceiroAlvo;

  @override
  void acao(Ecossistema eco) {
    _atualizarEstado(eco);

    switch (estado) {
      case Estado.procurandoComida:
        _cacar(eco);
        break;
      case Estado.procurandoParceiro:
        _procurarParceiro(eco);
        break;
      case Estado.acasalando:
        _acasalar(eco);
        break;
      case Estado.fugindo:
      case Estado.descansando:
        break;
    }

    energia -= 1;
  }

  @override
  void _atualizarEstado(Ecossistema eco) {
    if (energia < 15) {
      estado = Estado.procurandoComida;
      return;
    }

    if (estado == Estado.acasalando) return;

    if (energia > 25) {
      estado = Estado.procurandoParceiro;
      return;
    }

    estado = Estado.descansando;
  }

  /// Persegue uma presa. Ataca imediatamente se já estiver adjacente
  /// (evitando um passo desperdiçado que daria ao coelho tempo de
  /// escapar) e, caso contrário, dá um passo que sempre reduz a distância
  /// real até ela.
  ///
  /// O lobo trava no mesmo coelho enquanto ele estiver vivo (em vez de
  /// recalcular "o coelho mais próximo" a cada turno). Sem essa trava,
  /// quando dois coelhos estão quase equidistantes, pequenos deslocamentos
  /// do lobo bastam para inverter qual dos dois é "o mais próximo" a cada
  /// turno — e como a direção ótima também inverte junto, o lobo fica indo
  /// e voltando entre os dois sem nunca de fato progredir.
  void _cacar(Ecossistema eco) {
    if (_estaAdjacenteA(eco, (e) => e is Coelho)) {
      _atacar(eco);
      return;
    }

    _presaAlvo = _obterOuEscolherAlvo(eco, _presaAlvo, (e) => e is Coelho);
    final presa = _presaAlvo;
    if (presa == null) return;

    _moverPara(eco, (
      row: presa.posicao.y,
      col: presa.posicao.x,
    ), afastar: false);

    if (_estaAdjacenteA(eco, (e) => e is Coelho)) {
      _atacar(eco);
    }
  }

  void _atacar(Ecossistema eco) {
    for (final d in Entidade.direcoes) {
      final row = posicao.y + d[0];
      final col = posicao.x + d[1];

      if (eco.isPosicaoInvalida(row, col)) continue;

      final elemento = eco.ecossistema[row][col];
      if (elemento is Coelho) {
        elemento.comido = true;
        eco.ecossistema[row][col] = null;
        energia += ganhoCaca;
        return;
      }
    }
  }

  void _procurarParceiro(Ecossistema eco) {
    if (_estaAdjacenteA(eco, (e) => e is Lobo)) {
      estado = Estado.acasalando;
      _parceiroAlvo = null;
      return;
    }

    _parceiroAlvo = _obterOuEscolherAlvo(eco, _parceiroAlvo, (e) => e is Lobo);
    final alvo = _parceiroAlvo;
    if (alvo == null) return;

    _moverPara(eco, (row: alvo.posicao.y, col: alvo.posicao.x), afastar: false);
  }

  void _acasalar(Ecossistema eco) {
    for (final d in Entidade.direcoes) {
      final row = posicao.y + d[0];
      final col = posicao.x + d[1];

      if (eco.isPosicaoInvalida(row, col)) continue;

      if (eco.ecossistema[row][col] == null) {
        eco.ecossistema[row][col] = Lobo(posicao: Posicao(col, row));
        energia -= custoAcasalamento;
        estado = Estado.descansando;
        return;
      }
    }

    estado = Estado.descansando;
  }
}

class Posicao {
  int x;
  int y;

  Posicao(this.x, this.y);
}

class Ecossistema {
  final int rows = 15;
  final int cols = 20;
  late List<List<Entidade?>> ecossistema;

  Ecossistema() {
    ecossistema = List.generate(rows, (_) => List.generate(cols, (_) => null));
  }

  void verEcossistema() => print(
    ecossistema
        .map((row) => row.map((c) => c?.simbolo ?? "⬜").join(""))
        .join("\n"),
  );

  bool isPosicaoInvalida(int row, int col) {
    return row < 0 || row >= rows || col < 0 || col >= cols;
  }

  /// Coloca [porcentagem] (em relação ao grid inteiro, ex: 0.30 = 30%)
  /// de entidades criadas por [criar], escolhidas entre células vazias
  /// embaralhadas. Reaproveitada tanto pela geração inicial quanto pelo
  /// spawn periódico ao longo do jogo.
  void _gerarEntidades(
    Entidade Function(Posicao posicao) criar,
    double porcentagem,
  ) {
    final qtd = (rows * cols * porcentagem).round();

    final posicoesLivres = <({int row, int col})>[];
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (ecossistema[r][c] == null) {
          posicoesLivres.add((row: r, col: c));
        }
      }
    }

    posicoesLivres.shuffle();

    final limite = min(qtd, posicoesLivres.length);
    for (int i = 0; i < limite; i++) {
      final p = posicoesLivres[i];
      ecossistema[p.row][p.col] = criar(Posicao(p.col, p.row));
    }
  }

  /// Gera a entidade, se é início, gera a quantidade de entidades padrão [porcentagem] do tabuleiro
  /// senão, com 20% de chance gera entidades coma a porcentagem passada
  void gerarPlantas({double porcentagem = 0.30, required bool isInicio}) {
    if (isInicio) {
      _gerarEntidades((pos) => Planta(posicao: pos), porcentagem);
      return;
    }
    if (Random().nextDouble() <= 0.2) {
      _gerarEntidades((pos) => Planta(posicao: pos), porcentagem);
      return;
    }
  }

  /// Gera a entidade, se é início, gera a quantidade de entidades padrão [porcentagem] do tabuleiro
  /// senão, com 20% de chance gera entidades coma a porcentagem passada
  void gerarCoelho({double porcentagem = 0.15, required bool isInicio}) {
    if (isInicio) {
      _gerarEntidades((pos) => Coelho(posicao: pos), porcentagem);
      return;
    }
    if (Random().nextDouble() <= 0.2) {
      _gerarEntidades((pos) => Coelho(posicao: pos), porcentagem);
      return;
    }
  }

  /// Gera a entidade, se é início, gera a quantidade de entidades padrão [porcentagem] do tabuleiro
  /// senão, com 20% de chance gera entidades coma a porcentagem passada
  void gerarLobo({double porcentagem = 0.04, required bool isInicio}) {
    if (isInicio) {
      _gerarEntidades((pos) => Lobo(posicao: pos), porcentagem);
      return;
    }
    if (Random().nextDouble() <= 0.2) {
      _gerarEntidades((pos) => Lobo(posicao: pos), porcentagem);
      return;
    }
  }

  /// Cria a população inicial do ecossistema
  void popularInicial() {
    gerarPlantas(porcentagem: 0.30, isInicio: true);
    gerarCoelho(porcentagem: 0.15, isInicio: true);
    gerarLobo(porcentagem: 0.04, isInicio: true);
  }

  /// Gera plantas durante o desenrolar do game, entretanto limita a quantidade de plantas gerada em até 80
  void crescimentoNatural() {
    final quantidade = ecossistema.expand((e) => e).whereType<Planta>().length;

    if (quantidade >= 80) return;

    gerarPlantas(porcentagem: 0.01, isInicio: false);
  }
}

void limpar() {
  print('\x1B[2J\x1B[0;0H');
}

class Game {
  final Ecossistema grid;

  const Game(this.grid);

  /// Verifica se não há mais [Coelho] ou [Lobos] no game, se não há nenhum deles, então simplesmente o jogo finaliza
  bool isGameOver() {
    final temCoelho = grid.ecossistema.any(
      (row) => row.any((e) => e is Coelho),
    );
    final temLobo = grid.ecossistema.any((row) => row.any((e) => e is Lobo));
    return !temCoelho || !temLobo;
  }

  void _removerMortos() {
    for (int r = 0; r < grid.rows; r++) {
      for (int c = 0; c < grid.cols; c++) {
        final entidade = grid.ecossistema[r][c];
        if (entidade != null && !entidade.estaVivo) {
          grid.ecossistema[r][c] = null;
        }
      }
    }
  }

  /// Inicia o jogo
  void iniciarJogo() {
    grid.popularInicial();

    while (!isGameOver()) {
      _removerMortos();

      limpar();
      grid.verEcossistema();

      // Em vez de percorrer o grid por posição (o que fazia entidades que
      // se moviam para células ainda não visitadas agirem duas vezes, e
      // fazia com que outras fossem "puladas" quando alguém ocupava sua
      // célula antes do loop chegar nela), montamos uma lista com as
      // referências de todas as entidades vivas no início do turno e a
      // embaralhamos. Como iteramos por referência de objeto — e não por
      // posição no grid — cada entidade age exatamente uma vez nesse
      // turno, não importa para onde ela se mova. O shuffle, por sua vez,
      // remove o viés que sempre favorecia quem estava nas primeiras
      // linhas do tabuleiro.
      final entidadesVivas =
          grid.ecossistema.expand((row) => row).whereType<Entidade>().toList()
            ..shuffle();

      for (final entidade in entidadesVivas) {
        if (!entidade.estaVivo) continue;
        entidade.acao(grid);
      }

      grid.crescimentoNatural();

      sleep(const Duration(milliseconds: 1000));
    }
    grid.verEcossistema();
    bool temLobo = grid.ecossistema.any(
      (row) => row.any(((element) => element is Lobo)),
    );

    bool temCoelho = grid.ecossistema.any(
      (row) => row.any(((element) => element is Coelho)),
    );

    if (temLobo) {
      print("Fim de jogo, lobo ganhou!");
    } else if (temCoelho) {
      print("Fim de jogo, coelho ganhou!");
    } else {
      print("Fim de jogo, houve um empate!");
    }
  }
}

void main() {
  Game(Ecossistema()).iniciarJogo();
}
