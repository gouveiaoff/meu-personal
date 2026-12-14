"""Gera assets/dieta/alimentos.json. Valores por 100 g (base TACO, arredondados; whey e pasta de amendoim: rótulo médio)."""
import json, pathlib

# id, nome, categoria, kcal, P, C, G, unidade (nome, gramas) ou None, exclusao (id do questionário), para que serve
F = [
 ("frango", "Peito de frango grelhado", "proteina", 159, 32.0, 0.0, 2.5, None, None,
  "Proteína magra: constrói e repara o músculo com pouca gordura. Base barata do ganho de massa."),
 ("ovo", "Ovo cozido ou mexido", "proteina", 146, 13.3, 0.6, 9.5, ("ovo", 50), "ovo",
  "Proteína completa e barata, com gorduras boas, colina e vitaminas. Ótimo no café e no lanche."),
 ("carne_vermelha", "Carne vermelha magra (patinho)", "proteina", 219, 35.9, 0.0, 7.3, None, "carne_vermelha",
  "Proteína com ferro, zinco, B12 e creatina natural. Ajuda força, energia e disposição."),
 ("carne_moida", "Carne moída (patinho)", "proteina", 212, 32.0, 0.0, 9.0, None, "carne_vermelha",
  "Mesma proteína da carne vermelha, mais prática e barata para marmita."),
 ("whey", "Whey protein", "proteina", 400, 78.0, 8.0, 6.0, ("dose", 30), "lactose",
  "Proteína rápida e prática. Ajuda a bater a meta do dia, principalmente depois do treino."),
 ("atum", "Atum em lata (em água)", "proteina", 116, 26.0, 0.0, 1.0, None, "peixe",
  "Proteína pura e prática, com ômega-3. Bom para lanche e marmita."),
 ("tilapia", "Tilápia grelhada", "proteina", 128, 26.0, 0.0, 2.7, None, "peixe",
  "Peixe magro e leve, cheio de proteína."),
 ("arroz", "Arroz branco cozido", "carboidrato", 128, 2.5, 28.1, 0.2, None, None,
  "Carboidrato: o combustível do treino. Repõe a energia do músculo e ajuda a crescer."),
 ("arroz_integral", "Arroz integral cozido", "carboidrato", 124, 2.6, 25.8, 1.0, None, None,
  "Carboidrato com mais fibra: energia que dura mais e ajuda o intestino."),
 ("feijao", "Feijão cozido", "carboidrato", 76, 4.8, 13.6, 0.5, None, None,
  "Carboidrato com proteína, ferro e muita fibra. Com arroz vira uma proteína completa."),
 ("batata_doce", "Batata-doce cozida", "carboidrato", 77, 0.6, 18.4, 0.1, None, None,
  "Carboidrato com fibra e vitamina A. Energia boa antes ou depois do treino."),
 ("macarrao", "Macarrão cozido", "carboidrato", 158, 5.8, 30.9, 0.9, None, "gluten",
  "Carboidrato fácil de comer em quantidade, bom para bater as calorias."),
 ("pao", "Pão francês", "carboidrato", 300, 8.0, 58.6, 3.1, ("pão", 50), "gluten",
  "Carboidrato rápido e prático para o café e o lanche."),
 ("aveia", "Aveia em flocos", "carboidrato", 394, 13.9, 66.6, 8.5, ("colher de sopa", 15), None,
  "Carboidrato com fibra e um pouco de proteína. Sacia e dá energia estável."),
 ("mandioca", "Mandioca cozida", "carboidrato", 125, 0.6, 30.1, 0.3, None, None,
  "Carboidrato barato e bem brasileiro, ótimo para variar do arroz."),
 ("banana", "Banana", "fruta", 98, 1.3, 26.0, 0.1, ("banana", 100), None,
  "Carboidrato rápido com potássio. A fruta perfeita para antes do treino."),
 ("maca", "Maçã", "fruta", 56, 0.3, 15.2, 0.0, ("maçã", 130), None,
  "Fibra e vitaminas com poucas calorias. Bom lanche."),
 ("tomate", "Tomate", "legume", 15, 1.1, 3.1, 0.2, None, None,
  "Vitaminas e licopeno (antioxidante) com quase nenhuma caloria. Deixa o prato mais nutritivo."),
 ("alface", "Salada de folhas", "legume", 11, 1.3, 1.7, 0.2, None, None,
  "Fibra, vitaminas e volume no prato com quase zero caloria."),
 ("brocolis", "Brócolis cozido", "legume", 25, 2.1, 4.4, 0.5, None, None,
  "Fibra, vitamina C e minerais. Ajuda a recuperação e o intestino."),
 ("leite", "Leite integral", "laticinio", 61, 3.2, 4.7, 3.3, ("copo", 200), "lactose",
  "Proteína e cálcio. Bom para bater whey ou tomar com aveia."),
 ("iogurte", "Iogurte natural", "laticinio", 51, 4.1, 1.9, 3.0, ("pote", 170), "lactose",
  "Proteína e probióticos, bons para o intestino."),
 ("queijo", "Queijo minas frescal", "laticinio", 264, 17.4, 3.2, 20.2, ("fatia", 30), "lactose",
  "Proteína e cálcio para o pão do café."),
 ("azeite", "Azeite de oliva", "gordura", 884, 0.0, 0.0, 100.0, ("colher de sopa", 8), None,
  "Gordura boa para o coração e para os hormônios. Uma colher na salada já basta."),
 ("pasta_amendoim", "Pasta de amendoim", "gordura", 588, 25.0, 20.0, 50.0, ("colher de sopa", 15), "amendoim",
  "Gordura boa e calorias fáceis. Ajuda a bater a meta de quem tem dificuldade em ganhar peso."),
 ("castanhas", "Castanhas", "gordura", 643, 14.5, 15.1, 63.5, ("punhado", 20), None,
  "Gorduras boas, selênio e magnésio. Lanche rápido."),
]

out = []
for (id_, nome, cat, kcal, p, c, g, unit, excl, serve) in F:
    item = {"id": id_, "nome": nome, "categoria": cat, "kcal": kcal, "p": p, "c": c, "g": g, "serve": serve}
    if unit:
        item["unidade"] = unit[0]
        item["unidadeG"] = unit[1]
    if excl:
        item["exclusao"] = excl
    out.append(item)

root = pathlib.Path(__file__).resolve().parent.parent
(root / "assets/dieta/alimentos.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(out))
