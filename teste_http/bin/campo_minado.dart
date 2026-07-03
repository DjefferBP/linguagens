import 'dart:io';
import 'dart:math';

class CampoMinado {
  final int rows;
  final int cols;

  int totalLimpadas = 0;
  bool gameOver = false;
  bool gameWin = false;

  late List<List<int>> bombas;
  late List<List<int>> abertas;

  CampoMinado({required this.rows, required this.cols}) {
    abertas = List.generate(rows, (_) => List.generate(cols, (_) => 0));
    bombas = List.generate(rows, (_) => List.generate(cols, (_) => 0));

    int totalBombas = 1 + ((rows + cols) / 3).toInt();
    int bombasColocadas = 0;

    while (bombasColocadas < totalBombas) {
      int rowAleatoria = Random().nextInt(rows);
      int colAleatoria = Random().nextInt(cols);

      if (bombas[rowAleatoria][colAleatoria] == 1) continue;

      bombas[rowAleatoria][colAleatoria] = 1;
      bombasColocadas++;
    }
  }

  String getCelula(int row, int col) {
    if (abertas[row][col] == 0) {
      return "⬜";
    }

    if (bombas[row][col] == 1) {
      return "💣 ";
    }

    int bombasAoRedor = contarBombasAoRedor(row, col);

    if (bombasAoRedor == 0) {
      return "🟩";
    }

    return "$bombasAoRedor ";
  }

  void verJogo() {
    for (int row = 0; row < bombas.length; row++) {
      String linha = "";

      for (int col = 0; col < bombas[0].length; col++) {
        linha += "${getCelula(row, col)} ";
      }

      print(linha);
    }
  }

  bool _ganhou() {
    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        if (abertas[row][col] == 0 && bombas[row][col] == 0) {
          return false;
        }
      }
    }
    return true;
  }

  void clicar(int posX, int posY) {
    if (gameOver || gameWin) return;

    abrir(posY, posX);

    if (_ganhou()) {
      gameWin = true;
    }
  }

  int contarBombasAoRedor(int row, int col) {
    int total = 0;

    for (int r = -1; r <= 1; r++) {
      for (int c = -1; c <= 1; c++) {
        if (r == 0 && c == 0) continue;

        int nr = row + r;
        int nc = col + c;

        if (nr < 0 || nr >= rows || nc < 0 || nc >= cols) continue;

        if (bombas[nr][nc] == 1) {
          total++;
        }
      }
    }

    return total;
  }

  void abrir(int row, int col) {
    if (row < 0 || row >= rows || col < 0 || col >= cols) {
      return;
    }

    if (abertas[row][col] == 1) {
      return;
    }

    abertas[row][col] = 1;

    if (bombas[row][col] == 1) {
      gameOver = true;
      return;
    }
    totalLimpadas++;

    int bombasPerto = contarBombasAoRedor(row, col);

    if (bombasPerto > 0) {
      return;
    }

    for (int r = -1; r <= 1; r++) {
      for (int c = -1; c <= 1; c++) {
        if (r == 0 && c == 0) continue;

        abrir(row + r, col + c);
      }
    }
  }
}

void limparTela() {
  stdout.write('\x1B[2J\x1B[0;0H');
}

void main() {
  final campoMinado = CampoMinado(rows: 6, cols: 6);
  while (!campoMinado.gameOver && !campoMinado.gameWin) {
    try {
      campoMinado.verJogo();
      print("DIGITE A POSIÇÃO QUE VOCÊ QUER DESCOBRIR:");
      stdout.write("Linha: ");
      final String? linha = stdin.readLineSync();
      print("");
      if (linha == null) continue;
      final linhaInt = int.parse(linha);
      if (linhaInt <= 0 || linhaInt > campoMinado.rows) {
        continue;
      }
      stdout.write("Coluna: ");
      final String? coluna = stdin.readLineSync();
      if (coluna == null) continue;
      final colunaInt = int.parse(coluna);
      print("");
      if (colunaInt <= 0 || colunaInt > campoMinado.cols) {
        continue;
      }

      campoMinado.clicar(colunaInt - 1, linhaInt - 1);
      limparTela();
    } catch (e) {
      limparTela();
      continue;
    }
  }

  print(campoMinado.gameOver ? "\nVocê perdeu!" : "\nVocê ganhou!");
  print("===== ESTATÍSTICAS =====\n");
  print("Quantidade de lugares descobertos: ${campoMinado.totalLimpadas}");
  print("Como o jogo ficou:\n");
  campoMinado.verJogo();
}
