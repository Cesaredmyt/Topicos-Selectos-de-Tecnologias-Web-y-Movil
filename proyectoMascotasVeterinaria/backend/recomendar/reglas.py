NIVELES = ("leve", "normal", "prioritaria", "urgente")


# Cada regla recibe el caso y devuelve el nivel MÍNIMO que exige, o None si no aplica.
# Las reglas de seguridad mandan sobre el modelo: nunca se puede quedar por debajo.
def sangrado_o_convulsion(caso):
    if caso["sangrado_convulsion"]:
        return "urgente", "sangrado o convulsión"


def dificultad_para_respirar(caso):
    if caso["sintoma"] == "dificultad_respirar":
        return "urgente", "dificultad para respirar"


def cria_con_vomito_o_diarrea(caso):
    if caso["edad_meses"] < 4 and caso["sintoma"] in ("vomito", "diarrea") and caso["horas_sintoma"] > 12:
        return "prioritaria", "cría con vómito o diarrea por más de 12 horas"


def sin_comer_ni_beber(caso):
    if not caso["come_y_toma"] and caso["horas_sintoma"] > 24:
        return "prioritaria", "más de 24 horas sin comer ni tomar agua"


# Reglas por especie. La fuente dice quién está en riesgo; el nivel mínimo es decisión del proyecto.
# https://www.petmd.com/cat/conditions/digestive/hepatic-lipidosis-cats-fatty-liver-disease
def gato_sin_comer(caso):
    sin_comer = caso["sintoma"] == "no_come" or not caso["come_y_toma"]
    if caso["especie"] == "gato" and sin_comer and caso["horas_sintoma"] >= 24:
        return "prioritaria", "gato con 24 horas o más sin comer"


# https://www.msdvetmanual.com/digestive-system/infectious-diseases-of-the-gastrointestinal-tract-in-small-animals/canine-parvovirus-infection-parvoviral-enteritis-in-dogs
def cachorro_sin_vacunas(caso):
    signos = ("vomito", "diarrea", "letargo", "no_come")
    if (caso["especie"] == "perro" and caso["edad_meses"] <= 6 and not caso["vacunas_al_dia"]
            and caso["sintoma"] in signos):
        return "urgente", "cachorro sin vacunas con signos compatibles con parvovirus"


REGLAS = [sangrado_o_convulsion, dificultad_para_respirar, cria_con_vomito_o_diarrea, sin_comer_ni_beber,
          gato_sin_comer, cachorro_sin_vacunas]


def nivel_minimo(caso):
    """Devuelve el nivel mínimo que exigen las reglas y las razones que aplicaron."""
    minimo = "leve"
    razones = []
    for regla in REGLAS:
        resultado = regla(caso)
        if resultado is None:
            continue
        nivel, razon = resultado
        razones.append(razon)
        if NIVELES.index(nivel) > NIVELES.index(minimo):
            minimo = nivel
    return minimo, razones
