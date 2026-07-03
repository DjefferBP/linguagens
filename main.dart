import 'dart:io';

void main() {
  final List<Map<String, dynamic>> perguntas = [
    {
      "enunciado": "Responda corretamente: 'Hoje eu vou comer o seu cu'",
      "alternativas": ["Depois", "Eu aceito", "Não!!!", "OKAY!"],
      "resposta": 3,
    },
    {
      "enunciado": "Quem é o mais extorquido",
      "alternativas": ["Enrico", "Djeffer", "Lil Grandpa", "Bertaglia"],
      "resposta": 2,
    },
    {
      "enunciado": "Complete com o sobrenome correto: Daniel Kenji Sávio...",
      "alternativas": ["Fugimoto", "Fugido", "Fugi de moto", "Demoniel"],
      "resposta": 1,
    },
    {
      "enunciado": "Quem é a mais velha?",
      "alternativas": [
        "Letícia",
        "Rainha Elizabeth",
        "Wilma Flintstone",
        "Joana D'arc",
      ],
      "resposta": 0,
    },
    {
      "enunciado": "O que é maior?",
      "alternativas": ["Buraco Negro", "Fome do Africano", "Gab", "Via Láctea"],
      "resposta": 2,
    },
    {
      "enunciado":
          "Você está sozinho no meio da floresta na África, quando escuta um barulho imenso, o que é?",
      "alternativas": [
        "Barriga do Africano roncando",
        "Gab caindo no chão",
        "Risada do Corinthia",
        "Um animal selvagem",
      ],
      "resposta": 1,
    },
    {
      "enunciado": "Quem é o maior entrosa de todos os tempos?",
      "alternativas": ["Gab", "Urgnani", "Cauã", "Emanuel"],
      "resposta": 3,
    },
    {
      "enunciado": "Quem é o maior entrosa do Brawlhalla",
      "alternativas": ["Urgnani", "Luiz", "Gab", "Djeffer"],
      "resposta": 0,
    },
    {
      "enunciado": "Qual dessas falas das festas juninas mais assustam?",
      "alternativas": [
        "Olha a cobra!!",
        "A ponte quebrou!!",
        "Olha a chuva!!",
        "Olha o Gab!!",
      ],
      "resposta": 3,
    },
    {
      "enunciado": "Com qual desses é mais perigoso estar a sós?",
      "alternativas": ["Pedro", "Urso Polar", "Emanuel", "Tigre"],
      "resposta": 0,
    },
  ];
  print("QUIZ");
  int perguntaAtual = 0;
  int pontuacao = 0;
  int quantiaAcertos = 0;
  double porcentagemAcertos = 0;
  while (perguntaAtual < perguntas.length) {
    try {
      final questao = perguntas[perguntaAtual];
      print("${perguntaAtual + 1}) ${questao["enunciado"]}");
      for (int i = 0; i < questao["alternativas"].length; i++) {
        print(" ${i + 1}) ${questao["alternativas"][i]}");
      }
      final resposta = stdin.readLineSync();
      if (resposta == null) continue;
      final nResposta = int.parse(resposta);
      if (nResposta - 1 == questao["resposta"]) {
        pontuacao += 5;
        quantiaAcertos++;
        porcentagemAcertos = (quantiaAcertos / perguntas.length) * 100;
        print(
          "Você acertou! Pontuação atual: $pontuacao; Porcentagem de acertos: ${porcentagemAcertos.toStringAsFixed(2)}\n",
        );
        perguntaAtual++;
      } else {
        print(
          "Você errou! Pontuação atual: $pontuacao; Porcentagem de acertos: ${porcentagemAcertos.toStringAsFixed(2)}\n",
        );
        perguntaAtual++;
      }
    } catch (e) {
      continue;
    }
  }
  print(
    "Você finalizou o jogo com $quantiaAcertos acertos e acertou ${porcentagemAcertos.toStringAsFixed(2)} das perguntas.",
  );
  switch (porcentagemAcertos) {
    case <= 25:
      print("Se mata");
    case <= 50:
      print("Tente melhor na próxima!");
    case <= 75:
      print("Você foi decentemente");
    case <= 99:
      print("Você chegou quase lá!");
    case == 100:
      print("Meus parabéns!!! Você acertou tudo!");
  }
}
