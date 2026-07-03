import 'dart:io';
import 'dart:math';

enum Jogador { X, O }

class JogoDaVelha {
  final rows = 3;
  final cols = 3;
  late List<List<String>> tabuleiro;

  JogoDaVelha() {
    tabuleiro = List.generate(rows, (_) => List.generate(cols, (_) => ""));
  }

  void mostrarTabuleiro() {
    String tab = "";
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        tab += "${tabuleiro[r][c].isEmpty ? "-" : tabuleiro[r][c]} ";
      }
      tab += "\n";
    }

    print(tab);
  }

  void fazerJogada(int row, int col, String jogador) {
    if (row < 0 || row >= rows || col < 0 || col >= cols) {
      return;
    }
    if (tabuleiro[row][col] != "") {
      return;
    }

    tabuleiro[row][col] = jogador;
  }

  bool verificarVitoria(String jogador) {
    for (int i = 0; i < 3; i++) {
      if (tabuleiro[i][0] == jogador &&
          tabuleiro[i][1] == jogador &&
          tabuleiro[i][2] == jogador) {
        return true;
      }
      if (tabuleiro[0][i] == jogador &&
          tabuleiro[1][i] == jogador &&
          tabuleiro[2][i] == jogador) {
        return true;
      }
    }

    bool diagonalPrincipal =
        tabuleiro[0][0] == jogador &&
        tabuleiro[1][1] == jogador &&
        tabuleiro[2][2] == jogador;

    bool diagonalSecundario =
        tabuleiro[0][2] == jogador &&
        tabuleiro[1][1] == jogador &&
        tabuleiro[2][0] == jogador;

    if (diagonalPrincipal || diagonalSecundario) return true;

    return false;
  }

  bool existeVencedor() {
    for (int i = 0; i < 3; i++) {
      if (tabuleiro[i][0] == tabuleiro[i][1] &&
          tabuleiro[i][1] == tabuleiro[i][2] &&
          tabuleiro[i][0] != "") {
        return true;
      }
      if (tabuleiro[0][i] == tabuleiro[1][i] &&
          tabuleiro[1][i] == tabuleiro[2][i] &&
          tabuleiro[0][i] != "") {
        return true;
      }
    }

    bool diagonalPrincipal =
        tabuleiro[0][0] == tabuleiro[1][1] &&
        tabuleiro[1][1] == tabuleiro[2][2] &&
        tabuleiro[0][0] != "";

    bool diagonalSecundario =
        tabuleiro[0][2] == tabuleiro[1][1] &&
        tabuleiro[1][1] == tabuleiro[2][0] &&
        tabuleiro[2][0] != "";

    if (diagonalPrincipal || diagonalSecundario) return true;

    return false;
  }

  bool tabuleiroCheio() {
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (tabuleiro[r][c] == "") return false;
      }
    }
    return true;
  }
}

abstract class IA {
  ({int linha, int coluna}) jogadaAleatoria(JogoDaVelha jogo) {
    int row = Random().nextInt(jogo.rows);
    int col = Random().nextInt(jogo.cols);

    while (jogo.tabuleiro[row][col].isNotEmpty) {
      row = Random().nextInt(jogo.rows);
      col = Random().nextInt(jogo.cols);
    }

    return (linha: row, coluna: col);
  }

  ({int linha, int coluna}) escolherJogada(JogoDaVelha jogo, String simbolo);
}

class IAFacil extends IA {
  @override
  ({int linha, int coluna}) escolherJogada(JogoDaVelha jogo, String simbolo) {
    int row = Random().nextInt(jogo.rows);
    int col = Random().nextInt(jogo.cols);

    while (jogo.tabuleiro[row][col].isNotEmpty) {
      row = Random().nextInt(jogo.rows);
      col = Random().nextInt(jogo.cols);
    }

    return (linha: row, coluna: col);
  }
}

class IAMedia extends IA {
  @override
  ({int coluna, int linha}) escolherJogada(JogoDaVelha jogo, String simbolo) {
    final adversario = simbolo == "X" ? "O" : "X";
    final tabuleiro = jogo.tabuleiro;

    for (int r = 0; r < tabuleiro.length; r++) {
      for (int c = 0; c < tabuleiro[0].length; c++) {
        if (tabuleiro[r][c].isNotEmpty) {
          continue;
        }
        tabuleiro[r][c] = simbolo;

        if (jogo.verificarVitoria(simbolo)) {
          tabuleiro[r][c] = '';
          return (linha: r, coluna: c);
        }

        tabuleiro[r][c] = "";
      }
    }
    for (int r = 0; r < tabuleiro.length; r++) {
      for (int c = 0; c < tabuleiro[0].length; c++) {
        if (tabuleiro[r][c].isNotEmpty) {
          continue;
        }
        tabuleiro[r][c] = adversario;

        if (jogo.verificarVitoria(adversario)) {
          tabuleiro[r][c] = '';
          return (linha: r, coluna: c);
        }

        tabuleiro[r][c] = "";
      }
    }
    if (jogo.tabuleiro[1][1] == "") {
      return (linha: 1, coluna: 1);
    }

    return jogadaAleatoria(jogo);
  }
}

class IADificil extends IA {
  IADificil();

  @override
  ({int coluna, int linha}) escolherJogada(JogoDaVelha jogo, String simbolo) {
    final adversario = simbolo == "X" ? "O" : "X";

    var jogada = tentarGanhar(jogo, simbolo);
    if (jogada != null) {
      return jogada;
    }

    jogada = tentarGanhar(jogo, adversario);
    if (jogada != null) {
      return jogada;
    }

    if (jogo.tabuleiro[1][1].isEmpty) {
      return (linha: 1, coluna: 1);
    }

    jogada = pegarCanto(jogo);
    if (jogada != null) {
      return jogada;
    }
    return jogadaAleatoria(jogo);
  }

  ({int linha, int coluna})? tentarGanhar(JogoDaVelha jogo, String simbolo) {
    for (int r = 0; r < jogo.tabuleiro.length; r++) {
      for (int c = 0; c < jogo.tabuleiro[0].length; c++) {
        if (jogo.tabuleiro[r][c].isNotEmpty) {
          continue;
        }
        jogo.tabuleiro[r][c] = simbolo;

        if (jogo.verificarVitoria(simbolo)) {
          jogo.tabuleiro[r][c] = '';
          return (linha: r, coluna: c);
        }

        jogo.tabuleiro[r][c] = "";
      }
    }
    return null;
  }

  ({int linha, int coluna})? pegarCanto(JogoDaVelha jogo) {
    if (jogo.tabuleiro[0][0].isEmpty) {
      return (linha: 0, coluna: 0);
    }
    if (jogo.tabuleiro[0][2].isEmpty) {
      return (linha: 0, coluna: 2);
    }
    if (jogo.tabuleiro[2][0].isEmpty) {
      return (linha: 2, coluna: 0);
    }
    if (jogo.tabuleiro[2][2].isEmpty) {
      return (linha: 2, coluna: 2);
    }
    return null;
  }
}

class IAMinimax extends IA {
  @override
  ({int linha, int coluna}) escolherJogada(JogoDaVelha jogo, String simbolo) {
    int bestScore = -999;
    int bestRow = 0;
    int bestCol = 0;

    for (int r = 0; r < jogo.rows; r++) {
      for (int c = 0; c < jogo.cols; c++) {
        if (jogo.tabuleiro[r][c].isNotEmpty) continue;

        jogo.tabuleiro[r][c] = simbolo;

        int score = _minimax(jogo, false, simbolo);

        jogo.tabuleiro[r][c] = "";

        if (score > bestScore) {
          bestScore = score;
          bestRow = r;
          bestCol = c;
        }
      }
    }

    return (linha: bestRow, coluna: bestCol);
  }

  int _minimax(JogoDaVelha jogo, bool isMaximizing, String ia) {
    String human = ia == "X" ? "O" : "X";

    if (jogo.verificarVitoria(ia)) return 1;
    if (jogo.verificarVitoria(human)) return -1;
    if (jogo.tabuleiroCheio()) return 0;

    if (isMaximizing) {
      int best = -999;

      for (int r = 0; r < jogo.rows; r++) {
        for (int c = 0; c < jogo.cols; c++) {
          if (jogo.tabuleiro[r][c].isNotEmpty) continue;

          jogo.tabuleiro[r][c] = ia;
          int score = _minimax(jogo, false, ia);
          jogo.tabuleiro[r][c] = "";

          best = max(best, score);
        }
      }

      return best;
    } else {
      int best = 999;

      for (int r = 0; r < jogo.rows; r++) {
        for (int c = 0; c < jogo.cols; c++) {
          if (jogo.tabuleiro[r][c].isNotEmpty) continue;

          jogo.tabuleiro[r][c] = human;
          int score = _minimax(jogo, true, ia);
          jogo.tabuleiro[r][c] = "";

          best = min(best, score);
        }
      }

      return best;
    }
  }
}

class Game {
  late final Jogador jogador;
  final JogoDaVelha jogo;
  late final IA nivelIA;
  late final Jogador ia;

  late Jogador turno;

  Game({required this.jogo}) {
    perguntarNivelIA();
    escolherSimbolo();

    ia = jogador == Jogador.X ? Jogador.O : Jogador.X;
  }

  void perguntarNivelIA() {
    String? escolha = "";
    int escolhaInt = 0;

    while (escolhaInt < 1 || escolhaInt > 4) {
      try {
        mostrarOpcoes();
        escolha = stdin.readLineSync();
        if (escolha == null) {
          continue;
        }
        escolhaInt = int.parse(escolha);
      } catch (e) {
        continue;
      }
    }
    switch (escolhaInt) {
      case 1:
        nivelIA = IAFacil();
      case 2:
        nivelIA = IAMedia();
      case 3:
        nivelIA = IADificil();
      case 4:
        nivelIA = IAMinimax();
    }
  }

  void escolherSimbolo() {
    Jogador? escolha;
    while (escolha != Jogador.O && escolha != Jogador.X) {
      print("\nESCOLHA SEU SÍMBOLO: X ou O\n");
      stdout.write("Escolha: ");
      String? tipo = stdin.readLineSync();
      if (tipo == null) continue;
      switch (tipo) {
        case "X":
          escolha = Jogador.X;
        case "O":
          escolha = Jogador.O;
      }
      if (escolha == Jogador.O || escolha == Jogador.X) {
        break;
      }
    }

    jogador = escolha!;
  }

  void mostrarOpcoes() {
    print("Escolha o nível da IA");
    print("1 - INICIANTE");
    print("2 - MÉDIO");
    print("3 - DIFÍCIL");
    print("4 - IMPOSSÍVEL");
  }

  void comecarJogo() {
    turno = Jogador.X;

    Jogador? vencedor;

    while (!jogo.existeVencedor() && !jogo.tabuleiroCheio()) {
      jogo.mostrarTabuleiro();

      if (turno == jogador) {
        print("FAÇA SUA JOGADA:");

        final jogada = escolherPosicao();

        jogo.fazerJogada(jogada.linha, jogada.coluna, turno.name);
      } else {
        print("IA JOGANDO...");

        final jogada = nivelIA.escolherJogada(jogo, turno.name);

        jogo.fazerJogada(jogada.linha, jogada.coluna, turno.name);
      }

      if (jogo.verificarVitoria(turno.name)) {
        vencedor = turno;
        break;
      }

      turno = turno == Jogador.X ? Jogador.O : Jogador.X;
    }

    print("\n===== FIM DE JOGO =====\n");

    jogo.mostrarTabuleiro();

    if (vencedor == null) {
      print("EMPATE!");
    } else {
      print(vencedor == jogador ? "VOCÊ GANHOU!" : "A IA GANHOU!");
    }
  }

  ({int linha, int coluna}) escolherPosicao() {
    while (true) {
      try {
        stdout.write("Linha (1-3): ");
        final linha = stdin.readLineSync();

        stdout.write("Coluna (1-3): ");
        final coluna = stdin.readLineSync();

        if (linha == null || coluna == null) {
          continue;
        }

        final linhaInt = int.parse(linha);
        final colunaInt = int.parse(coluna);

        if (linhaInt < 1 || linhaInt > 3) {
          continue;
        }

        if (colunaInt < 1 || colunaInt > 3) {
          continue;
        }

        return (linha: linhaInt - 1, coluna: colunaInt - 1);
      } catch (_) {}
    }
  }
}

void main() {
  final jogo = JogoDaVelha();
  final game = Game(jogo: jogo);
  game.comecarJogo();
}
